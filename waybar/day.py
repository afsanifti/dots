#!/usr/bin/env python3
import datetime, json

now = datetime.datetime.now()
day_name = now.strftime("%A")

text = (
    f"<span font_desc='Google Sans Flex Medium 13' letter_spacing='800'>"
    f"{day_name}"
    f"</span>"
)

print(json.dumps({
    "text": text,
    "tooltip": now.strftime("%d %B %Y")
}), flush=True)
