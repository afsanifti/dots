import datetime
#!/usr/bin/env python3
import json, os, socket, subprocess, threading
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gtk, Pango, Gdk, Gio, GLib, GtkLayerShell

CSS = b"""

.ws-clock-label {
  color: #f3edf7;
  margin-left: 24px;
}

.ws-day-label {
  color: #f3edf7;
  margin-right: 24px;
}

@import url("file:///home/knoight/.config/waybar/colors.css");

window, eventbox { background-color: transparent; }

.ws-pill {
  background-color: transparent;
  background-image:
    linear-gradient(
      180deg,
      @surface_container_highest 0%,
      @surface_container_highest 52%,
      mix(@surface_container_highest, @surface_tint, 0.32) 100%
    ),
    linear-gradient(
      180deg,
      alpha(@surface_container, 0.70) 0%,
      alpha(@surface_tint, 0.70) 100%
    );
  background-origin: padding-box, border-box;
  background-clip: padding-box, border-box;
  border: 1px solid transparent;
  border-radius: 999px;
  padding: 7px 7px;
  box-shadow: inset 0 -6px 9px -3px alpha(@surface_tint, 0.42);
}

.ws-dot {
  min-width: 6px;
  min-height: 6px;
  border-radius: 999px;
  background-color: alpha(@on_surface, 0.35);
}

.ws-active {
  min-width: 26px;
  min-height: 26px;
  border-radius: 999px;
  background-color: @surface_tint;
  margin: 0 2px;
}

.ws-active-core {
  min-width: 6px;
  min-height: 6px;
  border-radius: 999px;
  background-color: @on_secondary;
}

.ws-occ {
  min-width: 26px;
  min-height: 26px;
  border-radius: 999px;
  background-color: alpha(@surface_container, 0.85);
  margin: 0 2px;
}

.ws-occ-start { border-radius: 999px 4px 4px 999px; margin-right: 0; padding-right: 3px; }
.ws-occ-mid { border-radius: 4px; margin-left: 0; margin-right: 0; padding: 0 3px; }
.ws-occ-end { border-radius: 4px 999px 999px 4px; margin-left: 0; padding-left: 3px; }
"""

first_window = {}
icon_cache = {}

def resolve_icon(app_class):
    key = (app_class or "").lower()
    if key in icon_cache:
        return icon_cache[key]
    theme = Gtk.IconTheme.get_default()
    gicon = None
    for app in Gio.AppInfo.get_all():
        aid = (app.get_id() or "").lower()
        exe = (app.get_executable() or "").lower()
        wm = ""
        if isinstance(app, Gio.DesktopAppInfo):
            wm = (app.get_startup_wm_class() or "").lower()
        if key and (key == wm or key in aid or key == os.path.basename(exe)):
            gicon = app.get_icon()
            if gicon:
                break
    pixbuf = None
    if gicon:
        info = theme.lookup_by_gicon(gicon, 16, Gtk.IconLookupFlags.FORCE_SIZE)
        if info:
            pixbuf = info.load_icon()
    if not pixbuf and key and theme.has_icon(key):
        pixbuf = theme.load_icon(key, 16, Gtk.IconLookupFlags.FORCE_SIZE)
    if not pixbuf:
        pixbuf = theme.load_icon("application-x-executable", 16, Gtk.IconLookupFlags.FORCE_SIZE)
    icon_cache[key] = pixbuf
    return pixbuf

def hypr_json(cmd):
    return json.loads(subprocess.check_output(["hyprctl", "-j", cmd], text=True))

