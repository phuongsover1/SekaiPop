#!/usr/bin/env bash
# Mic chỉ giữ giọng nói (PipeWire: khử vọng WebRTC -> RNNoise).
#   ./setup.sh                      cài, tự tìm mic
#   ./setup.sh --mic <tên>          cài cho một mic cụ thể (xem: pactl list short sources)
#   ./setup.sh --volume 37%         đặt luôn âm lượng mic gốc
#   ./setup.sh --remove             gỡ, trả lại mic gốc
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
conf=${XDG_CONFIG_HOME:-$HOME/.config}/pipewire/filter-chain.conf.d
aec=$conf/60-echo-cancel.conf
voice=$conf/70-voice-only.conf
mic= volume= remove=0

die() { echo "Lỗi: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
    case "$1" in
        --mic) mic=${2:?thiếu tên mic}; shift 2 ;;
        --volume) volume=${2:?thiếu âm lượng}; shift 2 ;;
        --remove) remove=1; shift ;;
        -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
        *) die "không hiểu tuỳ chọn: $1" ;;
    esac
done

[ "$(id -u)" -ne 0 ] || die "đừng chạy bằng root"
command -v pactl >/dev/null || die "cần pactl (gói libpulse)"

sources() { pactl list short sources | cut -f2; }
exists() { sources | grep -Fxq -- "$1"; }
is_muted() { LC_ALL=C pactl get-source-mute "$1" 2>/dev/null | grep -q yes; }
wait_for() { for _ in $(seq 50); do exists "$1" && return 0; sleep 0.1; done; return 1; }

default=$(pactl get-default-source)
installed=
[ ! -f "$aec" ] || installed=$(sed -n 's/.*target.object = "\(.*\)".*/\1/p' "$aec")
muted=0
! is_muted "$default" || muted=1

if [ "$remove" = 1 ]; then
    [ -z "$installed" ] || ! exists "$installed" || {
        pactl set-source-mute "$installed" "$muted"
        pactl set-default-source "$installed"
    }
    rm -f "$aec" "$voice"
    if compgen -G "$conf/*.conf" >/dev/null; then
        systemctl --user restart filter-chain.service
    else
        # "disable" tắt lây cả pipewire.socket (dòng Also= trong unit), nên bật lại nếu trước đó đang bật.
        socket=$(systemctl --user is-enabled pipewire.socket 2>/dev/null || true)
        systemctl --user disable --now filter-chain.service
        [ "$socket" != enabled ] || systemctl --user enable pipewire.socket
    fi
    echo "Đã gỡ. Âm lượng mic gốc được giữ nguyên."
    exit 0
fi

# Mic gốc: --mic, mic mặc định, mic đã cài lần trước, hoặc mic duy nhất.
if [ -z "$mic" ]; then
    case "$default" in
        *.monitor) ;;
        alsa_input.*|bluez_input.*) mic=$default ;;
    esac
fi
[ -n "$mic" ] || mic=$installed
if [ -z "$mic" ]; then
    mic=$(sources | grep '^alsa_input\.' || true)
    [ "$(printf '%s' "$mic" | grep -c .)" -eq 1 ] || {
        sources | grep -E '^(alsa|bluez)_input\.' >&2 || true
        die "không rõ dùng mic nào, chạy lại với --mic <tên>"
    }
fi
exists "$mic" || die "không thấy mic: $mic"

find_plugin() {
    for p in /usr/lib/ladspa/librnnoise_ladspa.so "$HOME/.local/lib/ladspa/librnnoise_ladspa.so"; do
        [ ! -f "$p" ] || { echo "$p"; return; }
    done
}
plugin=$(find_plugin)
if [ -z "$plugin" ]; then
    sudo pacman -S --needed noise-suppression-for-voice
    plugin=$(find_plugin)
fi
[ -n "$plugin" ] || die "không thấy librnnoise_ladspa.so"
[ -f /usr/lib/spa-0.2/aec/libspa-aec-webrtc.so ] || die "PipeWire thiếu bộ khử vọng WebRTC (gói pipewire-audio)"

mkdir -p "$conf"
sed "s|@MIC@|$mic|" "$here/60-echo-cancel.conf.in" > "$aec"
sed "s|@RNNOISE@|$plugin|" "$here/70-voice-only.conf.in" > "$voice"

# Giữ mic gốc tắt tới khi mic ảo có đúng trạng thái tắt/bật như trước.
pactl set-source-mute "$mic" 1
systemctl --user enable filter-chain.service
systemctl --user restart filter-chain.service
wait_for mic_clean && wait_for mic_voice || die "mic ảo không chạy, xem: journalctl --user -u filter-chain.service"
pactl set-source-volume mic_clean 100%
pactl set-source-volume mic_voice 100%
pactl set-source-mute mic_voice "$muted"
pactl set-source-mute mic_clean 0
pactl set-default-source mic_voice
[ -z "$volume" ] || pactl set-source-volume "$mic" "$volume"
pactl set-source-mute "$mic" 0

echo "Xong. Mic gốc: $mic"
LC_ALL=C pactl get-source-volume "$mic" | head -1
[ "$muted" = 0 ] || echo "Mic đang tắt, giống trước khi cài."
