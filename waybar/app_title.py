#!/usr/bin/env python3
import glob, html, json, os, socket, subprocess

def find_hypr_env():
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    if sig:
        return sig
    socks = sorted(glob.glob(f"/run/user/{os.getuid()}/hypr/*/.socket2.sock"), key=os.path.getmtime, reverse=True)
    return os.path.basename(os.path.dirname(socks[0])) if socks else ""

SIG = find_hypr_env()
ENV = os.environ.copy()
if SIG:
    ENV["HYPRLAND_INSTANCE_SIGNATURE"] = SIG

def get_active():
    try:
        out = subprocess.check_output(["hyprctl", "activewindow", "-j"], env=ENV, text=True)
        w = json.loads(out)
        cls = (w.get("initialClass") or w.get("class") or "").strip()
        title = (w.get("title") or "").strip()
        if not cls and not title:
            return {"text": "Desktop"}
        if "." in cls:
            cls = cls.split(".")[-1]
        cls = cls[:1].upper() + cls[1:]
        if len(title) > 36:
            title = title[:35] + "…"
        c_esc = html.escape(cls)
        t_esc = html.escape(title)
        l1 = f"<span font_desc='Roboto Serif Italic 11.5' letter_spacing='900'>{c_esc}</span>"
        l2 = f"<span font_desc='Google Sans Flex Medium 8.5' line_height='0.88' alpha='85%'>{t_esc}</span>"
        return {"text": l1 + chr(13) + l2}
    except Exception as e:
        return {"text": html.escape(str(e))}

print(json.dumps(get_active()), flush=True)

sock_path = f"/run/user/{os.getuid()}/hypr/{SIG}/.socket2.sock"
with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
    s.connect(sock_path)
    buf = ""
    while True:
        chunk = s.recv(4096).decode("utf-8", errors="ignore")
        if not chunk:
            break
        buf += chunk
        while chr(10) in buf:
            line, buf = buf.split(chr(10), 1)
            if line.startswith(("activewindow>>", "activewindowv2>>", "windowtitle>>", "closewindow>>")):
                print(json.dumps(get_active()), flush=True)
