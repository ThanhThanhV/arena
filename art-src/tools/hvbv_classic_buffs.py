#!/usr/bin/env python3
"""Trích xuất toàn bộ 65 icon buff/debuff gốc từ res/plist/buff.plist + buff.png sang hvbv-pack/ui/buff/."""
import os
import plistlib
import re
import sys
from PIL import Image


def parse_rect(raw: str):
    nums = [int(x) for x in re.findall(r"-?\d+", raw)]
    return nums[0], nums[1], nums[2], nums[3]


def main():
    if len(sys.argv) < 3:
        print("Usage: hvbv_classic_buffs.py <apk_assets_dir> <hvbv_pack_dir>")
        sys.exit(1)
    apk_dir, pack_dir = sys.argv[1], sys.argv[2]
    plist_path = os.path.join(apk_dir, "res", "plist", "buff.plist")
    png_path = os.path.join(apk_dir, "res", "plist", "buff.png")
    out_dir = os.path.join(pack_dir, "ui", "buff")
    os.makedirs(out_dir, exist_ok=True)

    with open(plist_path, "rb") as f:
        pl = plistlib.load(f)
    sheet = Image.open(png_path).convert("RGBA")

    count = 0
    for name, meta in (pl.get("frames") or {}).items():
        rect_str = meta.get("frame") or meta.get("textureRect")
        if not rect_str:
            continue
        rotated = bool(meta.get("rotated") or meta.get("textureRotated"))
        x, y, w, h = parse_rect(rect_str)
        if rotated:
            crop = sheet.crop((x, y, x + h, y + w)).rotate(90, expand=True)
        else:
            crop = sheet.crop((x, y, x + w, y + h))
        crop.save(os.path.join(out_dir, name))
        count += 1
    print(f"Extracted {count} original buff/debuff icons to {out_dir}")


if __name__ == "__main__":
    main()
