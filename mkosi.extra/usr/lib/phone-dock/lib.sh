# Phone dock: shared settings and battery code, sourced by phone-loop and
# battery-watch (both run as the kiosk user). The settings file is only ever
# parsed as key=number lines and checked against fixed lists; it is never run.
# shellcheck shell=bash

SETTINGS_FILE=${HOME:-/var/lib/kiosk}/settings.conf
POWER_SUPPLY_DIR=${POWER_SUPPLY_DIR:-/sys/class/power_supply}   # tests point these elsewhere
BACKLIGHT_DIR=${BACKLIGHT_DIR:-/sys/class/backlight}
SETTINGS_KEYS=(alert1 alert2 alert3 repeat beep flash phone_step countdown)
declare -gA SET

settings_defaults() {
    SET=([alert1]=20 [alert2]=10 [alert3]=5 [repeat]=2 [beep]=1 [flash]=1
         [phone_step]=10 [countdown]=5)
}

# Allowed values for each setting, in order.
settings_options() {
    case $1 in
        alert1|alert2|alert3) echo "0 5 10 15 20 25 30 35 40 45 50" ;;
        repeat)               echo "0 1 2 5" ;;
        beep|flash)           echo "0 1" ;;
        phone_step)           echo "0 5 10" ;;
        countdown)            echo "0 3 5 10" ;;
    esac
}

settings_valid() {
    local opt
    for opt in $(settings_options "$1"); do
        [[ $2 == "$opt" ]] && return 0
    done
    return 1
}

settings_load() {
    local line
    settings_defaults
    [[ -r $SETTINGS_FILE ]] || return 0
    while IFS= read -r line; do
        [[ $line =~ ^([a-z0-9_]+)=([0-9]{1,3})$ ]] || continue
        if settings_valid "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"; then
            SET[${BASH_REMATCH[1]}]=${BASH_REMATCH[2]}
        fi
    done < "$SETTINGS_FILE"
}

# Write all settings at once (temporary file, then rename).
settings_save() {
    local key tmp=$SETTINGS_FILE.tmp
    {
        echo "# Phone Dock settings, changed from the Settings screen (S)."
        for key in "${SETTINGS_KEYS[@]}"; do
            echo "$key=${SET[$key]}"
        done
    } > "$tmp" && mv -f "$tmp" "$SETTINGS_FILE"
}

# Alert levels in use, highest first, without duplicates or zeros.
alert_levels() {
    local l seen=" " out=()
    for l in $(printf '%s\n' "${SET[alert1]}" "${SET[alert2]}" "${SET[alert3]}" | sort -rn); do
        (( l > 0 )) || continue
        [[ $seen == *" $l "* ]] && continue
        seen+="$l "
        out+=("$l")
    done
    echo "${out[*]}"
}

read_sys() { [[ -r $1 ]] && printf '%s' "$(< "$1")" 2>/dev/null; }

# The laptop's own battery (a mouse's or keyboard's is skipped). Sets bat_pct,
# bat_state (charging, plugged, full or discharging) and bat_min (minutes left,
# or to full while charging; 0 when unknown). False if there is no battery.
battery_read() {
    local ps dir="" ac=0 status now rate full min=0
    bat_pct=0
    bat_state=none
    bat_min=0
    for ps in "$POWER_SUPPLY_DIR"/*; do
        case $(read_sys "$ps/type") in
            Mains)   [[ $(read_sys "$ps/online") == 1 ]] && ac=1 ;;
            Battery) [[ -z $dir && $(read_sys "$ps/scope") != Device ]] && dir=$ps ;;
        esac
    done
    [[ -n $dir ]] || return 1
    bat_pct=$(read_sys "$dir/capacity")
    [[ $bat_pct =~ ^[0-9]+$ ]] || return 1
    status=$(read_sys "$dir/status")
    case $status in
        Charging)       bat_state=charging ;;
        Full)           bat_state=full ;;
        "Not charging") bat_state=plugged ;;
        Discharging)    bat_state=discharging ;;
        *)              if (( ac )); then bat_state=plugged; else bat_state=discharging; fi ;;
    esac

    # Minutes from energy (uWh, uW) or charge (uAh, uA), whichever exists.
    now=$(read_sys "$dir/energy_now"); rate=$(read_sys "$dir/power_now"); full=$(read_sys "$dir/energy_full")
    if ! [[ $now =~ ^[0-9]+$ && $rate =~ ^[1-9][0-9]*$ ]]; then
        now=$(read_sys "$dir/charge_now"); rate=$(read_sys "$dir/current_now"); full=$(read_sys "$dir/charge_full")
    fi
    if [[ $now =~ ^[0-9]+$ && $rate =~ ^[1-9][0-9]*$ ]]; then
        if [[ $bat_state == discharging ]]; then
            min=$(( now * 60 / rate ))
        elif [[ $bat_state == charging && $full =~ ^[0-9]+$ ]] && (( full > now )); then
            min=$(( (full - now) * 60 / rate ))
        fi
    fi
    (( min > 0 && min < 48 * 60 )) && bat_min=$min
    return 0
}

# 160 -> "2 h 40 min", 25 -> "25 min".
fmt_minutes() {
    if (( $1 >= 60 && $1 % 60 )); then echo "$(( $1 / 60 )) h $(( $1 % 60 )) min"
    elif (( $1 >= 60 )); then echo "$(( $1 / 60 )) h"
    else echo "$1 min"; fi
}

# One line about the battery, e.g. "64% · about 2 h 40 min left".
battery_text() {
    case $bat_state in
        discharging)
            if (( bat_min )); then echo "$bat_pct% · about $(fmt_minutes "$bat_min") left"
            else echo "$bat_pct% · on battery"; fi ;;
        charging)
            if (( bat_min )); then echo "$bat_pct% · charging, full in about $(fmt_minutes "$bat_min")"
            else echo "$bat_pct% · charging"; fi ;;
        full)    echo "$bat_pct% · charged" ;;
        *)       echo "$bat_pct% · plugged in" ;;
    esac
}
