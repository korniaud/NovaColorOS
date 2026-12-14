#!/usr/bin/env python3
"""NovaColorOS / OPT-001 - analyse en LECTURE SEULE des metadonnees dm-verity (format Android
pre-AVB, flag fstab `verify`) et FEC d'images ext4, plus en-tete de boot.img.

Usage : python -I verity_fec_check.py [--boot boot.img] [--verity-key verity_key] image1.img [...]
  --verity-key : cle publique RSA libmincrypt (ex. /verity_key extraite de system.img) ;
                 verifie la signature PKCS#1 v1.5 SHA-256 de chaque table verity.
Sortie : JSON sur stdout, progression sur stderr. Aucun fichier n'est ecrit ni modifie.

References (consultees le 14/12/2026) :
- AOSP libfec : system/extras/libfec/include/fec/io.h (FEC_MAGIC, fec_header),
  system/extras/libfec/fec_open.cpp (lecture en-tete en fin d'image, en-tete de secours),
  system/extras/libfec/fec_private.h (VERITY_MAGIC 0xB001B001, VERITY_MAGIC_DISABLE).
- https://source.android.com/docs/security/features/verifiedboot/dm-verity
"""
import hashlib
import json
import os
import struct
import sys

BLOCK = 4096
FEC_MAGIC = 0xFECFECFE
VERITY_MAGIC = 0xB001B001
VERITY_MAGIC_DISABLE = 0x46464F56
VERITY_METADATA_SIZE = 32768
# magic, version, size, roots, fec_size, inp_size, hash[32] = 60 octets
FEC_HDR = struct.Struct("<IIIIIQ32s")
CHUNK = BLOCK * 1024  # 4 Mio


def log(msg):
    print(msg, file=sys.stderr, flush=True)


def pread(f, offset, length):
    f.seek(offset)
    data = f.read(length)
    if len(data) != length:
        raise IOError(f"lecture courte a l'offset {offset}")
    return data


def parse_fec_header(raw):
    magic, version, size, roots, fec_size, inp_size, digest = FEC_HDR.unpack(raw[: FEC_HDR.size])
    return {
        "magic": f"0x{magic:08X}",
        "magic_ok": magic == FEC_MAGIC,
        "version": version,
        "header_size": size,
        "roots": roots,
        "fec_size": fec_size,
        "inp_size": inp_size,
        "hash": digest.hex(),
    }


def ext4_info(f):
    sb = pread(f, 1024, 1024)
    blocks_lo = struct.unpack_from("<I", sb, 4)[0]
    log_bs = struct.unpack_from("<I", sb, 24)[0]
    magic = struct.unpack_from("<H", sb, 0x38)[0]
    bs = 1024 << log_bs
    return {
        "magic_ok": magic == 0xEF53,
        "block_size": bs,
        "blocks_count_lo": blocks_lo,
        "fs_size_bytes": blocks_lo * bs,
    }


def sha256_region(f, offset, length):
    h = hashlib.sha256()
    f.seek(offset)
    left = length
    while left:
        data = f.read(min(CHUNK, left))
        if not data:
            raise IOError("fin de fichier inattendue")
        h.update(data)
        left -= len(data)
    return h.hexdigest()


def pad_block(data):
    rem = len(data) % BLOCK
    return data + b"\0" * (BLOCK - rem) if rem else data


def hash_blocks_from_file(f, offset, nblocks, salt):
    base = hashlib.sha256(salt)
    out = bytearray()
    f.seek(offset)
    done = 0
    last_pct = -1
    while done < nblocks:
        n = min(1024, nblocks - done)
        data = f.read(n * BLOCK)
        if len(data) != n * BLOCK:
            raise IOError("lecture courte pendant le calcul de l'arbre")
        for i in range(n):
            h = base.copy()
            h.update(data[i * BLOCK:(i + 1) * BLOCK])
            out += h.digest()
        done += n
        pct = done * 100 // nblocks
        if pct // 10 != last_pct // 10:
            log(f"    arbre niveau 0 : {pct} %")
            last_pct = pct
    return bytes(out)


def hash_blocks_from_bytes(data, salt):
    base = hashlib.sha256(salt)
    out = bytearray()
    for i in range(0, len(data), BLOCK):
        h = base.copy()
        h.update(data[i:i + BLOCK])
        out += h.digest()
    return bytes(out)


