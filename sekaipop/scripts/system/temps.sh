#!/bin/sh
# Prints "<cpu> <gpu>": the CPU and GPU temperatures in whole °C, "-" when there is
# no sensor. Read by services/TempSource.qml every few seconds.
#   CPU: the hwmon of coretemp (Intel), k10temp / zenpower (AMD)
#   GPU: nvidia-smi (NVIDIA), else the hwmon of amdgpu
cpu="-"; gpu="-"
for h in /sys/class/hwmon/hwmon*; do
    [ -r "$h/name" ] || continue
    case "$(cat "$h/name")" in
        coretemp|k10temp|zenpower) [ "$cpu" = "-" ] && [ -r "$h/temp1_input" ] && cpu=$(( $(cat "$h/temp1_input") / 1000 )) ;;
        amdgpu) [ "$gpu" = "-" ] && [ -r "$h/temp1_input" ] && gpu=$(( $(cat "$h/temp1_input") / 1000 )) ;;
    esac
done
if command -v nvidia-smi >/dev/null 2>&1; then
    t=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n 1 | tr -d ' ')
    case "$t" in ''|*[!0-9.]*) ;; *) gpu=${t%.*} ;; esac
fi
echo "$cpu $gpu"
