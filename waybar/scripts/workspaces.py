#!/usr/bin/env python3
import json, os, socket, subprocess, sys

ICONS = {
    "kitty": "", "alacritty": "", "foot": "",
    "helium": "", "google-chrome": "", "chromium": "",
    "firefox": "", "zen": "",
    "code": "󰨞", "code-oss": "󰨞",
    "obsidian": "󰠮",
    "org.gnome.nautilus": "󰉋", "thunar": "󰉋",
    "discord": "", "vesktop": "",
    "spotify": "", "mpv": "", "vlc": "󰕼",
    "figma": "", "gimp": "",
}

first_window = {}

def hypr_json(cmd):
    out = subprocess.check_output(["hyprctl", "-j", cmd], text=True)
    return json.loads(out)

def render():
    active_id = hypr_json("activeworkspace")["id"]
    clients = hypr_json("clients")
    occ = {}
    for c in clients:
        ws = c.get("workspace", {}).get("id", -1)
        if ws < 1 or ws > 16:
            continue
        addr = c.get("address")
        cls = (c.get("class") or "").lower()
        occ.setdefault(ws, []).append((addr, cls))

    for ws in list(first_window.keys()):
        if ws not in occ:
            del first_window[ws]
        else:
            valid_addrs = {a for a, _ in occ[ws]}
            if first_window[ws][0] not in valid_addrs:
                first_window[ws] = occ[ws][0]
    for ws, items in occ.items():
        if ws not in first_window:
            first_window[ws] = items[0]

    parts = []
    for ws in range(1, 17):
        is_active = (ws == active_id)
        is_occ = (ws in first_window)
        if is_active:
            glyph = ICONS.get(first_window[ws][1], "󰣆") if is_occ else "•"
            parts.append(f"<span background=\x27#D0BCFF\x27 foreground=\x27#1C1B1F\x27 weight=\x27bold\x27> {glyph} </span>")
        elif is_occ:
            glyph = ICONS.get(first_window[ws][1], "󰣆")
            parts.append(f"<span background=\x27#322F37\x27 foreground=\x27#CAC4D0\x27> {glyph} </span>")
        else:
            parts.append("<span foreground=\x27#625B71\x27>•</span>")

    text = "  ".join(parts)
    print(json.dumps({"text": text, "markup": "pango"}), flush=True)

render()
sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
rt = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
sock_path = f"{rt}/hypr/{sig}/.socket2.sock"
with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
    s.connect(sock_path)
    buf = ""
    while True:
        data = s.recv(4096).decode(errors="ignore")
        if not data:
            break
        buf += data
        if "\n" in buf:
            lines = buf.split("\n")
            buf = lines.pop()
            if any(l.startswith(("workspace>>", "openwindow>>", "closewindow>>", "movewindow>>")) for l in lines):
                render()
