hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Shell (more): Edit user keybinds"} )

hl.bind("SUPER + F1", hl.dsp.workspace.toggle_special("foot_space"), { description = "Scratchpad: Toggle Terminal" })
hl.bind("SUPER + SHIFT + F1", hl.dsp.exec_cmd("kitty --class kitty-scratch"), { description = "Scratchpad: Launch Kitty" })
hl.bind("SUPER + F3", hl.dsp.workspace.toggle_special("spotify_space"), { description = "Scratchpad: Toggle Spotify" })
hl.bind("SUPER + F2", hl.dsp.workspace.toggle_special("anki_space"), { description = "Scratchpad: Toggle Anki" })

-- Skwd-wall (replaces the default SUPER + W browser bind while testing)
pcall(hl.unbind, "SUPER + W")
hl.bind("SUPER + W", hl.dsp.exec_cmd("skwd-wall-v2"), { description = "Apps: Skwd-wall" })

-- PredatorSense key on Acer Predator laptops; only bound when the Predator Linux app is installed
if is_file_exists("/usr/local/bin/predator-linux") then
    hl.bind("XF86Launch1", hl.dsp.exec_cmd("/usr/local/bin/predator-linux"), { description = "Apps: Predator Linux" })
end

-- Timed power-off that also keeps the PC from sleeping first; only bound when fork/tatmay is installed
local tatmay = os.getenv("HOME") .. "/.local/bin/tatmay"
if is_file_exists(tatmay) then
    hl.bind("SUPER + SHIFT + End", hl.dsp.exec_cmd(tatmay .. " phim"), { description = "Session: Power off in 60 min (again to cancel)" })
end