VERITY_KEY = None
# DigestInfo DER pour SHA-256 (PKCS#1 v1.5, RFC 8017 section 9.2)
SHA256_DIGESTINFO = bytes.fromhex("3031300d060960864801650304020105000420")


def load_mincrypt_key(path):
    """Cle publique RSA au format libmincrypt (struct RSAPublicKey, petit-boutiste) :
    len (mots), n0inv, n[len], rr[len], exponent."""
    data = open(path, "rb").read()
    (nwords,) = struct.unpack_from("<I", data, 0)
    nbytes = nwords * 4
    n = int.from_bytes(data[8:8 + nbytes], "little")
    (exponent,) = struct.unpack_from("<i", data, 8 + 2 * nbytes)
    return {
        "path_size": len(data),
        "words": nwords,
        "bits": n.bit_length(),
        "exponent": exponent,
        "n": n,
        "sha256": hashlib.sha256(data).hexdigest(),
    }


def verify_signature(key, signature, table_bytes):
    """Verification RSA PKCS#1 v1.5 / SHA-256 de la table verity (lecture seule, calcul pur)."""
    k = len(signature)
    m = pow(int.from_bytes(signature, "big"), key["exponent"], key["n"]).to_bytes(k, "big")
    results = {}
    for label, data in (("table_brute", table_bytes), ("table_sans_nul", table_bytes.rstrip(b"\0"))):
        digest = hashlib.sha256(data).digest()
        t = SHA256_DIGESTINFO + digest
        expected = b"\x00\x01" + b"\xff" * (k - len(t) - 3) + b"\x00" + t
        results[label] = m == expected
    return {
        "key_sha256": key["sha256"],
        "key_bits": key["bits"],
        "key_exponent": key["exponent"],
        "valid": any(results.values()),
        "detail": results,
    }


