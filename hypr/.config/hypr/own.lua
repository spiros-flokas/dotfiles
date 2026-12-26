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
