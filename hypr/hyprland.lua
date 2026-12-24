-- Lemur Pro 12 - Minimal Hyprland Config
-- Function over form
-- Lua port of hyprland.conf (Hyprland 0.57+ only reads Lua configs)

local terminal = "alacritty"
-- Caelestia launcher when that shell is running, otherwise wofi
local menu     = "qs -c caelestia ipc call drawers toggle launcher || wofi --show drun"
local mainMod  = "SUPER"

---- MONITOR ----
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

---- AUTOSTART ----
hl.on("hyprland.start", function()
    -- Bar, wallpaper, notifications and launcher. Falls back to waybar if it fails.
    hl.exec_cmd("~/.scripts/desktop-shell.sh caelestia")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-gammarelay-rs run")
    hl.exec_cmd("~/.scripts/fullscreen-idle-inhibit.sh")
    -- Clipboard history: record everything that gets copied
    hl.exec_cmd("wl-paste --watch cliphist store")
end)

---- ENVIRONMENT ----
hl.env("XCURSOR_SIZE", "16")
hl.env("XCURSOR_THEME", "catppuccin-mocha-mauve-cursors")
hl.env("HYPRCURSOR_SIZE", "16")
hl.env("HYPRCURSOR_THEME", "catppuccin-mocha-mauve-cursors")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("GTK_THEME", "Colloid-Purple-Dark-Catppuccin")
hl.env("STEAM_FORCE_DESKTOPUI_SCALING", "1.5")

---- LOOK AND FEEL / INPUT ----
hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 10,
        border_size = 2,
        -- Catppuccin Mocha: mauve active, surface2 inactive
        col = {
            active_border   = "rgba(cba6f7ee)",
            inactive_border = "rgba(585b70aa)",
        },
        resize_on_border = false,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = 5,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        shadow = { enabled = true, range = 4, render_power = 3, color = "rgba(1a1a1aee)" },
        blur = { enabled = true, size = 3, passes = 1, vibrancy = 0.1696 },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    master = { new_status = "master" },
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true },
    input = {
        kb_layout = "us",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = { natural_scroll = false, tap_to_click = true },
    },
    xwayland = { force_zero_scaling = true },
})

hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("linear",       { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })

hl.animation({ leaf = "global",     enabled = true, speed = 5, bezier = "easeOutQuint" })
hl.animation({ leaf = "border",     enabled = true, speed = 5, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",    enabled = true, speed = 5, bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeIn",     enabled = true, speed = 3, bezier = "linear" })
hl.animation({ leaf = "fadeOut",    enabled = true, speed = 3, bezier = "linear" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "linear", style = "fade" })

---- KEYBINDS ----
local function exec(keys, cmd, opts)
    hl.bind(keys, hl.dsp.exec_cmd(cmd), opts)
end

-- Terminal, menu
exec(mainMod .. " + Return", terminal)
exec(mainMod .. " + space", menu)
exec(mainMod .. " + Q", terminal)
hl.bind(mainMod .. " + C", hl.dsp.window.close())
exec(mainMod .. " + M", "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'")
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))

-- Lock screen
exec(mainMod .. " + SHIFT + L", "hyprlock")
exec(mainMod .. " + escape", "hyprlock")

-- Move focus
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mainMod .. " + " .. dir, hl.dsp.focus({ direction = dir }))
end

-- Workspaces: SUPER+N to switch, SUPER+SHIFT+N to move window (0 = 10)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Workspace scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Window drag/resize
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Screenshots go to the clipboard (and so into cliphist)
-- SUPER+Print: region. Print: full screen, also saved to /tmp/screenshot.png
exec(mainMod .. " + PRINT", [[region=$(slurp) && grim -g "$region" - | wl-copy --type image/png]])
exec("PRINT", "grim /tmp/screenshot.png && wl-copy --type image/png < /tmp/screenshot.png")

-- Volume, brightness (adaptive step size, see scripts/brightness-step.sh)
local held = { locked = true, repeating = true }
exec("XF86AudioRaiseVolume",  "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", held)
exec("XF86AudioLowerVolume",  "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", held)
exec("XF86AudioMute",         "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", held)
exec("XF86AudioMicMute",      "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", held)
exec("XF86MonBrightnessUp",   "/home/alex/.scripts/brightness-step.sh up", held)
exec("XF86MonBrightnessDown", "/home/alex/.scripts/brightness-step.sh down", held)

-- Media controls
exec("XF86AudioNext",  "playerctl next", { locked = true })
exec("XF86AudioPause", "playerctl play-pause", { locked = true })
exec("XF86AudioPlay",  "playerctl play-pause", { locked = true })
exec("XF86AudioPrev",  "playerctl previous", { locked = true })

-- Clipboard history picker (cancelling leaves the clipboard alone)
exec(mainMod .. " + SHIFT + V", [[item=$(cliphist list | wofi --dmenu) && [ -n "$item" ] && printf '%s' "$item" | cliphist decode | wl-copy]])

-- Notification daemon toggle
exec(mainMod .. " + A", "swaync-client -t -sw")

---- WINDOW RULES ----
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})
hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})
hl.window_rule({
    name = "float-dialogs",
    match = { title = ".*((Dialog|Message|Confirmation|File chooser).*)" },
    float = true,
})
hl.window_rule({
    name = "float-polkit",
    match = { class = "(.*polkit.*)" },
    float = true,
})
hl.window_rule({
    name = "terminal-workspace-1",
    match = { class = "Alacritty" },
    workspace = "1",
})
