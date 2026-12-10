hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Shell (more): Edit user keybinds"} )

hl.bind("SUPER + F1", hl.dsp.workspace.toggle_special("foot_space"), { description = "Scratchpad: Toggle Terminal" })
hl.bind("SUPER + SHIFT + F1", hl.dsp.exec_cmd("kitty --class kitty-scratch"), { description = "Scratchpad: Launch Kitty" })
