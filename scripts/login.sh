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
files=(cosmic-greeter-macos bin/cosmic-greeter greetd.toml built-for id sums check undo)
stock=/usr/bin/cosmic-greeter
unit=cosmic-greeter.service
unit_file=/usr/lib/systemd/system/$unit
config=/etc/greetd/cosmic-greeter.toml
etc_dir=/etc/systemd/system/$unit.d
run_dir=/run/systemd/system/$unit.d
name=cosmic-login.conf
display_manager=/etc/systemd/system/display-manager.service
# See scripts/login/cosmic-greeter. The id of the install and .started or .worked follow.
marks=/run/cosmic-greeter/cosmic-login
stock_exec="ExecStart=greetd --config $config"
stock_command='command = "cosmic-greeter-start"'
# shellcheck disable=SC2016 # $PATH is for the shell that greetd starts
our_command='command = '\''env PATH="/opt/cosmic-login/bin:$PATH" cosmic-greeter-start'\'''
drop_in="# From cosmic-lockscreen, scripts/login.sh. Undo: sudo $dest/undo
# Starts our login screen only if \"check\" says ok. With any problem in $dest, it runs the
# start command of the packaged service, as it is there now. If that cannot be used, the one we know.
[Service]
ExecStart=
ExecStart=/bin/sh -c 'unset PWD line; \\
  why=\$\$($dest/check 2>&1) && [ \"\$\$why\" = ok ] && exec greetd --config $dest/greetd.toml; \\
  (logger -t cosmic-login \"stock login screen: \$\${why:-check said nothing}\" &); \\
  while IFS=\" =\" read key value; do [ \"\$\$key\" != ExecStart ] || line=\$\${value#[-:+!]}; done <$unit_file; \\
  (set -f; eval \"set -- \$\$line\"; [ -x \"\$\$(command -v \"\$\$1\")\" ]) >/dev/null 2>&1 || line=\"greetd --config $config\"; \\
  set -f; eval \"exec \$\$line\"'
# The name in the journal, which would be sh.
SyslogIdentifier=greetd"

there() { [[ -e $1 || -L $1 ]]; }

# A real directory of root that nobody else can write to.
root_dir() {
    [[ -d $1 && ! -L $1 && -z $(find "$1" -maxdepth 0 \( ! -user root -o -perm /022 \)) ]] ||
        die "$1 is not a plain directory that only root can write to"
}

our_config() { sed "s|^command = .*|$our_command|" "$config"; }

# Prints the version line of program $1, with its commit.
# Runs it as the user of the login screen, so missing libraries and permissions show.
version_of() {
    local out
    out=$(env -i PATH="$PATH" timeout 20 runuser -u cosmic-greeter -- setpriv --pdeathsig TERM "$1" --version) ||
        die "$1 does not run as the user cosmic-greeter"
    [[ $out =~ ^cosmic-greeter\ [0-9][0-9.]*( |$) ]] || die "$1 does not tell its version"
    printf '%s\n' "$out"
}

# Sets $version, or stops if the package is not the one the patches are for.
check_package() {
    local installed changed
    read_pin
    installed=$(dpkg-query -W -f '${db:Status-Status} ${Version}' cosmic-greeter 2>/dev/null) ||
        die "the version of the package cosmic-greeter is unknown"
    [[ $installed == "installed "?* ]] || die "the package cosmic-greeter is not fully installed"
    version=${installed#installed }
    [[ $version == *"~${pin:0:7}" ]] ||
        die "the package cosmic-greeter is $version, but the patches are for commit ${pin:0:7}"
    # Reports files that are not as packaged. Settings files (c) may differ; the config is checked below.
    changed=$(dpkg --verify cosmic-greeter) || die "dpkg --verify does not work"
    changed=$(grep -v '^[^ ]* c ' <<<"$changed") || true
    [[ -z $changed ]] || die "files of the package cosmic-greeter were changed:" "$changed"
}

check_service() {
    local d f prop
    [[ -d /run/systemd/system ]] || die "systemd is not running"
    [[ $(readlink -f "$display_manager") == "$unit_file" ]] ||
        die "cosmic-greeter is not the login screen in use: $display_manager does not lead to $unit_file"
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
    local f odd stock_line
    for f in "${files[@]}"; do
        [[ -f $1/$f && ! -L $1/$f && -s $1/$f ]] || die "$1/$f is missing or empty"
    done
    for f in cosmic-greeter-macos bin/cosmic-greeter check undo; do
        [[ $(stat -c %a "$1/$f") == 755 ]] || die "$1/$f is not executable for all"
    done
    odd=$(find "$1" \( ! -user root -o ! -group root -o -perm /022 \))
    [[ -z $odd ]] || die "not only root can write to:" "$odd"
    [[ $(<"$1/greetd.toml") == "$(our_config)" ]] || die "$1/greetd.toml does not match $config"
    [[ $(<"$1/built-for") == "$version" ]] ||
        die "installed over cosmic-greeter $(<"$1/built-for"), but now it is $version. Build again and run: try"
    # As the service will do it.
    odd=$("$1/check" 2>&1) || odd="it fails: $odd"
    [[ $odd == ok ]] || die "$1/check does not say ok:" "$odd"
    stock_line=$(version_of "$stock")
    binary_line=$(version_of "$1/cosmic-greeter-macos")
    # The second word is the version. The commits differ.
    [[ $(cut -d ' ' -f 2 <<<"$binary_line") == "$(cut -d ' ' -f 2 <<<"$stock_line")" ]] ||
        die "the binary is '$binary_line', but the stock one is '$stock_line'"
}

# In one step: the drop-in is there with all its text, or not at all.
write_drop_in() {
    mkdir -p "$1"
    # noclobber: only into a new file, never into one that is there or that a link leads to.
    rm -f "$1/$name.new"
    (set -o noclobber && printf '%s\n' "$drop_in" >"$1/$name.new")
    mv -fT "$1/$name.new" "$1/$name"
}

remove_drop_in() {
    rm -f "$1/$name" "$1/$name.new"
    [[ ! -d $1 ]] || rmdir --ignore-fail-on-non-empty "$1"
}

# True if systemd has loaded our drop-in $1, and only that.
loaded() {
    [[ $(systemctl show -p DropInPaths --value "$unit") == "$1" &&
        $(systemctl show -p ExecStart --value "$unit") == *"$dest/check "*" --config $dest/greetd.toml; "* ]]
}

# shellcheck disable=SC2317 # called by the trap
cleanup() {
    trap '' INT TERM HUP
    [[ -z $made_new ]] || rm -rf "$new"
    [[ -n $undo_dir ]] || return 0
    remove_drop_in "$undo_dir" || true
    if systemctl daemon-reload && ! there "$undo_dir/$name"; then
        [[ $undo_dir != "$etc_dir" ]] || echo "The new login screen was not made permanent." >&2
    elif [[ $undo_dir == "$etc_dir" ]]; then
        echo "THE NEW LOGIN SCREEN MAY BE PERMANENT: going back to the trial failed." \
            "Run the undo (this closes all open desktop sessions): sudo $dest/undo" >&2
    fi
}

try() {
    local binary=$1 f h='[0123456789abcdef]'
    # First next to the old install, which stays as it is until everything is checked.
    rm -rf "$new"
    made_new=1
    install -d -o root -g root -m 755 "$new" "$new/bin"
    install -o root -g root -m 755 "$binary" "$new/cosmic-greeter-macos"
    install -o root -g root -m 755 "$root/scripts/login/cosmic-greeter" "$new/bin/cosmic-greeter"
    install -o root -g root -m 755 "$root/scripts/login/check" "$new/check"
    install -o root -g root -m 755 "$root/scripts/login/undo" "$new/undo"
    our_config >"$new/greetd.toml"
    printf '%s\n' "$version" >"$new/built-for"
    cat /proc/sys/kernel/random/uuid >"$new/id"
    # For "check": the files that must stay as they are now. The binary is not in it, to start fast.
    (cd "$new" && sha256sum "$config" greetd.toml bin/cosmic-greeter built-for id check undo >sums)
    check_files "$new"

    # Back to stock before the files change. If this stops halfway, the login screen is stock.
    remove_drop_in "$etc_dir"
    remove_drop_in "$run_dir"
    systemctl daemon-reload
    [[ -z $(systemctl show -p DropInPaths --value "$unit") ]] || die "systemd still uses the old drop-in"
    # The files must be on the disk before a drop-in that needs them, and the old drop-in gone.
    sync
    # They are about old installs. An old login screen that still runs can only make marks with its own id.
    # Only names with an id in them are ours, and never a directory. The new id is not among them.
    h=$h$h$h$h
    # shellcheck disable=SC2231 # $h is a pattern
    for f in "$marks".$h$h-$h-$h-$h-$h$h$h.{started,worked}; do
        [[ -d $f && ! -L $f ]] || rm -f "$f"
    done
    rm -rf "$dest"
    mv -T "$new" "$dest"

    undo_dir=$run_dir
    write_drop_in "$run_dir"
    systemctl daemon-reload
    loaded "$run_dir/$name" || die "systemd did not load $run_dir/$name. The login screen is stock."
    undo_dir=
    cat <<MSG
Installed as a trial: $binary_line
Nothing has changed on the screen yet. Go on with the part "Trial" of INSTALL.md, step 2. In short:

1. Everybody saves their work and logs out. The next step CLOSES ALL OPEN DESKTOP SESSIONS.
2. On the text console (Ctrl+Alt+F3), start the new login screen:   sudo systemctl restart cosmic-greeter
3. Test it and log in through it. Then test the undo ("Test the undo once"), and do the trial again.
4. Only after that, to make it permanent:   sudo scripts/login.sh keep

To go back at any time, also from the text console:   sudo $dest/undo
Without "keep", the login screen is stock again after a reboot.
If the stock one shows instead, this tells why:   sudo journalctl -b -t cosmic-login
MSG
}

has_drop_in() { [[ -f $1/$name && $(<"$1/$name") == "$drop_in" ]]; }

# Stops unless someone has logged in through this install, and no start after that ended badly.
check_marks() {
    ! there "$mark.started" ||
        die "the new login screen is on the screen now, or its last start did not end with a login." \
            "Log in through it, then run: keep. If the stock one shows instead, run again: try"
    [[ -f $mark.worked && ! -L $mark.worked ]] ||
        die "nobody has logged in through the new login screen since the trial was installed." \
            "Start it (this closes all open desktop sessions): sudo systemctl restart cosmic-greeter" \
            "Log in through it, then run: keep"
}

keep() {
    local mark
    if has_drop_in "$etc_dir" && ! there "$run_dir/$name"; then
        check_files "$dest"
        loaded "$etc_dir/$name" || die "systemd has not loaded $etc_dir/$name. Run again: sudo scripts/login.sh try"
        mark=$marks.$(<"$dest/id").started
        ! there "$mark" || [[ -f $mark && ! -L $mark && $(wc -l <"$mark") -lt 2 ]] ||
            die "the new login screen is permanent, but its last two starts did not end with a login." \
                "The stock one shows until a reboot. This tells more: sudo journalctl -b -t cosmic-login"
        echo "The new login screen is already permanent."
        return
    fi
    has_drop_in "$run_dir" || die "there is no trial from this boot. Run first: sudo scripts/login.sh try"
    check_files "$dest"
    mark=$marks.$(<"$dest/id")
    check_marks
    # With a drop-in in /etc too, an earlier "keep" was interrupted.
    loaded "$run_dir/$name" || loaded "$etc_dir/$name" || die "systemd has not loaded the trial. Run again: sudo scripts/login.sh try"

    sync
    # The one in /run stays until the end: if this fails, the trial goes on.
    undo_dir=$etc_dir
    write_drop_in "$etc_dir"
    sync
    systemctl daemon-reload
    loaded "$etc_dir/$name" || die "systemd did not load $etc_dir/$name"
    # "undo" does not wait for ever, so the files may be gone. And the login screen may have started again.
    check_files "$dest"
    check_marks
    undo_dir=
    remove_drop_in "$run_dir" || true
    ! there "$run_dir/$name" ||
        die "the new login screen IS permanent. Only the file of the trial could not be removed: $run_dir/$name" \
            "This needs no action: a reboot removes it."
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
# Not two at the same time, from any copy of this repository. "undo" uses the same lock.
exec 9>/run/cosmic-login.lock
flock -n 9 || die "another try, keep or undo is running"
made_new=
undo_dir=
version=
binary_line=
check_package
check_service
check_paths
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
if [[ $1 == try ]]; then try "$binary"; else keep; fi
