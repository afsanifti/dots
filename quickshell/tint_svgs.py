#!/usr/bin/env python3
import pathlib
import re
import sys
import time
import xml.etree.ElementTree as ET

HOME = pathlib.Path.home()
COLORS_CSS = HOME / ".config/waybar/colors.css"
QS_ASSETS = HOME / ".config/quickshell/assets"
WB_ASSETS = HOME / ".config/waybar/assets"
SHAPE_TAGS = {"path", "circle", "ellipse", "rect", "polygon", "polyline"}


def get_tertiary_hex(css_path: pathlib.Path, fallback: str = "#eab8c8") -> str:
    if not css_path.exists():
        return fallback
    text = css_path.read_text(encoding="utf-8", errors="ignore")
    m = re.search(r"@define-color\s+tertiary\s+(#[0-9a-fA-F]{6})\s*;", text)
    return m.group(1) if m else fallback


def find_source_svg(name: str) -> pathlib.Path | None:
    candidates = [
        QS_ASSETS / name,
        WB_ASSETS / name,
        HOME / ".config/quickshell" / name,
        HOME / ".config/waybar" / name,
    ]
    for c in candidates:
        if c.exists():
            return c
    for p in HOME.rglob(name):
        if ".cache" not in p.parts:
            return p
    return None


def tint_svg(src: pathlib.Path, dst: pathlib.Path, hex_color: str) -> None:
    ET.register_namespace("", "http://www.w3.org/2000/svg")
    tree = ET.parse(src)
    root = tree.getroot()
    for elem in root.iter():
        tag = elem.tag.split("}")[-1]
        if tag in SHAPE_TAGS:
            style = elem.attrib.get("style", "")
            if "fill:" in style:
                style = re.sub(r"fill\s*:\s*[^;]+", f"fill:{hex_color}", style)
                elem.attrib["style"] = style
            elif elem.attrib.get("fill") != "none":
                elem.attrib["fill"] = hex_color

            if "stroke:" in style:
                style = re.sub(r"stroke\s*:\s*[^;]+", f"stroke:{hex_color}", style)
                elem.attrib["style"] = style
            elif "stroke" in elem.attrib and elem.attrib["stroke"] != "none":
                elem.attrib["stroke"] = hex_color
    dst.parent.mkdir(parents=True, exist_ok=True)
    tree.write(dst, encoding="utf-8", xml_declaration=True)


def run_once() -> str:
    hex_color = get_tertiary_hex(COLORS_CSS)
    for base_name, out_name in [("bun.svg", "bun-tertiary.svg"), ("arrow.svg", "arrow-tertiary.svg"), ("bolt.svg", "bolt-charging.svg")]:
        src = find_source_svg(base_name)
        if src is not None:
            tint_svg(src, QS_ASSETS / out_name, hex_color)
            print(f"Tinted {src} -> {QS_ASSETS / out_name} ({hex_color})", flush=True)
        else:
            print(f"Warning: {base_name} not found", flush=True)
    return hex_color


def watch_loop() -> None:
    last_mtime = COLORS_CSS.stat().st_mtime_ns if COLORS_CSS.exists() else 0
    last_hex = run_once()
    while True:
        time.sleep(0.5)
        if not COLORS_CSS.exists():
            continue
        mtime = COLORS_CSS.stat().st_mtime_ns
        if mtime != last_mtime:
            last_mtime = mtime
            time.sleep(0.15)
            new_hex = get_tertiary_hex(COLORS_CSS, last_hex)
            last_hex = run_once() if new_hex != last_hex or True else last_hex


if __name__ == "__main__":
    if "--watch" in sys.argv:
        watch_loop()
    else:
        run_once()
