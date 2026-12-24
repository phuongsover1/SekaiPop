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

-- --- Blueman: float ở giữa màn hình ---
hl.window_rule({ match = { class = "^(\\.?blueman-manager(-wrapped)?)$" }, float = true })
hl.window_rule({ match = { class = "^(\\.?blueman-manager(-wrapped)?)$" }, size = { "(monitor_w*0.45)", "(monitor_h*0.55)" } })
hl.window_rule({ match = { class = "^(\\.?blueman-manager(-wrapped)?)$" }, center = true })

-- --- Công cụ cài đặt: float ở giữa màn hình ---
local settings_apps = "^(nvidia-settings|system-config-printer|qt5ct|qt6ct|org\\.fcitx\\.fcitx5-config-qt)$"
hl.window_rule({ match = { class = settings_apps }, float = true })
hl.window_rule({ match = { class = settings_apps }, size = { "(monitor_w*0.45)", "(monitor_h*0.55)" } })
hl.window_rule({ match = { class = settings_apps }, center = true })

-- Cửa sổ nhỏ: giữ kích thước riêng của app
hl.window_rule({ match = { class = "^(galculator|blueman-adapters)$" }, float = true })
hl.window_rule({ match = { class = "^(galculator|blueman-adapters)$" }, center = true })

-- --- Thunar & mpv: float ở giữa màn hình ---
local thunar = "^([Tt]hunar)$"
hl.window_rule({ match = { class = thunar }, float = true })
hl.window_rule({ match = { class = thunar }, size = { "(monitor_w*0.55)", "(monitor_h*0.65)" } })
hl.window_rule({ match = { class = thunar }, center = true })
-- Hộp thoại phụ của Thunar (Preferences, Properties, đổi tên...) nhỏ hơn
hl.window_rule({ match = { class = thunar, title = "^(Thunar Preferences)$" }, size = { "(monitor_w*0.35)", "(monitor_h*0.55)" } })

local mpv = "^(mpv)$"
hl.window_rule({ match = { class = mpv }, float = true })
hl.window_rule({ match = { class = mpv }, size = { "(monitor_w*0.60)", "(monitor_h*0.65)" } })
hl.window_rule({ match = { class = mpv }, center = true })

-- --- Cài gói: float to hơn để xem danh sách ---
local package_apps = "^(cachyos-pi|com\\.shellyorg\\.shelly)$"
hl.window_rule({ match = { class = package_apps }, float = true })
hl.window_rule({ match = { class = package_apps }, size = { "(monitor_w*0.65)", "(monitor_h*0.70)" } })
hl.window_rule({ match = { class = package_apps }, center = true })

-- Cachy-Update chạy trong kitty với class riêng (~/.local/share/applications/arch-update.desktop)
hl.window_rule({ match = { class = "^(cachy-update)$" }, float = true })
hl.window_rule({ match = { class = "^(cachy-update)$" }, size = { "(monitor_w*0.55)", "(monitor_h*0.65)" } })
hl.window_rule({ match = { class = "^(cachy-update)$" }, center = true })

-- --- Scratchpad: Anki (SUPER+F2) ---
hl.window_rule({ match = { class = "^([Aa]nki)$" }, float = true })
hl.window_rule({ match = { class = "^([Aa]nki)$" }, size = { "(monitor_w*0.75)", "(monitor_h*0.80)" } })
hl.window_rule({ match = { class = "^([Aa]nki)$" }, center = true })
hl.window_rule({ match = { class = "^([Aa]nki)$" }, workspace = "special:anki_space silent" })
-- Opening the scratchpad while it is empty starts Anki.
-- QT_QPA_PLATFORMTHEME: not "kde", so SekaiPop colour changes do not repaint Anki
-- QT_IM_MODULES=fcitx: the DBus plugin reconnects when fcitx5 restarts (the "wayland" one doesn't)
hl.workspace_rule({ workspace = "special:anki_space", on_created_empty = "exec env QT_QPA_PLATFORMTHEME=xdgdesktopportal QT_IM_MODULES=fcitx QT_IM_MODULE=fcitx anki" })

-- --- XDM: mọi cửa sổ float ở giữa, riêng cửa sổ chính có kích thước cố định ---
local xdm = "^(xdm-app(-AppMain)?)$"
hl.window_rule({ match = { class = xdm }, float = true })
hl.window_rule({ match = { class = xdm }, center = true })
hl.window_rule({ match = { class = xdm, title = "^(Xtreme Download Manager)$" }, size = { "(monitor_w*0.55)", "(monitor_h*0.65)" } })

-- Skwd-wall video wallpaper always below SekaiPop's desktop widgets (same Background layer)
hl.layer_rule({ name = "skwd-wall-below-widgets", match = { namespace = "^skwd-(wall-vk|paper)$" }, order = 10 })
