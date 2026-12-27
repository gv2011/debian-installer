#!/bin/bash
# The checks that run on the target system. Sent there by
# verify-installation.sh. Changes nothing.
# $1: expected host name, $2: expected keyboard layout,
# $3: expected hash of the root password, empty if there is none

expected_hostname=$1
expected_keyboard=$2
expected_hash=$3
failed=0

# check DESCRIPTION COMMAND: run COMMAND and print whether it succeeded
# eval: run a text as a command
# < /dev/null: the command must not read the rest of this script
check() {
    if eval "$2" < /dev/null > /dev/null 2>&1; then
        echo "ok      $1"
    else
        echo "FAILED  $1"
        failed=1
    fi
}

# installed PACKAGE: succeeds if the Debian package PACKAGE is installed
# dpkg-query --show: print information about a package
# --showformat='${db:Status-Status}': print only its state
installed() {
    [ "$(dpkg-query --show --showformat='${db:Status-Status}' "$1")" = installed ]
}

# . FILE: read variable assignments, here the description of the target OS
check "operating system is Debian 13 (trixie)" '. /etc/os-release && [ "$VERSION_CODENAME" = trixie ]'
check "host name is $expected_hostname" '[ "$(hostname)" = "$expected_hostname" ]'
# /sys/firmware/efi: exists only if the target system started in UEFI mode
check "started in UEFI mode" '[ -d /sys/firmware/efi ]'
# mountpoint --quiet DIRECTORY: succeeds if DIRECTORY is a separate partition
check "no separate partition for /home or /var" '! mountpoint --quiet /home && ! mountpoint --quiet /var'
check "openssh-server is installed" 'installed openssh-server'
check "ca-certificates is installed" 'installed ca-certificates'
check "unattended-upgrades is installed" 'installed unattended-upgrades'
# command -v NAME: succeeds if the program NAME exists
check "sudo is not installed" '! command -v sudo'
# systemctl is-enabled / is-active: does the service start at boot / run now
check "unattended-upgrades starts at boot" 'systemctl is-enabled unattended-upgrades'
check "unattended-upgrades is running" 'systemctl is-active unattended-upgrades'
# apt-config dump NAME: print an apt setting
# grep --quiet: only succeed or fail
check "automatic upgrades are switched on" 'apt-config dump APT::Periodic::Unattended-Upgrade | grep --quiet "\"1\""'
# date +%Z: print the name of the time zone
check "time zone is UTC" '[ "$(date +%Z)" = UTC ]'
check "language is en_US.UTF-8" 'grep --quiet "en_US.UTF-8" /etc/default/locale'
check "keyboard layout is $expected_keyboard" 'grep --quiet "XKBLAYOUT=\"$expected_keyboard\"" /etc/default/keyboard'
# awk -F: : split each line at ":"; field 3 is the user number
# 1000 to 59999: numbers of normal users
check "there is no normal user" '[ -z "$(awk -F: "\$3 >= 1000 && \$3 < 60000" /etc/passwd)" ]'
check "package sources include security updates" 'grep --quiet "^Suites: trixie-security" /etc/apt/sources.list.d/debian.sources'
# apt-config dump NAME: print an apt setting
check "automatic reboot at 03:00 is switched on" 'apt-config dump Unattended-Upgrade::Automatic-Reboot | grep --quiet "\"true\"" && apt-config dump Unattended-Upgrade::Automatic-Reboot-Time | grep --quiet "\"03:00\""'

# The cleanup deletes the installation logs. With them, expect the state before
# the cleanup, without them the state after it.
if [ -d /var/log/installer ]; then
    check "the setup script succeeded" 'grep --quiet "^SETUP SUCCEEDED" /var/log/installer/setup.log'
    # sshd -T: print the settings with which the SSH server works
    check "SSH allows root to log in with a password" 'sshd -T | grep --quiet "^permitrootlogin yes" && sshd -T | grep --quiet "^passwordauthentication yes"'
    if [ -n "$expected_hash" ]; then
        # grep --fixed-strings: take the text literally
        check "root has the password from installer.conf" 'grep --quiet --fixed-strings "root:$expected_hash:" /etc/shadow'
    fi
else
    echo "note    the cleanup has run, checking the state after the cleanup"
    check "SSH refuses passwords" 'sshd -T | grep --quiet "^passwordauthentication no" && sshd -T | grep --quiet "^kbdinteractiveauthentication no"'
    # '^root:[!*]': the root entry has no usable password
    check "root has no password" 'grep --quiet "^root:[!*]" /etc/shadow'
fi

exit $failed
