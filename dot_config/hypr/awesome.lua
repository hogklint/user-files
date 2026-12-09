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
})

-- [noctalia] look (stock: gaps_out 20, rounding 10, blur passes 1 / no xray)
hl.config({
    general    = { gaps_in = 5, gaps_out = 10 },
    decoration = { rounding = 20, blur = { xray = true, passes = 2 } },
})

------------------------------------------------------------
-- [awesome] per-screen workspaces. Screens are ordered left to right by position (then top to bottom),
-- so rank 0 owns workspaces 1..9, rank 1 owns 11..19, and so on. Whatever tool places the monitors
-- (hyprmoncfg) decides the order; nothing here names a monitor.
------------------------------------------------------------
local function sortedMonitors()
    local t = {}
    for _, m in ipairs(hl.get_monitors()) do t[#t + 1] = m end
    table.sort(t, function(a, b) if a.x ~= b.x then return a.x < b.x end return a.y < b.y end)
    return t
end

local function rankOf(mon)
    for i, m in ipairs(sortedMonitors()) do
        if m.name == mon.name then return i - 1 end
    end
    return 0
end

local function ws(n) return rankOf(hl.get_active_monitor()) * 10 + n end

local function relMonitor(d)
    local t = sortedMonitors()
    return t[(rankOf(hl.get_active_monitor()) + d) % #t + 1].name
end

-- pcall: a failure here must not stop the keybinds below from loading
local function workspaceRules()
    local ok, err = pcall(function()
        for i, m in ipairs(sortedMonitors()) do
            for n = 1, 9 do
                hl.workspace_rule({ workspace = tostring((i - 1) * 10 + n), monitor = m.name, persistent = true })
            end
        end
    end)
    if not ok then print("awesome.lua: workspace rules skipped: " .. tostring(err)) end
end
workspaceRules()
for _, ev in ipairs({ "monitor.added", "monitor.removed", "monitor.layout_changed" }) do hl.on(ev, workspaceRules) end

------------------------------------------------------------
-- [awesome] keybindings.
-- bind() drops any stock bind on the same key, then binds. The dispatcher argument is built
-- before the unbind runs, so an error there leaves the stock bind in place.
------------------------------------------------------------
local function bind(key, action, opts)
    hl.unbind(key)
    hl.bind(key, action, opts)
end

bind(mod .. " + Return",         hl.dsp.exec_cmd("kitty"))
bind(mod .. " + SHIFT + C",      hl.dsp.window.close())
bind(mod .. " + SHIFT + Q",      hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
bind(mod .. " + CTRL + R",       hl.dsp.exec_cmd("hyprctl reload"))

-- focus / swap / master
bind(mod .. " + J",              hl.dsp.layout("cyclenext"))
bind(mod .. " + K",              hl.dsp.layout("cycleprev"))
bind(mod .. " + SHIFT + J",      hl.dsp.layout("swapnext"))
bind(mod .. " + SHIFT + K",      hl.dsp.layout("swapprev"))
bind(mod .. " + CTRL + Return",  hl.dsp.layout("swapwithmaster"))
bind(mod .. " + L",              hl.dsp.layout("mfact +0.05"))
bind(mod .. " + H",              hl.dsp.layout("mfact -0.05"))
bind(mod .. " + SHIFT + H",      hl.dsp.layout("addmaster"))
bind(mod .. " + SHIFT + L",      hl.dsp.layout("removemaster"))
bind(mod .. " + U",              hl.dsp.focus({ urgent_or_last = true }))
bind(mod .. " + Tab",            hl.dsp.focus({ last = true }))

-- screens
local function nextScreen() hl.dispatch(hl.dsp.focus({ monitor = relMonitor(1) })) end
local function prevScreen() hl.dispatch(hl.dsp.focus({ monitor = relMonitor(-1) })) end
bind(mod .. " + CTRL + J", nextScreen)
bind(mod .. " + CTRL + K", prevScreen)
bind("ALT + Tab",          nextScreen)
bind(mod .. " + O",        function() hl.dispatch(hl.dsp.window.move({ monitor = relMonitor(1) })) end)

-- workspaces ("tags")
bind(mod .. " + Escape", hl.dsp.focus({ workspace = "previous" }))
local function stepWs(d)
    local n = hl.get_active_workspace().id % 10
    hl.dispatch(hl.dsp.focus({ workspace = ws((n - 1 + d) % 9 + 1) }))
end
bind(mod .. " + left",  function() stepWs(-1) end)
bind(mod .. " + right", function() stepWs(1) end)
hl.unbind(mod .. " + SHIFT + S") -- stock scratchpad move; Mod+S itself is rebound below
-- keycodes 10..18 = keys 1..9, so this works on any layout like Awesome's "#"
for i = 1, 9 do
    hl.unbind(mod .. " + " .. i)
    hl.unbind(mod .. " + SHIFT + " .. i)
    bind(mod .. " + code:" .. (i + 9),            function() hl.dispatch(hl.dsp.focus({ workspace = ws(i) })) end)
    bind(mod .. " + SHIFT + code:" .. (i + 9),    function() hl.dispatch(hl.dsp.window.move({ workspace = ws(i) })) end)
end

-- window state
bind(mod .. " + F",          hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
bind(mod .. " + M",          hl.dsp.window.fullscreen({ mode = "maximized",  action = "toggle" }))
bind(mod .. " + CTRL + space", hl.dsp.window.float({ action = "toggle" }))

-- minimize = park on a hidden special workspace; restore pulls the most recent one back
bind(mod .. " + N", hl.dsp.window.move({ workspace = "special:minimized", follow = false }))
bind(mod .. " + CTRL + N", function()
    local w = hl.get_workspace_windows("special:minimized")
    if #w > 0 then
        hl.dispatch(hl.dsp.window.move({ window = w[#w], workspace = hl.get_active_workspace().id }))
    end
end)

-- launcher / lock / menus
bind(mod .. " + space", hl.dsp.exec_cmd(ipc .. "session lock"))
bind(mod .. " + R",     hl.dsp.exec_cmd(ipc .. "panel-toggle launcher"))
bind(mod .. " + P",     hl.dsp.exec_cmd(ipc .. "panel-toggle launcher"))
bind(mod .. " + W",     hl.dsp.exec_cmd(ipc .. "panel-toggle session"))

-- media
bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"), { locked = true })

------------------------------------------------------------
-- [noctalia] binds (stock: wpctl/brightnessctl keys, Mod+S scratchpad)
------------------------------------------------------------
bind(mod .. " + S",     hl.dsp.exec_cmd(ipc .. "panel-toggle control-center"))
bind(mod .. " + comma", hl.dsp.exec_cmd(ipc .. "settings-toggle"))

local keys = {
    XF86AudioRaiseVolume  = "volume-up",
    XF86AudioLowerVolume  = "volume-down",
    XF86AudioMute         = "volume-mute",
    XF86MonBrightnessUp   = "brightness-up",
    XF86MonBrightnessDown = "brightness-down",
}
for key, cmd in pairs(keys) do
    bind(key, hl.dsp.exec_cmd(ipc .. cmd), { locked = true, repeating = true })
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

------------------------------------------------------------
-- [awesome] autostart (nm-applet dropped: Noctalia has network controls)
------------------------------------------------------------
hl.on("hyprland.start", function()
    local second = #hl.get_monitors() > 1
    hl.exec_cmd("noctalia")
    hl.exec_cmd("pkill -x hyprmoncfgd; exec hyprmoncfgd") -- [hyprmoncfg] applies saved monitor profiles on hotplug
    hl.exec_cmd("firefox",               { workspace = second and "12" or "2" })
    hl.exec_cmd("kitty tmuxp load -y 1", { workspace = "1",  maximize = true })
    hl.exec_cmd("kitty tmuxp load -y 0", { workspace = second and "11" or "1", maximize = true })
end)
