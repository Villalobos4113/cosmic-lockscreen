#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Install the patched login screen next to the stock one. Packaged files are not changed.
# Usage: sudo scripts/login.sh try [binary]   a trial, gone after a reboot
#                                             (default: upstream/target/release/cosmic-greeter)
#        sudo scripts/login.sh keep           make the trial permanent, after a login through it
# Undo:  sudo /opt/cosmic-login/undo
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
PATH=/usr/sbin:/usr/bin:/sbin:/bin
umask 022

usage="usage: sudo scripts/login.sh try [binary] | keep"
dest=/opt/cosmic-login
new=$dest.new
files=(cosmic-greeter-macos bin/cosmic-greeter greetd.toml built-for undo)
stock=/usr/bin/cosmic-greeter
unit=cosmic-greeter.service
unit_file=/usr/lib/systemd/system/$unit
config=/etc/greetd/cosmic-greeter.toml
etc_dir=/etc/systemd/system/$unit.d
run_dir=/run/systemd/system/$unit.d
name=cosmic-login.conf
# See scripts/login/cosmic-greeter.
mark=/run/cosmic-greeter/cosmic-login.started
worked=/run/cosmic-greeter/cosmic-login.worked
stock_exec="ExecStart=greetd --config $config"
stock_command='command = "cosmic-greeter-start"'
# shellcheck disable=SC2016 # $PATH is for the shell that greetd starts
our_command='command = "env PATH=/opt/cosmic-login/bin:$PATH cosmic-greeter-start"'
drop_in="# From cosmic-lockscreen, scripts/login.sh. Undo: sudo $dest/undo
[Service]
ExecStart=
ExecStart=greetd --config $dest/greetd.toml"

there() { [[ -e $1 || -L $1 ]]; }

# A real directory of root that nobody else can write to.
root_dir() {
    [[ -d $1 && ! -L $1 && -z $(find "$1" -maxdepth 0 \( ! -user root -o -perm /022 \)) ]] ||
        die "$1 is not a plain directory that only root can write to"
}

our_config() { sed "s|^command = .*|$our_command|" "$config"; }

# Runs --version as the user of the login screen, so missing libraries and permissions show.
version_of() {
    local out
    out=$(env -i PATH="$PATH" timeout 20 runuser -u cosmic-greeter -- setpriv --pdeathsig TERM "$1" --version) ||
        die "$1 does not run as the user cosmic-greeter"
    [[ $out =~ ^cosmic-greeter\ ([0-9][0-9.]*)( |$) ]] || die "$1 does not tell its version"
    echo "${BASH_REMATCH[1]}"
}

# Sets $version, or stops if the package is not the one the patches are for.
check_package() {
    local status changed
    read_pin
    read -r status version < <(dpkg-query -W -f '${db:Status-Status} ${Version}\n' cosmic-greeter 2>/dev/null) ||
        die "the version of the package cosmic-greeter is unknown"
    [[ $status == installed && -n $version ]] || die "the package cosmic-greeter is not fully installed"
    [[ $version == *"~${pin:0:7}" ]] ||
        die "the package cosmic-greeter is $version, but the patches are for commit ${pin:0:7}"
    # Reports files that are not as packaged. Settings files (c) may differ; the config is checked below.
    changed=$(dpkg --verify cosmic-greeter | grep -v '^[^ ]* c ') || true
    [[ -z $changed ]] || die "files of the package cosmic-greeter were changed:" "$changed"
}

