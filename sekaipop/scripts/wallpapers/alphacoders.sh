#!/bin/sh

# Helper for AlphaCodersService.qml (Alpha Coders, API 4.0).
#
#   alphacoders.sh search <url>                     print the JSON answer
#   alphacoders.sh download <url> <dir> <name>      save as <dir>/<name>, print that path
#   alphacoders.sh have <dir>                       ids already downloaded in <dir>
#
# The API key is the first line of ~/.config/sekaipop/alphacoders.key. It is read here and
# handed to curl on stdin, so it is never in the shell's settings or in the process list.
#
# Exit codes: 0 done, 2 bad arguments, 3 too many requests, 4 error answer,
# 5 unreachable, 6 no key or key refused, 127 curl is missing.

mode="$1"
keyfile="${XDG_CONFIG_HOME:-$HOME/.config}/sekaipop/alphacoders.key"

command -v curl >/dev/null 2>&1 || { echo "alphacoders: curl is not installed" >&2; exit 127; }

case "$mode" in
    search)
        case "$2" in
            https://api.alphacoders.com/4.0/search\?*|https://api.alphacoders.com/4.0/contents\?*|https://api.alphacoders.com/4.0/tags/[0-9]*\?*) ;;
            *) echo "alphacoders: not a search URL" >&2; exit 2 ;;
        esac
        case "$2" in *[\"\\[:space:]]*) exit 2 ;; esac
        key=$(head -n 1 "$keyfile" 2>/dev/null | tr -d '[:space:]')
        case "$key" in
            ''|*[!A-Za-z0-9_-]*) echo "alphacoders: no usable key in $keyfile" >&2; exit 6 ;;
        esac
        tmp=$(mktemp) || exit 1
        trap 'rm -f "$tmp"' EXIT
        code=$(printf 'url = "%s&auth=%s"\n' "$2" "$key" |
            curl -sS --max-time 60 --connect-timeout 10 -A "SekaiPop" -o "$tmp" -w '%{http_code}' -K -) || {
            echo "alphacoders: could not reach the API" >&2
            exit 5
        }
        grep -q '"invalid_auth"' "$tmp" && { echo "alphacoders: key refused" >&2; exit 6; }
        grep -q '"rate_limit"' "$tmp" && { echo "alphacoders: too many requests" >&2; exit 3; }
        case "$code" in
            200) cat "$tmp" ;;
            429) echo "alphacoders: too many requests" >&2; exit 3 ;;
            *) echo "alphacoders: HTTP $code" >&2; exit 4 ;;
        esac
        ;;
    download)
        url="$2"; dir="$3"; name="$4"
        case "$url" in https://*) ;; *) exit 2 ;; esac
        host=${url#https://}; host=${host%%/*}
        case "$host" in
            *[!A-Za-z0-9.-]*) exit 2 ;;
            *.alphacoders.com) ;;
            *) echo "alphacoders: not an Alpha Coders image URL: $host" >&2; exit 2 ;;
        esac
        case "$name" in
            */*|*..*) exit 2 ;;
            alphacoders-*.jpg|alphacoders-*.png|alphacoders-*.webp) ;;
            *) echo "alphacoders: bad file name" >&2; exit 2 ;;
        esac
        [ -n "$dir" ] || exit 2
        if [ -s "$dir/$name" ]; then
            printf '%s\n' "$dir/$name"
            exit 0
        fi
        mkdir -p "$dir" || exit 1
        part="$dir/$name.part"
        codef="$part.code"
        trap 'kill "$child" 2>/dev/null; rm -f "$part" "$codef"; exit 143' TERM INT
        curl -sS -L --proto =https --max-time 300 --connect-timeout 10 -A "SekaiPop" -o "$part" -w '%{http_code}' -- "$url" > "$codef" &
        child=$!
        if wait "$child"; then
            case "$(cat "$codef" 2>/dev/null)" in
                200) rc=0 ;;
                429) echo "alphacoders: too many requests" >&2; rc=3 ;;
                *) echo "alphacoders: HTTP $(cat "$codef" 2>/dev/null) for $url" >&2; rc=4 ;;
            esac
        else
            echo "alphacoders: could not reach $url" >&2
            rc=5
        fi
        rm -f "$codef"
        trap - TERM INT
        if [ "$rc" -ne 0 ] || [ ! -s "$part" ]; then
            rm -f "$part"
            [ "$rc" -ne 0 ] && exit "$rc"
            exit 4
        fi
        mv -f "$part" "$dir/$name" || exit 1
        printf '%s\n' "$dir/$name"
        ;;
    have)
        [ -d "$2" ] || exit 0
        for f in "$2"/alphacoders-*; do
            [ -f "$f" ] || continue
            case "$f" in *.part|*.code) continue ;; esac
            b=${f##*/}
            id=${b#alphacoders-}
            printf '%s\n' "${id%.*}"
        done
        ;;
    *)
        echo "usage: $0 search <url> | download <url> <dir> <name> | have <dir>" >&2
        exit 2
        ;;
esac
