"""Check universal app layout, SHA-256 page seals and resources (not Apple trust)."""
import hashlib
from pathlib import Path
import plistlib
import struct
import sys
import zipfile


def require(condition, detail):
    if not condition:
        raise ValueError(detail)


def verify_slice(binary, cpu, info, resources, identifier):
    magic, arch, _, kind, ncmds = struct.unpack_from("<5I", binary)
    require((magic, arch, kind) == (0xfeedfacf, cpu, 2), "invalid Mach-O slice")
    offset = 32
    for _ in range(ncmds):
        cmd, length = struct.unpack_from("<II", binary, offset)
        if cmd == 0x1d:  # LC_CODE_SIGNATURE
            start, size = struct.unpack_from("<II", binary, offset+8)
            break
        offset += length
    else:
        raise ValueError("missing LC_CODE_SIGNATURE")
    require(start+size == len(binary), "truncated slice or unsigned trailing bytes")
    signature = binary[start:start+size]
    magic, size, count = struct.unpack_from(">3I", signature)
    require(magic == 0xfade0cc0 and size <= len(signature), "invalid signature header")
    blobs = {}
    for i in range(count):
        slot, pos = struct.unpack_from(">II", signature, 12+8*i)
        require(slot not in blobs, f"duplicate code signing slot {slot}")
        length = struct.unpack_from(">I", signature, pos+4)[0]
        require(pos+length <= size, "invalid signature slot bounds")
        blobs[slot] = signature[pos:pos+length]
    cd = blobs[0]
    magic, _, _, flags, offset, ident, special, pages, limit, width, algo, _, power = struct.unpack_from(">9I4B", cd)
    require(magic == 0xfade0c02 and width == 32 and algo == 2, "expected SHA-256 CodeDirectory")
    require(bytes(cd[ident:]).split(b"\0",1)[0] == identifier.encode(), "bundle identifier mismatch")
    page = 1 << power
    require(limit == start and pages == (limit+page-1)//page, "incomplete signed region")
    for slot, data in [(1, info), (2, blobs[2]), (3, resources)]:
        begin = offset-slot*width
        require(special >= slot and cd[begin:begin+width] == hashlib.sha256(data).digest(),
                f"bad special slot {slot}")
    for i in range(pages):
        digest = hashlib.sha256(binary[i*page:min(limit,(i+1)*page)]).digest()
        require(cd[offset+i*width:offset+(i+1)*width] == digest, f"invalid page {i}")
    print(hex(cpu), "ad hoc" if flags & 2 else "CMS", pages, "verified pages")


def verify(path):
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        require(len(names) == len(set(names)), "duplicate ZIP entries")
        root = "OrcInc.app/Contents/"
        info = z.read(root+"Info.plist")
        metadata = plistlib.loads(info)
        require(metadata["CFBundleExecutable"] == "OrcInc", "wrong executable")
        exe = z.getinfo(root+"MacOS/OrcInc")
        require((exe.external_attr >> 16) & 0o111 == 0o111, "lost executable permissions")
        seals = z.read(root+"_CodeSignature/CodeResources")
        files = plistlib.loads(seals)["files2"]
        actual = {n[len(root):] for n in names if n.startswith(root+"Resources/") and not n.endswith("/")}
        require("Resources/OrcInc.pck" in actual and actual == set(files), "unsealed or missing resources")
        for name in actual:
            require(hashlib.sha256(z.read(root+name)).digest() == files[name]["hash2"], "invalid "+name)
        fat = memoryview(z.read(exe))
        require(struct.unpack_from(">II", fat) == (0xcafebabe, 2), "expected universal binary")
        cpus = set()
        for i in range(2):
            cpu, _, start, size, alignment = struct.unpack_from(">5I", fat, 8+20*i)
            require(start % (1 << alignment) == 0, "bad slice alignment")
            verify_slice(fat[start:start+size], cpu, info, seals, metadata["CFBundleIdentifier"])
            cpus.add(cpu)
        require(cpus == {0x01000007, 0x0100000c}, "expected Intel and Apple Silicon")
        print("OrcInc.app", metadata["CFBundleShortVersionString"], "integrity OK")


if __name__ == "__main__":
    verify(Path(sys.argv[1] if len(sys.argv)>1 else "downloads/OrcInc-macOS.zip"))
