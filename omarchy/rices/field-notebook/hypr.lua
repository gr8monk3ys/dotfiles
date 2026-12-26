-- Field Notebook rice (lscaturchio.xyz at night).
--
-- Loaded from ~/.config/hypr/looknfeel.lua by a require() line that
-- omarchy/setup.sh appends once; this file is a symlink into the dotfiles.
-- Border colours come from the active Omarchy theme (field-notebook: the
-- pale green pen), so they are not set here.

-- ── Look ──
-- Quiet and unhurried, like the site: generous gutters, hairline borders,
-- soft shadow, and the site's own easing curve, cubic-bezier(0.22, 1, 0.36, 1).
hl.config({
  general = {
    gaps_in = 10,
    gaps_out = { top = 24, right = 28, bottom = 28, left = 24 },
    border_size = 2,
    resize_on_border = true,
  },
  decoration = {
    rounding = 14,
    shadow = { enabled = true, range = 30, render_power = 3, color = "rgba(080b0acc)" },
  },
})
-- Omarchy's own frosted glass. Its Glassy bar and dock toggles load after this
-- file and set the same blur, so the look is the same with them on or off.
require("default.hypr.glass")()
hl.curve("notebook", { type = "bezier", points = { {0.22, 1.0}, {0.36, 1.0} } })
hl.animation({ leaf = "windows",    enabled = true, speed = 4, bezier = "notebook", style = "popin 96%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "notebook", style = "popin 96%" })
hl.animation({ leaf = "border",     enabled = true, speed = 6, bezier = "notebook" })
hl.animation({ leaf = "fade",       enabled = true, speed = 4, bezier = "notebook" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "notebook", style = "slidefade 12%" })

-- ── Glass for every app, not just terminals ──
-- Everything gets the frosted look (opacity over the blur above), except
-- things where see-through would get in the way: games and game streaming,
-- video/image viewers, creative tools where colour accuracy matters, and
-- call/screen-share windows. Terminals draw their own see-through background
-- (.config/ghostty/glass.conf), so their text stays at full strength.
local no_glass = table.concat({
  -- games, launchers' game windows, emulators, streaming
  "steam_app_.*", "steam_proton", "gamescope", ".*\\.exe", "Minecraft.*", "org\\.vinegarhq\\.Sober",
  "[Rr]etro[Aa]rch", "com\\.libretro\\.RetroArch", "com\\.moonlight_stream\\.Moonlight", "[Gg]odot.*",
  -- video and images
  "mpv", "vlc", "io\\.github\\.celluloid_player\\.Celluloid", "org\\.gnome\\.Totem", "imv", "feh",
  "org\\.gnome\\.Loupe", ".*youtube\\.com.*",
  -- creative tools
  "[Gg]imp.*", "org\\.inkscape\\.Inkscape", "krita", "[Bb]lender", ".*[Rr]esolve.*",
  "com\\.obsproject\\.Studio", "org\\.kde\\.kdenlive", "darktable",
  -- calls and screen sharing
  "zoom", ".*zoom\\.us.*", "xdg-desktop-portal.*", "org\\.omarchy\\.screensaver",
  -- Field Notebook ghostty windows: ghostty already draws them see-through
  "org\\.fieldnotebook\\..*",
}, "|")
-- Browsers stay a touch more solid so pages stay readable.
o.window({ class = "negative:(" .. no_glass .. "|.*[Ff]irefox.*|zen|librewolf|.*[Cc]hrom(e|ium).*|[Bb]rave.*)", tag = "negative:terminal" },
  { opacity = "0.70 0.66", tag = "+transparent-window" })
o.window({ class = "(.*[Ff]irefox.*|zen|librewolf|.*[Cc]hrom(e|ium).*|[Bb]rave.*)" },
  { opacity = "0.97 0.93", tag = "+transparent-window" })
-- Anything fullscreen (a video, a game, a presentation) is fully solid.
o.window({ fullscreen = true }, { opacity = "1.0 override 1.0 override" })
-- Picture-in-picture players stay solid too.
o.window({ title = "Picture[- ]in[- ][Pp]icture" }, { opacity = "1.0 override 1.0 override" })

-- ── Login session ──
-- Workspace 1 uses the master layout so fn-session's panes land the same way
-- every login: Claude Desktop as the big left pane, then the dashboard, Spotify
-- and cava stacked on the right, top to bottom.
hl.workspace_rule({ workspace = "1", layout = "master" })
hl.config({ master = { mfact = 0.56, new_status = "slave", new_on_top = false } })

o.transparent_window({ tag = "terminal" }, "1.0 1.0")
o.transparent_window("^org\\.fieldnotebook\\..*", "1.0 1.0")

-- ── Gallery ──
-- Workspace 9: small floating plates with the painting around them.
-- Super+Ctrl+G opens it (fn-session --gallery).
local function gallery(name, x, y, w, h)
  o.window("^org\\.fieldnotebook\\.gallery\\." .. name .. "$",
    { workspace = "9 silent", float = true, size = { w, h }, move = { x, y } })
end
gallery("dash", 150, 130, 900, 620)
gallery("music", 1470, 800, 940, 510)
gallery("shell", 1080, 250, 760, 420)
-- Plates stay bare: Omarchy gives floating windows a titlebar when its plugin is loaded.
if hl.plugin.hyprbars then
  hl.window_rule({ match = { class = "^org\\.fieldnotebook\\.gallery\\..*" }, ["hyprbars:no_bar"] = true })
end
o.bind("SUPER + CTRL + G", "Gallery", os.getenv("HOME") .. "/.local/bin/fn-session --gallery")

-- Vesktop opens a splash, then its real window as a second one; a rule places
-- both on workspace 3, where fn-session's move would only catch the splash.
o.window("^vesktop$", { workspace = "3 silent" })

-- Give the shell and audio a moment, then open the panes. Re-run any time
-- with `fn-session`; it only opens what is missing.
o.exec_on_start("sleep 3 && " .. os.getenv("HOME") .. "/.local/bin/fn-session")

-- Night light: warm ink-on-paper evenings (schedule in hypr/hyprsunset.conf,
-- also linked from the dotfiles).
o.launch_on_start("hyprsunset")
