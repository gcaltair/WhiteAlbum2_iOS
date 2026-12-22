#!/usr/bin/env python3
import struct
import hashlib
import os

pck_path = "build/WA2.app/Contents/Resources/wa2.pck"
with open(pck_path, "rb") as f:
    data = f.read()

magic, pack_version, major, minor, patch, flags, file_base, dir_offset = struct.unpack_from("<4sIIIIIQQ", data, 0)
header_rest = data[40:int(file_base)]

pos = int(dir_offset)
file_count, = struct.unpack_from("<I", data, pos)
pos += 4

replacements = {
    "main.tscn": "main.tscn",
    "shader/weather_mode1.gdshader": "shader/weather_mode1.gdshader",
    "shader/weather_mode3.gdshader": "shader/weather_mode3.gdshader",
    "shader/weather_mode4.gdshader": "shader/weather_mode4.gdshader",
    "shader/weather_mode6.gdshader": "shader/weather_mode6.gdshader",
}

entries = []
replaced_count = 0
for _ in range(file_count):
    path_len, = struct.unpack_from("<I", data, pos)
    raw_path = data[pos+4:pos+4+path_len]
    clean_path = raw_path.rstrip(b"\x00").decode("utf-8")
    ofs, size = struct.unpack_from("<QQ", data, pos+4+path_len)
    md5 = data[pos+20+path_len:pos+36+path_len]
    eflags, = struct.unpack_from("<I", data, pos+36+path_len)
    pos += 40 + path_len
    if clean_path in replacements:
        new_bytes = open(replacements[clean_path], "rb").read()
        new_md5 = hashlib.md5(new_bytes).digest()
        entries.append((raw_path, new_bytes, new_md5, eflags, clean_path, True))
        replaced_count += 1
        print(f"Replacing {clean_path} ({len(new_bytes)} bytes)")
    else:
        old_bytes = data[int(file_base + ofs) : int(file_base + ofs + size)]
        entries.append((raw_path, old_bytes, md5, eflags, clean_path, False))

out = bytearray()
out.extend(b"\x00" * 40)
out.extend(header_rest)
assert len(out) == file_base

dir_entries = []
for raw_path, content, md5, eflags, clean_path, replaced in entries:
    while (len(out) - file_base) % 16 != 0:
        out.append(0)
    rel_ofs = len(out) - file_base
    out.extend(content)
    dir_entries.append((raw_path, rel_ofs, len(content), md5, eflags, clean_path, replaced))

while len(out) % 16 != 0:
    out.append(0)
new_dir_offset = len(out)

out.extend(struct.pack("<I", len(dir_entries)))
for raw_path, rel_ofs, size, md5, eflags, clean_path, replaced in dir_entries:
    out.extend(struct.pack("<I", len(raw_path)))
    out.extend(raw_path)
    out.extend(struct.pack("<QQ", rel_ofs, size))
    out.extend(md5)
    out.extend(struct.pack("<I", eflags))

new_header = struct.pack("<4sIIIIIQQ", magic, pack_version, major, minor, patch, flags, file_base, new_dir_offset)
out[0:40] = new_header

with open(pck_path, "wb") as f:
    f.write(out)

print(f"Successfully repacked {pck_path}: replaced {replaced_count} files, total size {len(out)} bytes.")
