# ~/.config/kitty/tab_bar.py
# One rounded container holding a pill per PANE of the current tab (like the reference
# design: tabs are splits). The focused pane is the highlighted pill.
# Colors come from kitty's own options, which matugen writes to colors.conf.
from kitty.fast_data_types import Screen, get_options
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb, draw_title
from kitty.utils import color_as_int

LEFT_CAP = ""
RIGHT_CAP = ""
DOT = "●"
MAX_PILL = 22          # characters per pane title
CONTAINER = True       # False: no rounded box behind the pills, just the pills
CONTAINER_MIX = 0.35   # how far the box color moves from the background toward outline_variant

_container_drawn = False


def _title(draw_data, screen, tab, index, room):
    try:
        draw_title(draw_data, screen, tab, index, max(1, room))
    except TypeError:  # older kitty: no max length argument
        draw_title(draw_data, screen, tab, index)


def _active_tab(tab):
    """The tab whose panes we list: the focused tab of this window."""
    from kitty.boss import get_boss

    boss = get_boss()
    try:
        t = boss.tab_for_id(tab.tab_id)
        mgr = t.tab_manager_ref()
        found = mgr.active_tab
        if found is not None:
            return found
    except Exception:
        pass
    return boss.active_tab


def _mix(a, b, f):
    """Blend two 0xRRGGBB colors; f=0 gives a, f=1 gives b."""
    out = 0
    for shift in (16, 8, 0):
        ca, cb = (a >> shift) & 255, (b >> shift) & 255
        out |= int(round(ca + (cb - ca) * f)) << shift
    return out


def _clip(text):
    text = (text or "").strip() or "shell"
    return text if len(text) <= MAX_PILL else text[: MAX_PILL - 1] + "…"


def _draw_panes(draw_data, screen, tab, opts):
    active_tab = _active_tab(tab)
    if active_tab is None:
        return False
    windows = list(active_tab.windows)
    if not windows:
        return False
    focused = active_tab.active_window

    default_bg = as_rgb(int(draw_data.default_bg))
    # container: surface_container_low blended toward outline_variant so it shows on the background
    if CONTAINER:
        box_bg = as_rgb(_mix(int(draw_data.inactive_bg), color_as_int(opts.color8), CONTAINER_MIX))
    else:
        box_bg = default_bg
    pill_bg = as_rgb(int(draw_data.active_bg))        # focused pane: primary_container
    active_fg = as_rgb(int(draw_data.active_fg))
    inactive_fg = as_rgb(int(draw_data.inactive_fg))
    accent = as_rgb(color_as_int(opts.color2))        # tertiary in the template

    screen.cursor.bg = default_bg
    if CONTAINER:
        screen.cursor.fg = box_bg
        screen.draw(LEFT_CAP)
        screen.cursor.bg = box_bg
        screen.draw(" ")   # padding so the pill floats inside the box
    screen.cursor.bg = box_bg
    for w in windows:
        title = _clip(getattr(w, "title", ""))
        if w is focused:
            screen.cursor.bg = box_bg
            screen.cursor.fg = pill_bg
            screen.draw(LEFT_CAP)
            screen.cursor.bg = pill_bg
            screen.cursor.fg = active_fg
            screen.draw(" " + title + " ")
            screen.cursor.bg = box_bg
            screen.cursor.fg = pill_bg
            screen.draw(RIGHT_CAP)
        else:
            screen.cursor.bg = box_bg
            screen.cursor.fg = inactive_fg
            screen.draw("  " + title + " ")
            if getattr(w, "has_activity_since_last_focus", False):
                screen.cursor.fg = accent
                screen.draw(DOT + " ")
            else:
                screen.draw(" ")
    if CONTAINER:
        screen.cursor.bg = box_bg
        screen.draw(" ")
        screen.cursor.bg = default_bg
        screen.cursor.fg = box_bg
        screen.draw(RIGHT_CAP)
    screen.cursor.bg = default_bg
    screen.cursor.fg = 0
    screen.draw(" ")
    return True


def _draw_plain(draw_data, screen, tab, index, max_title_length, opts):
    """Fallback: one pill per kitty tab, used if the pane list can't be read."""
    default_bg = as_rgb(int(draw_data.default_bg))
    pill_bg = as_rgb(int(draw_data.active_bg))
    active_fg = as_rgb(int(draw_data.active_fg))
    inactive_fg = as_rgb(int(draw_data.inactive_fg))
    screen.cursor.bg = default_bg
    if tab.is_active:
        screen.cursor.fg = pill_bg
        screen.draw(LEFT_CAP)
        screen.cursor.bg = pill_bg
        screen.cursor.fg = active_fg
    else:
        screen.cursor.fg = inactive_fg
        screen.draw(" ")
    screen.draw(" ")
    _title(draw_data, screen, tab, index, max_title_length - 6)
    screen.draw(" ")
    screen.cursor.bg = default_bg
    if tab.is_active:
        screen.cursor.fg = pill_bg
        screen.draw(RIGHT_CAP)
    else:
        screen.draw(" ")
    screen.cursor.fg = 0
    screen.draw(" ")


def draw_tab(
    draw_data: DrawData,
    screen: Screen,
    tab: TabBarData,
    before: int,
    max_title_length: int,
    index: int,
    is_last: bool,
    extra_data: ExtraData,
) -> int:
    global _container_drawn
    opts = get_options()

    if index == 1:  # first call of a redraw: draw the whole pane container once
        try:
            _container_drawn = _draw_panes(draw_data, screen, tab, opts)
        except Exception:
            _container_drawn = False
            screen.cursor.x = before
        if _container_drawn:
            return screen.cursor.x
    elif _container_drawn:
        return screen.cursor.x  # the other tabs are shown as panes, nothing more to draw

    _draw_plain(draw_data, screen, tab, index, max_title_length, opts)
    return screen.cursor.x