def analyse_image(path):
    res = {"image": path.replace("\\", "/"), "size": os.path.getsize(path), "errors": []}
    size = res["size"]
    with open(path, "rb") as f:
        res["ext4"] = ext4_info(f)

        # En-tete FEC : principal au debut du dernier bloc, secours en fin de bloc.
        primary = parse_fec_header(pread(f, size - BLOCK, FEC_HDR.size))
        backup = parse_fec_header(pread(f, size - FEC_HDR.size, FEC_HDR.size))
        res["fec_header_primary"] = primary
        res["fec_header_backup"] = backup
        hdr = primary if primary["magic_ok"] else (backup if backup["magic_ok"] else None)
        if hdr is None:
            res["errors"].append("aucun en-tete FEC valide")
            return res
        res["fec_header_used"] = "principal" if hdr is primary else "secours"
        inp, fec_size, roots = hdr["inp_size"], hdr["fec_size"], hdr["roots"]
        rsn = 255 - roots
        rounds = -(-(inp // BLOCK) // rsn)
        res["fec_layout"] = {
            "inp_plus_fec_plus_block_equals_size": inp + fec_size + BLOCK == size,
            "expected_fec_size_from_roots": rounds * roots * BLOCK,
            "fec_size_consistent": rounds * roots * BLOCK == fec_size,
        }
        log("  hachage SHA-256 des donnees FEC...")
        fec_hash = sha256_region(f, inp, fec_size)
        res["fec_data_sha256"] = fec_hash
        res["fec_data_hash_matches_header"] = fec_hash == hdr["hash"]

        # Metadonnees verity : bloc de 32 Kio juste avant les donnees FEC.
        meta_off = inp - VERITY_METADATA_SIZE
        magic, version = struct.unpack("<II", pread(f, meta_off, 8))
        res["verity_metadata_offset"] = meta_off
        res["verity_magic"] = f"0x{magic:08X}"
        res["verity_enabled_magic"] = magic == VERITY_MAGIC
        res["verity_disabled_magic"] = magic == VERITY_MAGIC_DISABLE
        if magic != VERITY_MAGIC:
            res["errors"].append("VERITY_MAGIC absent a l'emplacement attendu")
            return res
        signature = pread(f, meta_off + 8, 256)
        (tlen,) = struct.unpack("<I", pread(f, meta_off + 264, 4))
        table = pread(f, meta_off + 268, tlen).decode("ascii", "replace").strip("\0").strip()
        res["verity_metadata_version"] = version
        res["verity_signature_sha256"] = hashlib.sha256(signature).hexdigest()
        res["verity_signature_nonzero"] = any(signature)
        res["verity_table"] = table
        fields = table.split()
        t = {
            "version": fields[0], "data_dev": fields[1], "hash_dev": fields[2],
            "data_block_size": int(fields[3]), "hash_block_size": int(fields[4]),
            "num_data_blocks": int(fields[5]), "hash_start_block": int(fields[6]),
            "algorithm": fields[7], "root_hash": fields[8], "salt": fields[9],
            "optional_args": fields[10:],
        }
        res["verity_table_fields"] = t
        if VERITY_KEY is not None:
            raw_table = pread(f, meta_off + 268, tlen)
            res["verity_signature_check"] = verify_signature(VERITY_KEY, signature, raw_table)
        if t["algorithm"] != "sha256" or t["data_block_size"] != BLOCK or t["hash_block_size"] != BLOCK:
            res["errors"].append("parametres verity non pris en charge par ce controle")
            return res
        nblocks = t["num_data_blocks"]
        res["data_blocks_match_ext4"] = nblocks * BLOCK == res["ext4"]["fs_size_bytes"]

        # Recalcul complet de l'arbre de hachage dm-verity.
        salt = bytes.fromhex(t["salt"])
        log(f"  recalcul de l'arbre dm-verity ({nblocks} blocs)...")
        levels = [pad_block(hash_blocks_from_file(f, 0, nblocks, salt))]
        while len(levels[-1]) > BLOCK:
            levels.append(pad_block(hash_blocks_from_bytes(levels[-1], salt)))
        root = hashlib.sha256(salt + levels[-1]).hexdigest()
        res["computed_root_hash"] = root
        res["root_hash_matches_table"] = root == t["root_hash"]
        tree = b"".join(reversed(levels))  # niveaux stockes du sommet vers la base (AOSP)
        tree_off = t["hash_start_block"] * BLOCK
        res["hash_tree"] = {
            "offset": tree_off,
            "size": len(tree),
            "levels_blocks": [len(l) // BLOCK for l in levels],
            "layout_ext4_tree_metadata_equals_inp": tree_off + len(tree) + VERITY_METADATA_SIZE == inp,
        }
        stored = pread(f, tree_off, len(tree))
        res["hash_tree"]["stored_matches_computed"] = stored == tree
    return res


def analyse_boot(path):
    res = {"image": path.replace("\\", "/"), "size": os.path.getsize(path)}
    with open(path, "rb") as f:
        head = f.read(4096)
        res["magic"] = head[:8].decode("ascii", "replace")
        res["header_version"] = struct.unpack_from("<I", head, 40)[0] if res["magic"] == "ANDROID!" else None
        f.seek(max(0, res["size"] - 64))
        tail = f.read(64)
        res["avb_footer_present"] = b"AVBf" in tail
        res["avb0_present_in_first_4k"] = b"AVB0" in head
    return res


def main(argv):
    global VERITY_KEY
    boot = None
    images = []
    i = 0
    while i < len(argv):
        if argv[i] == "--boot":
            boot = argv[i + 1]
            i += 2
        elif argv[i] == "--verity-key":
            VERITY_KEY = load_mincrypt_key(argv[i + 1])
            i += 2
        else:
            images.append(argv[i])
            i += 1
    if not images and not boot:
        print(__doc__, file=sys.stderr)
        return 64
    out = {"tool": "verity_fec_check.py", "images": [], "boot": None, "verity_key": None}
    if VERITY_KEY is not None:
        out["verity_key"] = {k: v for k, v in VERITY_KEY.items() if k != "n"}
    for p in images:
        log(f"Analyse {p}")
        try:
            out["images"].append(analyse_image(p))
        except Exception as exc:  # resultat d'erreur consigne, pas masque
            out["images"].append({"image": p, "errors": [f"exception: {exc!r}"]})
    if boot:
        out["boot"] = analyse_boot(boot)
    json.dump(out, sys.stdout, indent=2, ensure_ascii=True)
    print()
    ok = all(not r.get("errors") and r.get("root_hash_matches_table") and r.get("fec_data_hash_matches_header")
             for r in out["images"])
    return 0 if ok else 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
