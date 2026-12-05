#!/usr/bin/env python3
import os, re, subprocess, time

last_wp = ""
while True:
    try:
        out = subprocess.check_output(["awww", "query"], stderr=subprocess.DEVNULL).decode()
        m = re.search(r"image:\s*(.+)", out)
        if m:
            wp = m.group(1).strip()
            if wp and os.path.isfile(wp) and wp != last_wp:
                last_wp = wp
                subprocess.run(["matugen", "image", wp, "--source-color-index", "0"], check=False)
    except Exception:
        pass
    time.sleep(1)
