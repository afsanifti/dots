#!/usr/bin/env python3
import datetime, json

now = datetime.datetime.now()
hour = now.strftime("%I").lstrip("0") or "12"
minute = now.strftime("%M")
day = str(now.day)
month = now.strftime("%b")

text = (
    f"<span font_desc='Google Sans Flex Medium 13' letter_spacing='900'>"
    f"{hour}:{minute} "
    f"<span size='13800' rise='350'>●</span> "
    f"{day} {month}"
    f"</span>"
)

print(json.dumps({
    "text": text,
    "tooltip": now.strftime("%A, %d %B %Y")
}), flush=True)
