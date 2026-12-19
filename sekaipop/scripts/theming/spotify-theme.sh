#!/bin/sh

# Helper for SpotifyThemeService.qml: themes the Spotify desktop app through Spicetify,
# with the themes of github.com/spicetify/spicetify-themes (and their preview pictures).
#
#   spotify-theme.sh status           key=value lines: spicetify=yes|no  spotify=<dir>|""
#                                     writable=yes|no  repo=yes|no  theme=<id>  scheme=<name>
#   spotify-theme.sh fetch            clone / update the themes repo into the cache
#   spotify-theme.sh list             one theme per line: id|preview picture|schemes (comma)
#   spotify-theme.sh apply <id> [scheme]   copy the theme in, set it, `spicetify apply`
#   spotify-theme.sh revert           `spicetify restore` (Spotify as it came)
#
# Nothing here needs root, and nothing here asks for it. What Spicetify needs is a Spotify
# folder it may write to; `status` says writable=no when it may not, and the Settings show
# the one command (sudo chmod a+wr -R <dir>) for you to run yourself.
#
# Exit codes: 0 done, 2 bad arguments / no such theme, 3 no spicetify, 4 Spotify folder
# not writable, 5 no network / clone failed, 6 spicetify failed.

cmd="$1"
[ $# -gt 0 ] && shift

cache="${XDG_CACHE_HOME:-$HOME/.cache}/sekaipop/spotify-themes"
repo="${SEKAIPOP_SPICETIFY_THEMES:-$cache/repo}"
url="https://github.com/spicetify/spicetify-themes.git"

have_spicetify() { command -v spicetify >/dev/null 2>&1; }

# The Spotify install: what Spicetify itself is set to, else the usual places.
spotify_dir() {
    d=""
    if have_spicetify; then
        p="$(spicetify -c 2>/dev/null)"
        [ -f "$p" ] && d="$(sed -n 's/^spotify_path *= *//p' "$p" | head -n 1)"
    fi
    if [ -z "$d" ] || [ ! -d "$d" ]; then
        d=""
        for c in /opt/spotify /usr/share/spotify /usr/lib/spotify "$HOME/.local/share/spotify-launcher/install/usr/share/spotify" \
                 "$HOME/.var/app/com.spotify.Client/config/spotify"; do
            [ -d "$c" ] && { d="$c"; break; }
        done
    fi
    printf '%s' "$d"
}

cfg_get() {
    have_spicetify || return 0
    spicetify config "$1" 2>/dev/null | head -n 1
}

themes_dir() {
    have_spicetify || return 1
    cfgpath="$(spicetify -c 2>/dev/null)"
    printf '%s/Themes' "$(dirname "$cfgpath")"
}

case "$cmd" in
status)
    sp="$(spotify_dir)"
    w=no
    # Spicetify patches Apps/ and the prefs; a folder it can't write to is the usual failure.
    [ -n "$sp" ] && [ -w "$sp" ] && [ -w "$sp/Apps" ] && w=yes
    if have_spicetify; then s=yes; else s=no; fi
    r=no; [ -f "$repo/manifest.json" ] && r=yes
    printf 'spicetify=%s\nspotify=%s\nwritable=%s\nrepo=%s\ntheme=%s\nscheme=%s\n' \
        "$s" "$sp" "$w" "$r" "$(cfg_get current_theme)" "$(cfg_get color_scheme)"
    ;;

fetch)
    command -v git >/dev/null 2>&1 || exit 5
    mkdir -p "$cache" || exit 5
    if [ -d "$repo/.git" ]; then
        git -C "$repo" pull --ff-only --quiet || exit 5
    else
        rm -rf "$repo"
        git clone --depth 1 --quiet "$url" "$repo" || exit 5
    fi
    ;;

list)
    [ -f "$repo/manifest.json" ] || exit 5
    # Themes marked "outdated" are skipped; so is the one with no user.css.
    jq -r '.[] | select((.tags // []) | index("outdated") | not)
           | [.name, (.preview // ""), (.schemes // "")] | @tsv' "$repo/manifest.json" 2>/dev/null |
    while IFS="$(printf '\t')" read -r name prev schemes; do
        [ -f "$repo/$name/user.css" ] || continue
        pic=""
        [ -n "$prev" ] && [ -f "$repo/$prev" ] && pic="$repo/$prev"
        sch=""
        if [ -n "$schemes" ] && [ -f "$repo/$schemes" ]; then
            sch="$(sed -n 's/^\[\(.*\)\]$/\1/p' "$repo/$schemes" | tr -d '\r' | paste -sd, -)"
        fi
        printf '%s|%s|%s\n' "$name" "$pic" "$sch"
    done
    ;;

apply)
    id="$1"; scheme="$2"
    case "$id" in ""|*/*|.*) exit 2 ;; esac
    have_spicetify || exit 3
    [ -f "$repo/$id/user.css" ] || exit 2
    sp="$(spotify_dir)"
    [ -n "$sp" ] && [ -w "$sp" ] && [ -w "$sp/Apps" ] || exit 4
    td="$(themes_dir)" || exit 3
    mkdir -p "$td" || exit 6
    rm -rf "$td/$id" && cp -r "$repo/$id" "$td/$id" || exit 6
    spicetify config spotify_path "$sp" >/dev/null 2>&1
    if ! spicetify config current_theme "$id" color_scheme "$scheme" \
            inject_css 1 replace_colors 1 overwrite_assets 1 inject_theme_js 1 >/dev/null 2>&1; then
        exit 6
    fi
    # First time: back up the stock Spotify so `restore` has something to go back to.
    spicetify backup apply >/dev/null 2>&1 || spicetify apply >/dev/null 2>&1 || exit 6
    ;;

revert)
    have_spicetify || exit 3
    spicetify config current_theme "" color_scheme "" >/dev/null 2>&1
    spicetify restore >/dev/null 2>&1 || exit 6
    ;;

*)
    echo "usage: spotify-theme.sh status|fetch|list|apply <id> [scheme]|revert" >&2
    exit 2
    ;;
esac
