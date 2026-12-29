-- AwesomeWM-style overrides, loaded last by hyprland.lua (remove its require("awesome") line to go back to stock).
-- [awesome] = mirrors rc.lua, [noctalia] = from Noctalia's Hyprland guide. Stock values are kept, marked, in hyprland.lua.

local mod = "SUPER"
local ipc = "noctalia msg "

------------------------------------------------------------
-- [awesome] settings (stock: layout dwindle, kb_layout us)
------------------------------------------------------------
hl.config({
    general = { layout = "master" },
    master  = { mfact = 0.5 },
    input   = { kb_layout = "se" },
    misc    = { allow_session_lock_restore = true }, -- lets a TTY restart a dead lock screen instead of rebooting
})

-- [noctalia] look (stock: gaps_out 20, rounding 10, blur passes 1 / no xray)
hl.config({
    general    = { gaps_in = 5, gaps_out = 10 },
    decoration = { rounding = 20, blur = { xray = true, passes = 2 } },
})

------------------------------------------------------------
-- [awesome] "tag N on this screen": workspace N inside the current screen's block of ten.
-- hyprmoncfg's workspace planner is Off; the rules below do the assignment.
------------------------------------------------------------
-- screens ordered left to right (then top to bottom): rank 0 owns workspaces 1-9, rank 1 owns 11-19, ...
local function sortedMonitors()
    local t = {}
    for _, m in ipairs(hl.get_monitors()) do t[#t + 1] = m end
    table.sort(t, function(a, b) if a.x ~= b.x then return a.x < b.x end return a.y < b.y end)
    return t
end

-- block of the focused screen, from the screen itself (not the workspace number, which can be a stray like 10)
local function base()
    local cur = hl.get_active_monitor().name
    for r, m in ipairs(sortedMonitors()) do
        if m.name == cur then return (r - 1) * 10 end
    end
    return 0
end
local function ws(n) return base() + n end

-- Hyprland numbers workspaces globally, so each screen gets its own block of ten and workspaces are
-- named 1-9 so the bar (Noctalia label_source = "name") shows 1-9 on every screen.
-- pcall: a failure here must not stop the keybinds below from loading
local ok, err = pcall(function()
    for r, m in ipairs(sortedMonitors()) do
        -- rotated 90/270 in hyprmoncfg: master on top, windows stacked below (instead of side by side)
        local portrait = m.transform % 2 == 1
        for n = 1, 9 do
            hl.workspace_rule({
                workspace = tostring((r - 1) * 10 + n), monitor = m.name, persistent = true, default = (n == 1), default_name = tostring(n),
                layout_opts = portrait and { orientation = "top" } or nil,
            })
        end
    end
end)
if not ok then print("awesome.lua: workspace rules skipped: " .. tostring(err)) end

-- next/previous screen, wrapping around, like Awesome's focus_relative / move_to_screen
local function screen(d)
    local t = sortedMonitors()
    local cur = hl.get_active_monitor().name
    for i, m in ipairs(t) do
        if m.name == cur then return t[(i - 1 + d) % #t + 1].name end
    end
    return cur
end

------------------------------------------------------------
-- [awesome] keybindings. Descriptions show up in `hyprctl binds` and the Noctalia Keybind Cheatsheet.
-- bind() drops any stock bind on the same key, then binds. The dispatcher argument is built
-- before the unbind runs, so an error there leaves the stock bind in place.
------------------------------------------------------------
local function bind(key, desc, action, opts)
    opts = opts or {}
    opts.description = desc
    hl.unbind(key)
    hl.bind(key, action, opts)
end

bind(mod .. " + Return",         "open a terminal",            hl.dsp.exec_cmd("kitty"))
bind(mod .. " + SHIFT + C",      "close window",               hl.dsp.window.close())
bind(mod .. " + SHIFT + Q",      "quit Hyprland",              hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
bind(mod .. " + CTRL + R",       "reload config",              hl.dsp.exec_cmd("hyprctl reload"))
bind(mod .. " + F1",             "show keybind cheatsheet",    hl.dsp.exec_cmd(ipc .. "panel-toggle kenn/keybind-cheatsheet:cheatsheet"))

-- focus / swap / master
bind(mod .. " + J",              "focus next window",          hl.dsp.layout("cyclenext"))
bind(mod .. " + K",              "focus previous window",      hl.dsp.layout("cycleprev"))
bind(mod .. " + SHIFT + J",      "swap with next window",      hl.dsp.layout("swapnext"))
bind(mod .. " + SHIFT + K",      "swap with previous window",  hl.dsp.layout("swapprev"))
bind(mod .. " + CTRL + Return",  "swap with master window",    hl.dsp.layout("swapwithmaster"))
bind(mod .. " + L",              "increase master width",      hl.dsp.layout("mfact +0.05"))
bind(mod .. " + H",              "decrease master width",      hl.dsp.layout("mfact -0.05"))
bind(mod .. " + SHIFT + H",      "more master windows",        hl.dsp.layout("addmaster"))
bind(mod .. " + SHIFT + L",      "fewer master windows",       hl.dsp.layout("removemaster"))
bind(mod .. " + U",              "jump to urgent window",      hl.dsp.focus({ urgent_or_last = true }))
bind(mod .. " + Tab",            "previous window",            hl.dsp.focus({ last = true }))
bind(mod .. " + SHIFT + space",  "toggle side by side / stacked on this workspace", hl.dsp.layout("orientationcycle left top"))

-- screens
local function nextScreen() hl.dispatch(hl.dsp.focus({ monitor = screen(1) })) end
local function prevScreen() hl.dispatch(hl.dsp.focus({ monitor = screen(-1) })) end
bind(mod .. " + CTRL + J", "focus next screen",     nextScreen)
bind(mod .. " + CTRL + K", "focus previous screen", prevScreen)
bind("ALT + Tab",          "focus next screen",     nextScreen)
bind(mod .. " + O",        "move window to next screen", function() hl.dispatch(hl.dsp.window.move({ monitor = screen(1) })) end)

-- workspaces ("tags")
bind(mod .. " + Escape", "previous workspace", hl.dsp.focus({ workspace = "previous" }))
local function stepWs(d)
    local n = hl.get_active_workspace().id - base()
    if n < 1 or n > 9 then n = 1 end
    hl.dispatch(hl.dsp.focus({ workspace = ws((n - 1 + d) % 9 + 1) }))
end
bind(mod .. " + left",  "previous workspace on this screen", function() stepWs(-1) end)
bind(mod .. " + right", "next workspace on this screen",     function() stepWs(1) end)
hl.unbind(mod .. " + SHIFT + S") -- stock scratchpad move; Mod+S itself is rebound below
-- keycodes 10..18 = keys 1..9, so this works on any layout like Awesome's "#"
for i = 1, 9 do
    hl.unbind(mod .. " + " .. i)
    hl.unbind(mod .. " + SHIFT + " .. i)
    bind(mod .. " + code:" .. (i + 9),         "view workspace " .. i .. " on this screen",   function() hl.dispatch(hl.dsp.focus({ workspace = ws(i) })) end)
    bind(mod .. " + SHIFT + code:" .. (i + 9), "move window to workspace " .. i .. " on this screen", function() hl.dispatch(hl.dsp.window.move({ workspace = ws(i) })) end)
end

-- window state
bind(mod .. " + F",            "toggle fullscreen", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
bind(mod .. " + M",            "toggle maximize",   hl.dsp.window.fullscreen({ mode = "maximized",  action = "toggle" }))
bind(mod .. " + CTRL + space", "toggle floating",   hl.dsp.window.float({ action = "toggle" }))

-- launcher / lock / menus
bind(mod .. " + space", "lock screen",  hl.dsp.exec_cmd(ipc .. "session lock"))
bind(mod .. " + R",     "app launcher", hl.dsp.exec_cmd(ipc .. "panel-toggle launcher"))
bind(mod .. " + P",     "app launcher", hl.dsp.exec_cmd(ipc .. "panel-toggle launcher"))
bind(mod .. " + W",     "session menu", hl.dsp.exec_cmd(ipc .. "panel-toggle session"))

-- [noctalia] media keys (stock: playerctl, which isn't installed)
local media = {
    XF86AudioPlay  = "media toggle",
    XF86AudioPause = "media toggle",
    XF86AudioNext  = "media next",
    XF86AudioPrev  = "media previous",
    XF86AudioStop  = "media stop",
}
for key, cmd in pairs(media) do
    bind(key, cmd, hl.dsp.exec_cmd(ipc .. cmd), { locked = true })
end

------------------------------------------------------------
-- [noctalia] binds (stock: wpctl/brightnessctl keys, Mod+S scratchpad)
------------------------------------------------------------
bind(mod .. " + S",     "control center",   hl.dsp.exec_cmd(ipc .. "panel-toggle control-center"))
bind(mod .. " + comma", "Noctalia settings", hl.dsp.exec_cmd(ipc .. "settings-toggle"))

local keys = {
    XF86AudioRaiseVolume  = "volume-up",
    XF86AudioLowerVolume  = "volume-down",
    XF86AudioMute         = "volume-mute",
    XF86MonBrightnessUp   = "brightness-up",
    XF86MonBrightnessDown = "brightness-down",
}
for key, cmd in pairs(keys) do
    bind(key, cmd, hl.dsp.exec_cmd(ipc .. cmd), { locked = true, repeating = true })
end

------------------------------------------------------------
-- [noctalia] layer rules and settings window
------------------------------------------------------------
local ns = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"
hl.layer_rule({ name = "noctalia-no-anim", match = { namespace = ns }, no_anim = true })
hl.layer_rule({ name = "noctalia-blur",    match = { namespace = ns }, ignore_alpha = 0.5, blur = true, blur_popups = true })
hl.window_rule({
    name  = "noctalia-settings",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size  = "monitor_w*0.5625 monitor_h*0.85",
})

-- [awesome] square kitty corners so rounding (stock 10, noctalia 20) doesn't clip the text
hl.window_rule({ name = "kitty-square", match = { class = "^kitty$" }, rounding = 0 })

-- [awesome] float zoom's popups (share toolbar, annotate button, float video, menus) but keep the main windows tiled
local zoom = "^([zZ]oom|Zoom Workplace)$"
hl.window_rule({ name = "zoom-float", match = { class = zoom }, float = true })
hl.window_rule({ name = "zoom-tile",  match = { class = zoom, initial_title = "^(Zoom Workplace.*|Zoom Meeting|Meeting)$" }, tile = true })
-- shortcut: Hyprland ignores the share frame's input region, so it swallows clicks; no_focus makes it click-through. Hide it on a special workspace if that fails.
hl.window_rule({ name = "zoom-share-frame", match = { initial_title = "^cpt_frame_xcb_window$" }, float = true, no_focus = true })

------------------------------------------------------------
-- [awesome] autostart (nm-applet dropped: Noctalia has network controls)
------------------------------------------------------------
hl.on("hyprland.start", function()
    local second = #hl.get_monitors() > 1
    hl.exec_cmd("noctalia")
    hl.exec_cmd("pkill -x hyprmoncfgd; exec hyprmoncfgd") -- [hyprmoncfg] applies saved monitor profiles on hotplug
    hl.exec_cmd("udiskie --automount --notify --tray") -- [awesome] automount USB drives, like GNOME did
    hl.exec_cmd("firefox",               { workspace = second and "12" or "2" })
    hl.exec_cmd("kitty tmuxp load -y 1", { workspace = "1",  maximize = true })
    hl.exec_cmd("kitty tmuxp load -y 0", { workspace = second and "11" or "1", maximize = true })
end)
