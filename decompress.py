import brotli
from pathlib import Path

root = Path(r"C:\NovaColorOS\extracted")

for partition in ("system", "vendor"):
    source = root / f"{partition}.new.dat.br"
    target = root / f"{partition}.new.dat"

    print(f"Decompression de {source.name}...")

    decoder = brotli.Decompressor()

    with source.open("rb") as src, target.open("wb") as dst:
        while chunk := src.read(1024 * 1024):
            dst.write(decoder.process(chunk))

        if not decoder.is_finished():
            raise RuntimeError("Flux Brotli incomplet")

    lines = (root / f"{partition}.transfer.list").read_text().splitlines()
    expected = 0

    for line in lines[4:]:
        if line.startswith("new "):
            ranges = list(map(int, line.split()[1].split(",")))[1:]
            expected += sum(b-a for a,b in zip(ranges[::2], ranges[1::2])) * 4096

    if target.stat().st_size != expected:
        raise RuntimeError(f"Taille incorrecte : {target.name}")

    print(f"OK : {target.name} - {target.stat().st_size} octets")
