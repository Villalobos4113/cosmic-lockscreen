#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Preview the lock screen in a window. Nothing is installed and your session is not locked.
# Usage: scripts/preview.sh [binary]     (default: upstream/target/release/cosmic-greeter)
# It starts a second cosmic-comp in a window and locks only that one. Unlocking uses your
# real password through PAM; this script never sees it. Closing the window ends the preview.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# Runs inside the new compositor, which starts it with the new WAYLAND_DISPLAY.
inside() {
    local binary=$1 tmp=$2 real=$3 socket inode fd owned='' bg status=0
    [[ -n ${WAYLAND_DISPLAY-} ]] || die "WAYLAND_DISPLAY is empty. The lock screen was not started."
    # XDG_RUNTIME_DIR is a new directory, so only the new compositor has a socket there.
    [[ $XDG_RUNTIME_DIR == "$tmp/run" && $WAYLAND_DISPLAY != /* ]] ||
        die "WAYLAND_DISPLAY is not in the preview's own directory. The lock screen was not started."
    socket=$(realpath -e -- "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY") || die "no such socket. The lock screen was not started."
    [[ -S $socket && $socket == "$tmp/run/"* && ! $socket -ef $real ]] ||
        die "$socket is not the preview's socket. The lock screen was not started."
    # The process that listens on it must be our parent, the new compositor.
    inode=$(awk -v s="$socket" '$NF == s { print $7 }' /proc/net/unix)
    for fd in "/proc/$PPID/fd"/*; do
        [[ -z $inode || $(readlink "$fd") != "socket:[$inode]" ]] || owned=1
    done
    [[ -n $owned && $(readlink "/proc/$PPID/exe") == "$comp" ]] ||
        die "the new compositor does not own $socket. The lock screen was not started."

    cosmic-bg &
    bg=$!
    "$binary" || status=$?
    kill "$bg" 2>/dev/null || true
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

(($# <= 1)) || die "usage: scripts/preview.sh [binary]"
binary=$(realpath -e -- "${1:-$up/target/release/cosmic-greeter}") || die "the binary is missing. Run: just build"
[[ -f $binary && -x $binary ]] || die "$binary is not a program"
for cmd in cosmic-bg dbus-run-session setsid awk pgrep; do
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
# Ctrl+C must not stop mktemp between making the directory and printing its name.
tmp=$(trap '' INT TERM HUP && mktemp -d -p "$(realpath -- "${TMPDIR:-/tmp}")")

# Copies, so the preview never writes to your real settings.
mkdir -m 700 "$tmp"/{run,config,state,bin}
for kind in config state; do
    var=XDG_${kind^^}_HOME
    default=$HOME/.config
    [[ $kind == config ]] || default=$HOME/.local/state
    [[ ! -d ${!var:-$default}/cosmic ]] || cp -rL -- "${!var:-$default}/cosmic" "$tmp/$kind/"
done
# A compositor tells systemd its WAYLAND_DISPLAY. This one must not.
for cmd in systemctl dbus-update-activation-environment; do
    printf '#!/bin/sh\nexit 0\n' >"$tmp/bin/$cmd"
    chmod +x "$tmp/bin/$cmd"
done

# No system bus: without logind, the lock screen locks at once and exits after the unlock.
env -u XDG_SESSION_ID -u COSMIC_SESSION_SOCK -u NOTIFY_SOCKET -u WAYLAND_SOCKET -u DISPLAY \
    -u HOST_XDG_CONFIG_HOME -u HOST_XDG_STATE_HOME -u DBUS_SESSION_BUS_ADDRESS \
    PATH="$tmp/bin:$PATH" XDG_RUNTIME_DIR="$tmp/run" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state" \
    DBUS_SYSTEM_BUS_ADDRESS="unix:path=$tmp/no-system-bus" WAYLAND_DISPLAY="$real" COSMIC_BACKEND=winit \
    setsid dbus-run-session -- "$comp" --no-xwayland \
    "$(realpath -- "${BASH_SOURCE[0]}")" --inside "$binary" "$tmp" "$real" </dev/null &
echo "Previewing $binary. Unlock with your password, close the window, or press Ctrl+C here."
status=0
wait $! || status=$?
exit "$status"
