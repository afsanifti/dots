-- ============================================================================
-- HYPRLAND KEYBINDINGS (~/.config/hypr/keybinds.lua)
-- ============================================================================

local mainMod     = "SUPER"
local terminal    = "kitty"
local fileManager = "luciole"
local menu        = "vicinae toggle"
local browser     = "helium-browser"

-- --------------------
-- APPS & LAUNCHERS
-- --------------------
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + W",      hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + Space",  hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + R",      hl.dsp.exec_cmd(menu))

-- --------------------
-- WINDOW MANAGEMENT
-- --------------------
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))

-- --------------------
-- FOCUS & RESIZE
-- --------------------
-- Window focus + cursor warp
hl.bind(mainMod .. " + left",  hl.dsp.exec_cmd("python3 /home/knoight/.config/hypr/scripts/focus_warp.py left"))
hl.bind(mainMod .. " + right", hl.dsp.exec_cmd("python3 /home/knoight/.config/hypr/scripts/focus_warp.py right"))
hl.bind(mainMod .. " + up",    hl.dsp.exec_cmd("python3 /home/knoight/.config/hypr/scripts/focus_warp.py up"))
hl.bind(mainMod .. " + down",  hl.dsp.exec_cmd("python3 /home/knoight/.config/hypr/scripts/focus_warp.py down"))

-- Resize active window
hl.bind(mainMod .. " + ALT + right", hl.dsp.window.resize({ x = 40,  y = 0,   relative = true }), { repeat_bind = true })
hl.bind(mainMod .. " + ALT + left",  hl.dsp.window.resize({ x = -40, y = 0,   relative = true }), { repeat_bind = true })
hl.bind(mainMod .. " + ALT + up",    hl.dsp.window.resize({ x = 0,   y = -40, relative = true }), { repeat_bind = true })
hl.bind(mainMod .. " + ALT + down",  hl.dsp.window.resize({ x = 0,   y = 40,  relative = true }), { repeat_bind = true })

-- --------------------
-- WORKSPACES & OVERVIEW
-- --------------------
-- Switch (Super + 0..9) and move window (Super + Shift/Alt + 0..9)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
    hl.bind(mainMod .. " + ALT + " .. key,   hl.dsp.window.move({ workspace = i }))
end

-- Relative workspace navigation
hl.bind(mainMod .. " + CTRL + right",         hl.dsp.focus({ workspace = "r+1" }))
hl.bind(mainMod .. " + CTRL + left",          hl.dsp.focus({ workspace = "r-1" }))
hl.bind(mainMod .. " + CTRL + SHIFT + right", hl.dsp.window.move({ workspace = "r+1" }))
hl.bind(mainMod .. " + CTRL + SHIFT + left",  hl.dsp.window.move({ workspace = "r-1" }))

-- Special workspace (scratchpad) & WorkspaceOverview
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind("Super_L",         hl.dsp.exec_cmd("/home/knoight/.config/hypr/scripts/toggle_overview.sh"), { release = true })

-- --------------------
-- SCREENSHOTS & RECORDING
-- --------------------
hl.bind(mainMod .. " + SHIFT + S",       hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy && notify-send "Screenshot copied"'))
hl.bind(mainMod .. " + SHIFT + ALT + S", hl.dsp.exec_cmd('mkdir -p ~/Pictures && grim ~/Pictures/shot-$(date +%Y%m%d-%H%M%S).png && notify-send "Screenshot saved"'))
hl.bind(mainMod .. " + SHIFT + R",       hl.dsp.exec_cmd("/home/knoight/.config/hypr/scripts/record_screen.sh"))
hl.bind(mainMod .. " + ALT + R",         hl.dsp.exec_cmd("/home/knoight/.config/hypr/scripts/record_screen.sh --fullscreen --audio"))

-- --------------------
-- WALLPAPER & CLIPBOARD
-- --------------------
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("/home/knoight/.config/hypr/scripts/pick_wallpaper.sh"))
hl.bind(mainMod .. " + ALT + W",   hl.dsp.exec_cmd("/home/knoight/.config/hypr/scripts/pick_wallpaper.sh --random"))
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd("cliphist list | fuzzel --dmenu | cliphist decode | wl-copy"))

-- --------------------
-- MOUSE & HARDWARE KEYS
-- --------------------
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })

-- Volume & LCD brightness
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Media playback (playerctl)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
