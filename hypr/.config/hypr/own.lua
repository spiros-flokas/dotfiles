-- Personal settings, loaded last so they win over DMS
hl.config({
    input = {
        kb_layout     = "us,gr",
        kb_options    = "grp:alt_shift_toggle",
        accel_profile = "flat",
        follow_mouse  = 1,
    },
    dwindle = {
        smart_split        = false,
        precise_mouse_move = false,
    },
})

-- Super+P opens the launcher, Super+E the file manager
hl.unbind("SUPER + P")
hl.bind("SUPER + P", hl.dsp.exec_cmd("dms ipc call spotlight toggle"))
hl.bind("SUPER + E", hl.dsp.exec_cmd("luciole"))

-- Named scratchpads, the app starts on first use
local scratch = {
    ["special:music"] = "spotify-launcher",
    ["special:calc"]  = "kitty --class calc qalc",
}
hl.on("workspace.created", function(ws)
    local cmd = scratch[ws.addressable_name]
    if cmd and ws.is_empty then hl.exec_cmd(cmd) end
end)
hl.window_rule({
    name  = "spotify-scratch",
    match = { class = "^[Ss]potify$" },
    workspace = "special:music silent",
    float = true, center = true, size = "1300 860",
})
hl.window_rule({
    name  = "calc-float",
    match = { class = "^calc$" },
    workspace = "special:calc silent",
    float = true, center = true, size = "640 420",
})
hl.window_rule({
    name  = "luciole-picker",
    match = { class = "^dev[.]noctalia[.]luciole-chooser$" },
    float = true, center = true, size = "1100 700",
})
hl.bind("XF86Tools",      hl.dsp.workspace.toggle_special("music"))
hl.bind("XF86Calculator", hl.dsp.workspace.toggle_special("calc"))
hl.bind("XF86Explorer",   hl.dsp.exec_cmd("luciole"))
hl.bind("XF86HomePage",   hl.dsp.exec_cmd("brave-origin"))
hl.bind("XF86Mail",       hl.dsp.exec_cmd("brave-origin --new-window https://proton.me"))

hl.on("hyprland.start", function()
    hl.exec_cmd("$HOME/.local/bin/dms-random-wall")
end)

-- Only the matching app may live in a named scratchpad, anything else goes to the normal workspace
local allowed = {
    ["special:music"] = { spotify = true },
    ["special:calc"]  = { calc = true },
}
hl.on("window.open", function(w)
    local ws = w.workspace
    local ok = ws and allowed[ws.addressable_name]
    local class = (w.class or ""):lower()
    if not ok or class == "" or ok[class] then return end

    local mon = w.monitor
    if not mon or not mon.active_workspace then return end
    hl.dispatch(hl.dsp.window.move({
        window    = "address:" .. w.address,
        workspace = mon.active_workspace.addressable_name,
        follow    = false,
    }))
    -- Close the scratchpad so the new window is visible
    if mon.active_special_workspace then
        hl.dispatch(hl.dsp.workspace.toggle_special((ws.addressable_name:gsub("^special:", ""))))
    end
    hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
end)

-- Changing workspace also hides an open scratchpad
hl.config({ binds = { hide_special_on_workspace_change = true } })

-- A left click outside the scratchpad window hides it, the click still reaches what is below
hl.bind("mouse:272", function()
    local ws = hl.get_active_special_workspace()
    if not ws then return end
    local pos = hl.get_cursor_pos()
    for _, w in ipairs(hl.get_workspace_windows(ws)) do
        if pos.x >= w.at.x and pos.x <= w.at.x + w.size.x
            and pos.y >= w.at.y and pos.y <= w.at.y + w.size.y then
            return
        end
    end
    hl.dispatch(hl.dsp.workspace.toggle_special((ws.addressable_name:gsub("^special:", ""))))
end, { non_consuming = true })
