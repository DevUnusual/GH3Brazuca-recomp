"""Write a freshly formatted, empty 8 MB PS2 memory card image (raw 528-byte pages).

Layout follows the superblock/FAT/entry structures in PCSX2's MemoryCardFolder.h
(GPLv3, as this project): 8192 clusters of 2 pages, indirect FAT at cluster 8,
FAT at clusters 9-40, data from cluster 41, root directory in data cluster 0.
Usage: python recomp/make_memcard.py <out.ps2>   then PS2RECOMP_MEMCARD=<out.ps2>
"""
import struct
import sys

PAGE, SPARE, PAGES, PPC, PPB = 512, 16, 16384, 2, 16
CLUSTERS = PAGES // PPC
ALLOC_OFFSET = CLUSTERS // 0x100 + 9          # 41
ALLOC_END = CLUSTERS - 0x10 - ALLOC_OFFSET    # 8135
IFC, FAT_FIRST, FAT_COUNT = 8, 9, CLUSTERS // 256

_ECC_TABLE = None


def _ecc_table():
    # Same table as PCSX2's FolderMemoryCard::CalculateECC: column parity per byte value.
    global _ECC_TABLE
    if _ECC_TABLE is None:
        t = []
        for v in range(256):
            bits = [(v >> b) & 1 for b in range(8)]
            c = 0
            for i, mask in enumerate((0x55, 0x33, 0x0F)):
                c |= (bin(v & mask).count("1") & 1) << i
                c |= (bin(v & (~mask & 0xFF)).count("1") & 1) << (i + 4)
            c |= (sum(bits) & 1) << 7
            t.append(c)
        _ECC_TABLE = t
    return _ECC_TABLE


def ecc128(data):
    t, e0, e1, e2 = _ecc_table(), 0, 0, 0
    for i, b in enumerate(data):
        c = t[b]
        e0 ^= c
        if c & 0x80:
            e1 ^= ~i & 0xFF
            e2 ^= i
    return bytes(((~e0) & 0x77, (~e1) & 0x7F, (~e2) & 0x7F))


def raw_page(data):
    data = data.ljust(PAGE, b"\xff")
    ecc = b"".join(ecc128(data[i:i + 128]) for i in range(0, PAGE, 128))
    return data + ecc + b"\0" * (SPARE - len(ecc))


def entry(mode, length, name):
    when = struct.pack("<BBBBBBH", 0, 0, 0, 12, 17, 11, 2026)
    e = struct.pack("<II8sII8sI28x32s", mode, length, when, 0, 0, when, 0, name)
    return e.ljust(PAGE, b"\0")


def build():
    pages = [b"\xff" * (PAGE + SPARE)] * PAGES
    sb = struct.pack("<28s12sHHHHIIIIII8x", b"Sony PS2 Memory Card Format ", b"1.2.0.0",
                     PAGE, PPC, PPB, 0xFF00, CLUSTERS, ALLOC_OFFSET, ALLOC_END, 0,
                     PAGES // PPB - 1, PAGES // PPB - 2)
    sb += struct.pack("<32I", IFC, *([0] * 31)) + struct.pack("<32I", *([0xFFFFFFFF] * 32))
    sb += bytes((2, 0x52))
    pages[0] = raw_page(sb)

    def put_cluster(cluster, data):
        for p in range(PPC):
            pages[cluster * PPC + p] = raw_page(data[p * PAGE:(p + 1) * PAGE])

    put_cluster(IFC, struct.pack("<256I", *[FAT_FIRST + i if i < FAT_COUNT else 0xFFFFFFFF for i in range(256)]))
    fat = [0x7FFFFFFF if c < ALLOC_END else 0xFFFFFFFF for c in range(FAT_COUNT * 256)]
    fat[0] = 0xFFFFFFFF  # root directory: last cluster, in use
    for i in range(FAT_COUNT):
        put_cluster(FAT_FIRST + i, struct.pack("<256I", *fat[i * 256:(i + 1) * 256]))
    put_cluster(ALLOC_OFFSET, entry(0x8427, 2, b".") + entry(0xA426, 0, b".."))
    return b"".join(pages)


if __name__ == "__main__":
    image = build()
    assert len(image) == PAGES * (PAGE + SPARE)
    assert image[:28] == b"Sony PS2 Memory Card Format "
    # Erased 128 bytes of 0x00 have the known all-ones parity ECC from PCSX2's table (row 0 = 0x00).
    assert ecc128(bytes(128)) == bytes((0x77, 0x7F, 0x7F))
    root = (ALLOC_OFFSET * PPC) * (PAGE + SPARE)
    assert struct.unpack_from("<I", image, root)[0] == 0x8427 and image[root + 0x40] == ord(".")
    with open(sys.argv[1], "wb") as f:
        f.write(image)
    print(f"wrote formatted 8 MB card {sys.argv[1]}")
