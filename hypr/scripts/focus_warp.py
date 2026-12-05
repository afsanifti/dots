#!/usr/bin/env python3
import json, subprocess, sys

direction = sys.argv[1]
subprocess.run(["hyprctl", "dispatch", f"hl.dsp.focus({{ direction = \"{direction}\" }})"], check=False)
raw = subprocess.check_output(["hyprctl", "-j", "activewindow"]).decode()
win = json.loads(raw)
if "at" in win and "size" in win:
    cx = win["at"][0] + win["size"][0] // 2
    cy = win["at"][1] + win["size"][1] // 2
    subprocess.run(["hyprctl", "dispatch", f"hl.dsp.cursor.move({{ x = {cx}, y = {cy} }})"], check=False)
