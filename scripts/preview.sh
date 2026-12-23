#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Preview the lock screen or the login screen in a window. Nothing is installed and your session
# is not locked. Closing the window ends the preview.
# Usage: scripts/preview.sh [--conf FILE] [binary]
#        scripts/preview.sh --login [--one-user] [--conf FILE] [binary]
# The binary is upstream/target/release/cosmic-greeter, or with --login .../release/examples/preview.
# FILE is used instead of /etc/cosmic-lockscreen.conf.
#
# It starts a second cosmic-comp in a window. The lock screen locks only that one. Unlocking uses
# your real password through PAM; this script never sees it.
# The login screen gets fakes for greetd, logind and the greeter daemon: see examples/preview.rs.
# It never checks a real password, starts a session or turns the computer off.
set -euo pipefail
caller_lc_all=${LC_ALL-}
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
# lib.sh sets LC_ALL=C, which would change the language of the preview.
unset LC_ALL
[[ -z $caller_lc_all ]] || export LC_ALL=$caller_lc_all

usage="usage: scripts/preview.sh [--login [--one-user]] [--conf FILE] [binary]"

# Runs inside the new compositor, which starts it with the new WAYLAND_DISPLAY.
inside() {
    local screen=$1 binary=$2 tmp=$3 real=$4 socket inode fd owned='' bg status=0
    shift 4
    [[ -n ${WAYLAND_DISPLAY-} ]] || die "WAYLAND_DISPLAY is empty. The $screen screen was not started."
    # XDG_RUNTIME_DIR is a new directory, so only the new compositor has a socket there.
    [[ $XDG_RUNTIME_DIR == "$tmp/run" && $WAYLAND_DISPLAY != /* ]] ||
        die "WAYLAND_DISPLAY is not in the preview's own directory. The $screen screen was not started."
    socket=$(realpath -e -- "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY") || die "no such socket. The $screen screen was not started."
    [[ -S $socket && $socket == "$tmp/run/"* && ! $socket -ef $real ]] ||
        die "$socket is not the preview's socket. The $screen screen was not started."
    # The process that listens on it must be our parent, the new compositor.
    inode=$(awk -v s="$socket" '$NF == s { print $7 }' /proc/net/unix)
    for fd in "/proc/$PPID/fd"/*; do
        [[ -z $inode || $(readlink "$fd") != "socket:[$inode]" ]] || owned=1
    done
    [[ -n $owned && $(readlink "/proc/$PPID/exe") == "$comp" ]] ||
        die "the new compositor does not own $socket. The $screen screen was not started."

    if [[ $screen == login ]]; then
        "$binary" "$tmp" "$@" || status=$?
        if ((status == 0)); then
            echo "The preview is over."
        else
            echo "The login screen ended with status $status. Try: journalctl --user -b -e" >&2
        fi
        return "$status"
    fi

    cosmic-bg &
    bg=$!
    "$binary" || status=$?
    # If it has ended, its number can belong to another process by now.
    [[ $(jobs -pr) != "$bg" ]] || kill "$bg" 2>/dev/null || true
    if ((status == 0)); then
        echo "Unlocked. The preview is over."
    else
        echo "The lock screen ended with status $status. Try: journalctl --user -b -e" >&2
    fi
    return "$status"
}

comp=$(command -v cosmic-comp) || die "cosmic-comp is not installed"
comp=$(realpath -e -- "$comp")
if [[ ${1-} == --inside ]]; then
    shift
    inside "$@"
    exit
fi

screen=lock conf='' options=()
while [[ ${1-} == -* ]]; do
    case $1 in
        --login) screen=login ;;
        --one-user) options=(--one-user) ;;
        --conf)
            (($# >= 2)) || die "$usage"
            conf=$(realpath -e -- "$2") || die "the settings file $2 does not exist"
            [[ -f $conf && -r $conf ]] || die "the settings file $2 is not a file you can read"
            shift
            ;;
        *) die "$usage" ;;
    esac
    shift
done
(($# <= 1)) || die "$usage"
[[ $screen == login || ${#options[@]} == 0 ]] || die "$usage"
if [[ $screen == login ]]; then
    default=$up/target/release/examples/preview recipe=build-preview needs=(dbus-daemon setpriv)
else
    default=$up/target/release/cosmic-greeter recipe=build needs=(cosmic-bg)
fi
binary=$(realpath -e -- "${1:-$default}") || die "the binary is missing. Run: just $recipe"
[[ -f $binary && -x $binary ]] || die "$binary is not a program"
# The preview program says this when it is started in another way. cosmic-greeter would ignore
# the options and show the lock screen.
[[ $screen == lock ]] || grep -aqF 'Run: scripts/preview.sh --login' -- "$binary" ||
    die "$binary is not the login screen preview. Run: just build-preview"
for cmd in "${needs[@]}" dbus-run-session setsid awk pgrep; do
    command -v "$cmd" >/dev/null || die "$cmd is not installed"
done
[[ -n ${WAYLAND_DISPLAY-} && -n ${XDG_RUNTIME_DIR-} ]] || die "run this from a terminal in your COSMIC session"
[[ $WAYLAND_DISPLAY == /* ]] || WAYLAND_DISPLAY=$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY
real=$(realpath -e -- "$WAYLAND_DISPLAY") || die "$WAYLAND_DISPLAY does not exist"
[[ -S $real ]] || die "$real is not a socket"

tmp=
# True while the group is ours. Once all its processes are gone, the system can reuse the number.
# shellcheck disable=SC2317 # called by cleanup
group_is_ours() {
    local pid
    [[ $(jobs -pr) != "$1" ]] || return 0
    # The first process is gone, but others may be left. They have our directory in their environment.
    for pid in $(pgrep -g "$1"); do
        ! grep -qszxF -- "XDG_RUNTIME_DIR=$tmp/run" "/proc/$pid/environ" || return 0
    done
    return 1
}
# shellcheck disable=SC2317 # called by the trap
cleanup() {
    trap '' INT TERM HUP
    # Not a variable set after the start: Ctrl+C could come between the two.
    local group=${!-}
    if [[ -n $group ]] && group_is_ours "$group"; then
        # The plain PID covers a Ctrl+C before setsid has made the group.
        [[ $(jobs -pr) != "$group" ]] || kill -TERM "$group" 2>/dev/null || true
        kill -TERM -- "-$group" 2>/dev/null || true
        for _ in {1..30}; do
            group_is_ours "$group" || break
            sleep 0.1
        done
        ! group_is_ours "$group" || kill -KILL -- "-$group" 2>/dev/null || true
        wait "$group" 2>/dev/null || true
    fi
    [[ -z $tmp ]] || rm -rf -- "$tmp"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
# The path goes into PATH and D-Bus addresses, where a colon, for example, has a meaning.
where=$(realpath -- "${TMPDIR:-/tmp}")
(LC_ALL=C && [[ $where =~ ^[A-Za-z0-9/._-]+$ ]]) ||
    die "the path of the temporary directory has unusual characters. Set TMPDIR to another one, like /tmp"
# Ctrl+C must not stop mktemp between making the directory and printing its name.
tmp=$(trap '' INT TERM HUP && mktemp -d -p "$where")

# Copies, so the preview never writes to your real settings.
mkdir -m 700 "$tmp"/{run,config,state,bin}
for kind in config state; do
    var=XDG_${kind^^}_HOME
    default=$HOME/.config
    [[ $kind == config ]] || default=$HOME/.local/state
    [[ ! -d ${!var:-$default}/cosmic ]] || cp -rL -- "${!var:-$default}/cosmic" "$tmp/$kind/"
done
# stand_in <command> <script>: the preview runs the script in place of the command.
stand_in() {
    local file=$tmp/bin/$1
    # shellcheck disable=SC2016 # $1 is for the script
    printf '#!/bin/bash\n[[ ${1-} != --is-stand-in ]] || exit 0\n%s\n' "$2" >"$file"
    chmod +x "$file"
    if [[ $(PATH=$tmp/bin:$PATH type -P "$1") != "$file" ]] || ! "$file" --is-stand-in; then
        die "programs in $where do not run. Set TMPDIR to another directory"
    fi
}
# A compositor tells systemd its WAYLAND_DISPLAY. This one must not.
stand_in systemctl 'exit 0'
stand_in dbus-update-activation-environment 'exit 0'

# Only a file named with --conf counts, not one that is left in the environment.
if [[ -n $conf ]]; then
    settings=("COSMIC_LOCKSCREEN_CONF=$conf")
else
    [[ -z ${COSMIC_LOCKSCREEN_CONF-} ]] || echo "COSMIC_LOCKSCREEN_CONF is ignored. Use --conf FILE." >&2
    settings=(-u COSMIC_LOCKSCREEN_CONF)
fi

if [[ $screen == login ]]; then
    # The real screen reader would speak, and write to your real files.
    stand_in orca 'echo "Screen reader: it would start now."; exec sleep infinity'
    # The real on-screen keyboard. It must end with the login screen, and it writes a lot.
    if osk=$(command -v cosmic-osk); then
        stand_in cosmic-osk "exec setpriv --pdeathsig KILL -- $(printf %q "$osk") \"\$@\" >/dev/null 2>&1"
    fi
    mkdir -m 700 "$tmp/cache"
    settings+=("XDG_CACHE_HOME=$tmp/cache")
    hint="Close the window or press Ctrl+C here to stop."
else
    hint="Unlock with your password, close the window, or press Ctrl+C here."
fi

# No system bus: without logind, the lock screen locks at once and exits after the unlock.
# The login screen gets a bus with fake services from its preview program.
# This address never works, because /dev/null is not a directory.
env -u XDG_SESSION_ID -u COSMIC_SESSION_SOCK -u NOTIFY_SOCKET -u WAYLAND_SOCKET -u DISPLAY \
    -u HOST_XDG_CONFIG_HOME -u HOST_XDG_STATE_HOME -u DBUS_SESSION_BUS_ADDRESS \
    -u FLATPAK_ID -u LIBEI_SOCKET "${settings[@]}" \
    PATH="$tmp/bin:$PATH" XDG_RUNTIME_DIR="$tmp/run" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state" \
    DBUS_SYSTEM_BUS_ADDRESS=unix:path=/dev/null/no-system-bus WAYLAND_DISPLAY="$real" COSMIC_BACKEND=winit \
    setsid dbus-run-session -- "$comp" --no-xwayland \
    "$(realpath -- "${BASH_SOURCE[0]}")" --inside \
    "$screen" "$binary" "$tmp" "$real" "${options[@]}" </dev/null &
echo "Previewing $binary. $hint"
status=0
wait $! || status=$?
exit "$status"
