#!/usr/bin/env bash
# CrateOS SSH boot banner. Press any key to skip the animation.
# Title lettering rendered from the Pirata One font (SIL OFL).

[[ -t 1 || -n ${FORCE_BANNER:-} ]] || exit 0
export LC_ALL=C.UTF-8   # keeps the block characters from being sliced mid-byte

W=$'\e[1;97m' R=$'\e[1;31m' DR=$'\e[0;31m' G=$'\e[1;32m' D=$'\e[0;90m' N=$'\e[0m'

SPEED=${CRATE_SPEED:-1}   # 2 = twice as slow, 0.5 = twice as fast
SKIP=0
if [[ -t 0 ]]; then
    OLD_STTY=$(stty -g)
    stty -echo
    trap 'stty "$OLD_STTY"; printf "%s" "$N"' EXIT
    trap 'exit 130' INT TERM
fi

nap() {
    (( SKIP )) && return
    local t
    t=$(awk -v a="$1" -v s="$SPEED" 'BEGIN { printf "%.3f", a * s }')
    if [[ -t 0 ]]; then
        read -rsn1 -t "$t" _ && SKIP=1
    else
        sleep "$t"
    fi
}

type_line() {   # text, color, delay per character
    local i
    printf '%s' "$2"
    for (( i = 0; i < ${#1}; i++ )); do
        printf '%s' "${1:i:1}"
        nap "${3:-0.03}"
    done
    printf '%s\n' "$N"
}

# ---------- telemetry ----------
FAULTS=0

GPUS=$(timeout 3 nvidia-smi --query-gpu=name,temperature.gpu --format=csv,noheader,nounits 2>/dev/null)
gpu_temp() { awk -F', *' -v m="$1" 'index($1, m) { print $2; exit }' <<< "$GPUS"; }
T3070=$(gpu_temp 3070)
TP40=$(gpu_temp P40)

if mountpoint -q /mnt/storage; then
    POOL="$(df -h --output=pcent /mnt/storage | tail -n1 | tr -d ' ') USED" POOL_C=$G
else
    POOL="NOT MOUNTED" POOL_C=$R
    (( FAULTS++ ))
fi

VPN=MISSING
for c in crate-gluetun gluetun; do
    s=$(timeout 3 docker inspect -f '{{.State.Status}}{{if .State.Running}}{{with .State.Health}} {{.Status}}{{end}}{{end}}' "$c" 2>/dev/null) || continue
    VPN=${s##* }
    break
done
VPN=${VPN^^}
if [[ $VPN == HEALTHY || $VPN == RUNNING ]]; then VPN_C=$G; else VPN_C=$R; (( FAULTS++ )); fi

read -r up _ < /proc/uptime
up=${up%.*}
UP="$(( up / 86400 ))d $(( up % 86400 / 3600 ))h $(( up % 3600 / 60 ))m"

# ---------- title ----------
# 1 login in 10 gets the ornate lettering. Force it with CRATE_FONT=rare or CRATE_FONT=main.
FONT=${CRATE_FONT:-}
[[ -n $FONT ]] || { (( RANDOM % 10 == 0 )) && FONT=rare || FONT=main; }

if [[ $FONT == rare ]]; then   # Manufacturing Consent (SIL OFL)
mapfile -t ART <<'ART'
            ▄▄                                        ▄   ▄▄          ▄▄    █
        ▄▀▄█████▄                                   ▄██▄█▀███▄      ▄███████▀
      ▄████ █▀▀▀                      {▄}            ▄█▀▀██ ▀▀███   ▄█  ▀▀▀▀█▀
     ▄█▀ ██ █      ▄▄ ▄▄▄    ▄▄      {██}       ▄    ██ ███ █ ▀██▄  ██     ▄
     ██  ██ █     ███▄███  ▄▀███▄▄  {███▀▀}  ▄▄███  ███ ███ ▄▄▀▀██  ████ ▄████▄
     ██  ██ █      ███    ▀▄  ███   {███}   ███ ██▀ ███ ███ █▄▄▀██   ▀██▀ █▀███
     ██▄▄▀▀ █      ███     ▄█ ███   {███}   ███▄▀   ████▀   █  ▄█    ▄▀   █ ███
     ▀██▄   █  ▄█  ███    ██▄ ███   {███}   ███      ███    █  █▀   ▄█▄▄▄▄█ ██▀
      ▀███▄▄█▄██  ▄███▄   ███▄███▄  {███▄}  ▀███▄▄▀  ▀███▄▄▄▄▄█▀   █████████▀
        ▀████▀▀     ▀▀     ▀▀▀ ▀▀    {▀▀▀}    ▀█▀      ▀█████▀     █    ▀▀▀
                                                                 █▄     ▄▄▀
                                                                  ▀█████▀
ART
else                           # Pirata One (SIL OFL)
mapfile -t ART <<'ART'
            ▄▄██                                     ▄▄███      ▄██
          ▄██▀███                     {▄}            ▄██▀▀███  ▄██▀███▄
          ███ ███▄                   {▄█}            ███  ███  ███ ▀█▀▀
          ███ ▀█▀▀ ▄██▄▄██  ▄▄▄██▄  {████}    ▄▄██   ███  ███  ███
          ███      ████████ ▀▀████  {███}  ▄███▀███  ███  ███  ███
          ███       ██  ███    ███  {███}  ███  ███  ███  ███  ███▄▄██▄
          ███       ██  ▀   ▄▄████  {███}  ███  ███  ███  ███   ██▀▀███
          ███       ██    ▄██▀ ███  {███}  ███  ███  ███  ███       ███
          ███       ██    ███  ███  {███}  █████▀    ███  ███       ███
          ███▄      ██    ███  ███  {███}  ███▄      ███  ███  ▄██▄ ███
          ▀████▄▄   ███   ▀███▄████ {████}  ███▄▄▄   ▀███▄██▀   ███▄██▀
            ▀█▀▀    ▀▀▀    ▀█▀  █▀   {█▀}   ▀██▀▀     ▀█▀▀      ▀██▀▀
ART
fi

draw_art() {   # base color, delay per row; {..} marks the red t
    local row
    for row in "${ART[@]}"; do
        row=${row//\{/$R}
        row=${row//\}/$1}
        printf '\e[2K%s%s%s\n' "$1" "$row" "$N"
        nap "$2"
    done
}

rule() { printf '%s%s%s\n' "$DR" "$1" "$N"; nap 0.12; }

COLS=$({ stty size </dev/tty | cut -d' ' -f2; } 2>/dev/null)   # ask the terminal itself
[[ $COLS =~ ^[1-9][0-9]*$ ]] || COLS=80                       # unknown: assume it fits
echo
if (( COLS >= 80 )); then
    rule ' †═╦═══╦═══╦═══════════════════════════╡ † ╞══════════════════════════╦═══╦═╦†'
    rule '   ╨   ║   ╨                            ▼                           ╨   ║ ╨'
    rule '       ▼                                                                ▼'
    draw_art "$D" 0.14                    # rises out of the dark
    if (( ! SKIP )); then
        nap 0.5
        printf '\e[%dA' "${#ART[@]}"
        draw_art "$W" 0.06                # then ignites white
    fi
    rule ' \\\###///\\\###///\\\###///\\\###// † \\###///\\\###///\\\###///\\\###///'
else
    printf '  %s† %sC R A T E O S %s†%s  (window reports %s columns)%s\n' "$R" "$W" "$R" "$D" "$COLS" "$N"
fi
nap 0.6

# ---------- boot log ----------
type_line '   "THE GRAND LIBRARY" :: SANCTUM OF SILICON & IRON   [X99-E // REV 2.2]' "$W" 0.035
rule ' ──────────────────────────────────────────────────────────────────────────────'
nap 0.3

row() {   # label, tag, value, value color
    local dots='........................................'
    printf '  %s[::]%s %s%s %s%s%s [%-10s]  ' "$R" "$N" "$W" "$1" "$D" "${dots:0:$(( 34 - ${#1} ))}" "$N" "$2"
    nap 0.25
    printf '%s%s%s\n' "$4" "$3" "$N"
    nap 0.2
}
temp_row() { if [[ -n $3 ]]; then row "$1" "$2" "$3°C" "$G"; else row "$1" "$2" "NO SIGNAL" "$R"; fi; }

printf '  %s[::]%s %sMOUNTING KERNEL TELEMETRY%s %s......... %s[' "$R" "$N" "$W" "$N" "$D" "$N"
for (( i = 0; i < 14; i++ )); do printf '%s█' "$W"; nap 0.07; done
printf '%s]  %s100%%%s\n' "$N" "$G" "$N"
nap 0.3

[[ -n $T3070 ]] || (( FAULTS++ ))
[[ -n $TP40 ]] || (( FAULTS++ ))
temp_row "PINNING GPU0 (RTX 3070 8G)" " COMFY/3D" "$T3070"
temp_row "PINNING GPU1 (TESLA P40 24G)" "  OLLAMA" "$TP40"
row "CHECKING 24TB SAS/SATA POOL" " MERGERFS" "$POOL" "$POOL_C"
row "CHECKING VPN CONTAINER" " GLUETUN" "$VPN" "$VPN_C"

rule ' ──────────────────────────────────────────────────────────────────────────────'
if (( FAULTS )); then STATE="${R}DEGRADED ($FAULTS)"; else STATE="${G}ONLINE"; fi
printf '  %s(†)%s %sSYSTEM STATUS:%s %s%s  %s|%s  %sUPTIME: %s%s\n' "$R" "$N" "$W" "$N" "$STATE" "$N" "$D" "$N" "$W" "$UP" "$N"
[[ -f /var/run/reboot-required ]] && printf '  %s(!) REBOOT REQUIRED FOR UPDATES%s\n' "$R" "$N"
nap 0.4
if (( FAULTS )); then MSG="WELCOME BACK, AIDEN. THE LIBRARY NEEDS YOU."; else MSG="WELCOME BACK, AIDEN. ALL DAEMONS BOUND."; fi
printf '  %s(†)%s ' "$R" "$N"
type_line "$MSG" "$W" 0.05
printf '\a\n'
