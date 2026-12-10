-- Your own changes. Loaded after the defaults in hyprland/rules.lua; never overwritten.

-- Scratchpad terminal (SUPER+F1)
hl.window_rule({ match = { class = "^(kitty-scratch)$" }, float = true })
hl.window_rule({ match = { class = "^(kitty-scratch)$" }, size = { "(monitor_w*0.75)", "(monitor_h*0.70)" } })
hl.window_rule({ match = { class = "^(kitty-scratch)$" }, center = true })
hl.window_rule({ match = { class = "^(kitty-scratch)$" }, workspace = "special:foot_space silent" })
