-- Your own changes. Loaded after the defaults in hyprland/rules.lua; never overwritten.

-- Scratchpad terminal (SUPER+F1)
hl.window_rule({ match = { class = "^(kitty-scratch)$" }, float = true })
hl.window_rule({ match = { class = "^(kitty-scratch)$" }, size = { "(monitor_w*0.75)", "(monitor_h*0.70)" } })
hl.window_rule({ match = { class = "^(kitty-scratch)$" }, center = true })
hl.window_rule({ match = { class = "^(kitty-scratch)$" }, workspace = "special:foot_space silent" })

-- --- Scratchpad: Spotify (SUPER+F3) ---
hl.window_rule({ match = { class = "^([Ss]potify)$" }, float = true })
hl.window_rule({ match = { class = "^([Ss]potify)$" }, size = { "(monitor_w*0.75)", "(monitor_h*0.80)" } })
hl.window_rule({ match = { class = "^([Ss]potify)$" }, center = true })
hl.window_rule({ match = { class = "^([Ss]potify)$" }, workspace = "special:spotify_space silent" })
-- Opening the scratchpad while it is empty starts Spotify
hl.workspace_rule({ workspace = "special:spotify_space", on_created_empty = "command -v spotify >/dev/null && exec spotify || exec spotify-launcher" })
