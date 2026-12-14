-- Your own changes. Loaded after the defaults in hyprland/execs.lua; never overwritten.

-- A terminal waiting in the SUPER+F1 scratchpad (placed by the rules in rules.lua)
hl.on("hyprland.start", function()
    hl.exec_cmd("kitty --class kitty-scratch")
end)

-- Input method (Unikey, Mozc)
hl.on("hyprland.start", function()
    hl.exec_cmd("fcitx5 -d --replace")
end)
