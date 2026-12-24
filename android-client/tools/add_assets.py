#!/usr/bin/env python3
"""Thêm hình ảnh, âm thanh, bố cục vào APK chưa ký để điện thoại không phải tải từ server.

    python3 tools/add_assets.py <apk vào> <apk ra>

Chọn file: /assets/hvbv-pack toàn bộ; /classic-game chỉ những thư mục mà client có nhắc tới. Thiếu file nào thì app tự
tải file đó từ server, nên bỏ sót không làm hỏng game. Bản sao trong repo thiếu 223 file giọng hô chiêu .mp3; muốn kèm luôn
thì đặt biến GAME_DIR trỏ tới thư mục academy.classic.game-dir của server. PNG/OGG để nguyên không nén (đọc nhanh), JSON/atlas thì nén.
"""
import os
import re
import sys
import zipfile
import zlib
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
STATIC = REPO / "src/main/resources/static"
RES = REPO / "src/main/java/com/academy/arena/game/assets/res"
GAME = os.environ.get("GAME_DIR")
ALL = ["sanim", "seffect", "sbuff", "sbody", "uieffect", "music"]  # đường dẫn ghép theo mã tướng/chiêu lúc chạy
STORED = {".png", ".jpg", ".ogg", ".mp3"}
TEXT = {".json", ".atlas", ".fnt", ".txt", ".js", ".ttf"}


def pick():
    """(đường dẫn trên web, file thật) của mọi file cần đóng gói."""
    client = "\n".join(
        p.read_text(encoding="utf-8", errors="ignore")
        for p in (STATIC / "classic").rglob("*") if p.suffix in {".js", ".css", ".json"})
    folders = [RES / d for d in ALL]
    for group in ("icon", "images"):
        folders += [d for d in (RES / group).iterdir() if d.is_dir() and re.search(rf"\b{re.escape(d.name)}/", client)]
    files = [p for d in folders for p in d.rglob("*")]
    files += [p for g in ("icon", "images") for p in (RES / g).iterdir()]
    out = {"/classic-game/res/" + p.relative_to(RES).as_posix(): p for p in files}
    if GAME:  # thư mục server đang dùng được ưu tiên hơn bản sao trong repo
        for d in folders:
            top = Path(GAME) / "res" / d.relative_to(RES)
            out.update({"/classic-game/res/" + p.relative_to(Path(GAME) / "res").as_posix(): p for p in top.rglob("*")})
    out = list(out.items())
    out += [("/" + p.relative_to(STATIC).as_posix(), p) for p in (STATIC / "assets/hvbv-pack").rglob("*")]
    return sorted((w, p) for w, p in out if p.is_file() and p.suffix in STORED | TEXT)


def add(z, name, data, stored):
    info = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
    info.compress_type = zipfile.ZIP_STORED if stored else zipfile.ZIP_DEFLATED
    if stored:  # Android đọc thẳng từ APK khi dữ liệu nằm ở vị trí chia hết cho 4
        pad = -(z.fp.tell() + 30 + len(name.encode())) % 4
        info.extra = b"\0" * pad
    z.writestr(info, data)


def main(src, dst):
    index = []
    total = 0
    with zipfile.ZipFile(src) as base, zipfile.ZipFile(dst, "w") as z:
        for i in base.infolist():
            add(z, i.filename, base.read(i), i.compress_type == zipfile.ZIP_STORED)
        for web, path in pick():
            data = path.read_bytes()
            add(z, "assets/pack" + web, data, path.suffix in STORED)
            index.append(f"{zlib.crc32(data):x} {len(data)} {web}\n")  # cùng định dạng với /client/files.txt
            total += len(data)
        add(z, "assets/pack/index.txt", "".join(index).encode(), False)
    print(f"Đã thêm {len(index)} file, {total / 1e6:.0f} MB")


if __name__ == "__main__":
    main(*sys.argv[1:3])
