-- Your own changes. Loaded after the defaults in hyprland/env.lua; never overwritten.

-- fcitx5: XWayland and Qt apps (GTK uses the Wayland protocol, no GTK_IM_MODULE)
hl.env("XMODIFIERS", "@im=fcitx")
hl.env("QT_IM_MODULES", "wayland;fcitx")