class WorkspaceOverlay(Gtk.Window):
    def __init__(self):
        super().__init__()
        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.OVERLAY)
        GtkLayerShell.set_anchor(self, GtkLayerShell.Edge.TOP, True)
        GtkLayerShell.set_anchor(self, GtkLayerShell.Edge.LEFT, True)
        GtkLayerShell.set_anchor(self, GtkLayerShell.Edge.RIGHT, True)
        GtkLayerShell.set_margin(self, GtkLayerShell.Edge.TOP, 1)
        GtkLayerShell.set_exclusive_zone(self, -1)
        self.set_app_paintable(True)
        screen = self.get_screen()
        visual = screen.get_rgba_visual()
        if visual:
            self.set_visual(visual)
        prov = Gtk.CssProvider()
        prov.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(screen, prov, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        self.wrapper = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=0)
        self.wrapper.set_halign(Gtk.Align.CENTER)
        self.wrapper.set_valign(Gtk.Align.CENTER)

        self.day_label = Gtk.Label()
        self.day_label.get_style_context().add_class("ws-day-label")
        self.day_label.set_valign(Gtk.Align.CENTER)
        self.wrapper.pack_start(self.day_label, False, False, 0)

        self.pill = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=0)
        self.pill.get_style_context().add_class("ws-pill")
        self.wrapper.pack_start(self.pill, False, False, 0)

        self.clock_label = Gtk.Label()
        self.clock_label.get_style_context().add_class("ws-clock-label")
        self.clock_label.set_valign(Gtk.Align.CENTER)
        self.wrapper.pack_start(self.clock_label, False, False, 0)

        self.add(self.wrapper)
        self.update_day()
        GLib.timeout_add_seconds(1, self.update_day)
        self.refresh()
        self.show_all()

    def _apply_axes(self, label):
        attrs = label.get_attributes() or Pango.AttrList()
        attrs.change(Pango.AttrFontFeatures.new("wdth 135, wght 500, ROND 99"))
        label.set_attributes(attrs)

    def update_day(self):
        now = datetime.datetime.now()
        day_str = now.strftime("%A")
        hour = now.strftime("%I").lstrip("0") or "12"
        minute = now.strftime("%M")
        day_num = str(now.day)
        mon = now.strftime("%b")
        self.day_label.set_markup(
            f"<span font_desc='Google Sans Flex Medium 15' letter_spacing='400'>{day_str}</span>"
        )
        self._apply_axes(self.day_label)
        self.clock_label.set_markup(
            f"<span font_desc='Google Sans Flex Medium 15' letter_spacing='400'>"
            f"{hour}:{minute} <span size='14500' rise='200'>●</span> {day_num} {mon}"
            f"</span>"
        )
        self._apply_axes(self.clock_label)
        return True

    def refresh(self):
        for child in self.pill.get_children():
            self.pill.remove(child)
        active_id = hypr_json("activeworkspace")["id"]
        clients = hypr_json("clients")
        occ = {}
        for c in clients:
            ws = c.get("workspace", {}).get("id", -1)
            if 1 <= ws <= 8:
                occ.setdefault(ws, []).append((c.get("address"), (c.get("class") or "").lower()))
        for ws in list(first_window.keys()):
            if ws not in occ:
                del first_window[ws]
            elif first_window[ws][0] not in {a for a, _ in occ[ws]}:
                first_window[ws] = occ[ws][0]
        for ws, items in occ.items():
            if ws not in first_window:
                first_window[ws] = items[0]
        for ws in range(1, 9):
            is_act = (ws == active_id)
            is_occ = (ws in first_window)
            prev_occ = ((ws - 1) in first_window and (ws - 1) != active_id)
            next_occ = ((ws + 1) in first_window and (ws + 1) != active_id)
            ev = Gtk.EventBox()
            ev.set_above_child(True)
            ev.add_events(Gdk.EventMask.BUTTON_PRESS_MASK)
            ev.connect("realize", lambda w: w.get_window().set_cursor(Gdk.Cursor.new_from_name(Gdk.Display.get_default(), "pointer")))
            ev.connect("button-press-event", lambda w, e, target=ws: subprocess.Popen(["hyprctl", "dispatch", f"hl.dsp.focus({{ workspace = {target} }})"]) and True)
            if is_act:
                badge = Gtk.Box()
                badge.get_style_context().add_class("ws-active")
                if is_occ:
                    img = Gtk.Image.new_from_pixbuf(resolve_icon(first_window[ws][1]))
                    badge.pack_start(img, True, True, 0)
                else:
                    core = Gtk.Box()
                    core.get_style_context().add_class("ws-active-core")
                    core.set_halign(Gtk.Align.CENTER)
                    core.set_valign(Gtk.Align.CENTER)
                    badge.pack_start(core, True, True, 0)
                ev.add(badge)
            elif is_occ:
                badge = Gtk.Box()
                ctx = badge.get_style_context()
                ctx.add_class("ws-occ")
                if prev_occ and next_occ:
                    ctx.add_class("ws-occ-mid")
                elif next_occ:
                    ctx.add_class("ws-occ-start")
                elif prev_occ:
                    ctx.add_class("ws-occ-end")
                img = Gtk.Image.new_from_pixbuf(resolve_icon(first_window[ws][1]))
                badge.pack_start(img, True, True, 0)
                ev.add(badge)
            else:
                slot = Gtk.Box()
                slot.set_size_request(30, 26)
                dot = Gtk.Box()
                dot.get_style_context().add_class("ws-dot")
                dot.set_halign(Gtk.Align.CENTER)
                dot.set_valign(Gtk.Align.CENTER)
                slot.pack_start(dot, True, False, 0)
                ev.add(slot)
            self.pill.pack_start(ev, False, False, 0)
        self.pill.show_all()
        return False

def listen_ipc(win):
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
                    GLib.idle_add(win.refresh)

win = WorkspaceOverlay()
threading.Thread(target=listen_ipc, args=(win,), daemon=True).start()
Gtk.main()
