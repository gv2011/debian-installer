#!/bin/sh
# Runs in the installer after the target OS is installed, before the reboot.
# set -e: stop at the first command that fails
set -e

install_key() {
    # /target: where the installer sees the files of the target OS
    # mkdir -p: create the directory, no error if it exists
    mkdir -p /target/root/.ssh
    cp /cdrom/installer/root-key.pub /target/root/.ssh/authorized_keys
    # chmod: set permissions
    # 700: only the owner may read, write and enter the directory
    # 600: only the owner may read and write the file
    chmod 700 /target/root/.ssh
    chmod 600 /target/root/.ssh/authorized_keys
}

# Until the cleanup, root may also log in over SSH with its password.
configure_ssh() {
    printf 'PermitRootLogin yes\n' > /target/etc/ssh/sshd_config.d/00-installer.conf
}

install_key
configure_ssh