check_service() {
    local d f prop
    [[ -d /run/systemd/system ]] || die "systemd is not running"
    for d in /etc /run /usr/local/lib; do
        ! there "$d/systemd/system/$unit" || die "$d/systemd/system/$unit replaces the packaged service"
    done
    # systemctl knows the drop-ins that are loaded. The directories have those that are not loaded yet.
    prop=$(systemctl show -p FragmentPath --value "$unit") || die "systemctl does not work"
    [[ $prop == "$unit_file" ]] || die "the service comes from '$prop', not from $unit_file"
    prop=$(systemctl show -p DropInPaths --value "$unit") || die "systemctl does not work"
    for f in $prop {/etc,/run,/usr/local/lib,/usr/lib}/systemd/{system,system.control}/{"$unit",display-manager.service,cosmic-.service,service}.d/*.conf \
        /run/systemd/{transient,generator,generator.early,generator.late}/"$unit"{,.d/*.conf}; do
        [[ $f == "$etc_dir/$name" || $f == "$run_dir/$name" ]] || ! there "$f" ||
            die "the service has another drop-in: $f"
    done
    [[ -f $unit_file && $(grep -E '^[[:space:]]*ExecStart[[:space:]]*=' "$unit_file") == "$stock_exec" ]] ||
        die "$unit_file does not have the line we expect: $stock_exec"
    [[ -f $config && $(grep -E '^[[:space:]]*command[[:space:]]*=' "$config") == "$stock_command" ]] ||
        die "$config does not have the line we expect: $stock_command"
}

check_paths() {
    local d f
    root_dir /opt
    for d in /etc /run; do
        root_dir "$d/systemd/system"
        d=$d/systemd/system/$unit.d
        ! there "$d" || root_dir "$d"
        for f in "$d/$name" "$d/$name.new"; do
            ! there "$f" || [[ -f $f && ! -L $f ]] || die "$f is not a plain file"
        done
    done
    for d in "$dest" "$new"; do
        there "$d" || continue
        root_dir "$d"
        # We delete these directories, so they must hold nothing else.
        while IFS= read -r -d '' f; do
            [[ " bin ${files[*]} " == *" $f "* ]] || die "$d has something that is not ours: $f"
        done < <(find "$d" -mindepth 1 -printf '%P\0')
    done
}

# Stops unless directory $1 holds every file, only root can write to it, and the binary runs.
check_files() {
    local f odd
    for f in "${files[@]}"; do
        [[ -f $1/$f && ! -L $1/$f && -s $1/$f ]] || die "$1/$f is missing or empty"
    done
    for f in cosmic-greeter-macos bin/cosmic-greeter undo; do
        [[ $(stat -c %a "$1/$f") == 755 ]] || die "$1/$f is not executable for all"
    done
    odd=$(find "$1" \( ! -user root -o ! -group root -o -perm /022 \))
    [[ -z $odd ]] || die "not only root can write to:" "$odd"
    [[ $(<"$1/greetd.toml") == "$(our_config)" ]] || die "$1/greetd.toml does not match $config"
    [[ $(<"$1/built-for") == "$version" ]] ||
        die "installed over cosmic-greeter $(<"$1/built-for"), but now it is $version. Build again and run: try"
    f=$(version_of "$stock")
    odd=$(version_of "$1/cosmic-greeter-macos")
    [[ $odd == "$f" ]] || die "the binary is version $odd, but the stock one is $f"
}

# In one step: the drop-in is there with all its text, or not at all.
write_drop_in() {
    mkdir -p "$1"
    printf '%s\n' "$drop_in" >"$1/$name.new"
    mv -fT "$1/$name.new" "$1/$name"
}

remove_drop_in() {
    rm -f "$1/$name" "$1/$name.new"
    [[ ! -d $1 ]] || rmdir --ignore-fail-on-non-empty "$1"
}

# True if systemd has loaded our drop-in $1, and only that.
loaded() {
    [[ $(systemctl show -p DropInPaths --value "$unit") == "$1" &&
        $(systemctl show -p ExecStart --value "$unit") == *" --config $dest/greetd.toml ;"* ]]
}

# shellcheck disable=SC2317 # called by the trap
cleanup() {
    rm -rf "$new"
    [[ -z $undo_dir ]] || { remove_drop_in "$undo_dir" && systemctl daemon-reload; } || true
}

try() {
    local binary=$1
    # First next to the old install, which stays as it is until everything is checked.
    rm -rf "$new"
    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    trap 'exit 129' HUP
    install -d -o root -g root -m 755 "$new" "$new/bin"
    install -o root -g root -m 755 "$binary" "$new/cosmic-greeter-macos"
    install -o root -g root -m 755 "$root/scripts/login/cosmic-greeter" "$new/bin/cosmic-greeter"
    install -o root -g root -m 755 "$root/scripts/login/undo" "$new/undo"
    our_config >"$new/greetd.toml"
    printf '%s\n' "$version" >"$new/built-for"
    check_files "$new"

    # Back to stock before the files change. If this stops halfway, the login screen is stock.
    remove_drop_in "$etc_dir"
    remove_drop_in "$run_dir"
    systemctl daemon-reload
    [[ -z $(systemctl show -p DropInPaths --value "$unit") ]] || die "systemd still uses the old drop-in"
    # The files must be on the disk before a drop-in that needs them, and the old drop-in gone.
    sync
    # What the old files did is no proof for the new ones, and no reason against them.
    rm -f "$mark" "$worked"
    rm -rf "$dest"
    mv -T "$new" "$dest"

    undo_dir=$run_dir
    write_drop_in "$run_dir"
    systemctl daemon-reload
    loaded "$run_dir/$name" || die "systemd did not load $run_dir/$name. The login screen is stock."
    undo_dir=
    cat <<MSG
Installed as a trial. Nothing has changed on the screen yet.

1. Save your work. The next step CLOSES ALL OPEN DESKTOP SESSIONS.
2. Start the new login screen:   sudo systemctl restart cosmic-greeter
3. Log in through it. If you like it, run:   sudo scripts/login.sh keep

If the stock one shows instead, this tells why:   journalctl -b -t cosmic-login
Without "keep", the login screen is stock again after a reboot.
To go back at once, also from a text console (Ctrl+Alt+F3):   sudo $dest/undo
MSG
}

keep() {
    [[ -f $run_dir/$name && $(<"$run_dir/$name") == "$drop_in" ]] ||
        die "there is no trial from this boot. Run first: sudo scripts/login.sh try"
    [[ -d $dest ]] || die "$dest is missing"
    [[ ! -e $mark ]] ||
        die "the new login screen is on the screen now, or its last start did not end with a login." \
            "Log in through it, then run: keep. If the stock one shows instead, run again: try"
    [[ -e $worked ]] ||
        die "nobody has logged in through the new login screen since the trial was installed." \
            "Start it (this closes all open desktop sessions): sudo systemctl restart cosmic-greeter" \
            "Log in through it, then run: keep"
    check_files "$dest"
    # With a drop-in in /etc too, an earlier "keep" was interrupted.
    loaded "$run_dir/$name" || loaded "$etc_dir/$name" || die "systemd has not loaded the trial. Run again: sudo scripts/login.sh try"

    sync
    write_drop_in "$etc_dir"
    sync
    remove_drop_in "$run_dir"
    systemctl daemon-reload
    loaded "$etc_dir/$name" || die "systemd did not load $etc_dir/$name. Go back with: sudo $dest/undo"
    cat <<MSG
The new login screen is permanent. After an update of cosmic-greeter, the stock one shows.
To go back (this closes all open desktop sessions):   sudo $dest/undo
MSG
}

case ${1-} in
    try) (($# <= 2)) || die "$usage" ;;
    keep) (($# == 1)) || die "$usage" ;;
    *) die "$usage" ;;
esac
((EUID == 0)) || die "run this with sudo"
binary=
if [[ $1 == try ]]; then
    binary=$(realpath -e -- "${2-$up/target/release/cosmic-greeter}") || die "the binary is missing. Run: just build"
    [[ -f $binary ]] || die "$binary is not a file"
fi
cd /
# Not two at the same time.
exec 9<"$root/scripts/login.sh"
flock -n 9 || die "scripts/login.sh is already running"
undo_dir=
version=
check_package
check_service
check_paths
if [[ $1 == try ]]; then try "$binary"; else keep; fi
