#!/usr/bin/env python3
import json
import os
import socket
import sys

first_window = {}

def hypr_paths():
    rt = os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") or ""
    hypr_dir = os.path.join(rt, "hypr")
    if not sig and os.path.isdir(hypr_dir):
        cands = [
            d for d in os.listdir(hypr_dir)
            if os.path.isdir(os.path.join(hypr_dir, d))
            and os.path.exists(os.path.join(hypr_dir, d, ".socket.sock"))
        ]
        cands.sort(key=lambda d: os.path.getmtime(os.path.join(hypr_dir, d)), reverse=True)
        if cands:
            sig = cands[0]
    base = os.path.join(hypr_dir, sig)
    return os.path.join(base, ".socket.sock"), os.path.join(base, ".socket2.sock")

def sock_request(sock_path: str, cmd: str, max_bytes: int = 8388608) -> str:
    if not sock_path or not os.path.exists(sock_path):
        return ""
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.settimeout(1.5)
        s.connect(sock_path)
        s.sendall(cmd.encode("utf-8"))
        chunks = []
        while True:
            data = s.recv(65536)
            if not data:
                break
            chunks.append(data)
            if sum(len(c) for c in chunks) >= max_bytes:
                break
        return b"".join(chunks).decode("utf-8", errors="replace").strip()

def parse_json_safe(raw: str, fallback):
    if not raw:
        return fallback
    try:
        return json.loads(raw)
    except Exception:
        return fallback

def build_state(sock_path: str):
    active_obj = parse_json_safe(sock_request(sock_path, "j/activeworkspace", 262144), {})
    clients_obj = parse_json_safe(sock_request(sock_path, "j/clients", 8388608), [])
    if not isinstance(clients_obj, list):
        clients_obj = []

    active_id = 1
    if isinstance(active_obj, dict) and active_obj.get("id") is not None:
        try:
            active_id = int(active_obj["id"])
        except Exception:
            active_id = 1

    occ = {}
    for c in clients_obj:
        if not isinstance(c, dict):
            continue
        ws_id = (c.get("workspace") or {}).get("id", -1)
        try:
            ws_id = int(ws_id)
        except Exception:
            continue
        if ws_id < 1 or ws_id > 8:
            continue
        addr = str(c.get("address") or "")
        cls = str(c.get("class") or c.get("initialClass") or "").strip().lower()
        if not cls:
            continue
        occ.setdefault(ws_id, []).append({"address": addr, "cls": cls})

    for ws in list(first_window.keys()):
        if ws not in occ:
            del first_window[ws]
        else:
            valid_addrs = {w["address"] for w in occ[ws]}
            if first_window[ws]["address"] not in valid_addrs:
                first_window[ws] = occ[ws][0]

    for ws, items in occ.items():
        if ws not in first_window:
            first_window[ws] = items[0]

    ws_map = {str(ws): win for ws, win in first_window.items()}
    return {"activeWs": active_id, "workspaces": ws_map}

def main() -> int:
    if len(sys.argv) < 2:
        return 1
    mode = sys.argv[1]
    sock_path, sock2_path = hypr_paths()

    if mode == "focus" and len(sys.argv) >= 3:
        ws = int(sys.argv[2])
        resp = sock_request(sock_path, f"/dispatch hl.dsp.focus({{ workspace = {ws} }})")
        if resp and resp != "ok":
            sys.stderr.write(resp + "\n")
        return 0

    if mode == "state":
        print(json.dumps(build_state(sock_path)), flush=True)
        return 0

    if mode == "watch":
        print(json.dumps(build_state(sock_path)), flush=True)
        if not sock2_path or not os.path.exists(sock2_path):
            return 0
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
            s.connect(sock2_path)
            buf = ""
            while True:
                data = s.recv(4096).decode(errors="ignore")
                if not data:
                    break
                buf += data
                if "\n" in buf:
                    lines = buf.split("\n")
                    buf = lines.pop()
                    if any(l.startswith(("workspace>>", "workspacev2>>", "openwindow>>", "closewindow>>", "movewindow>>", "movewindowv2>>", "focusedmon>>")) for l in lines):
                        print(json.dumps(build_state(sock_path)), flush=True)
        return 0

    return 1

if __name__ == "__main__":
    raise SystemExit(main())
