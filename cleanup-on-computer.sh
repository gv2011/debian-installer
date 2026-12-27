#!/bin/bash
# The cleanup steps that run on the installed computer. Sent there by
# cleanup-installation.sh.

# set -e: stop at the first command that fails
set -e
# systemctl reload: let the SSH server read its settings again
systemctl reload ssh
# usermod --password '!': remove the password of root; "!" matches no password
usermod --password '!' root
# rm --recursive --force: delete, including directories, without asking
# installer logs, part 2 and the link that would start part 2
rm --recursive --force /var/log/installer \
    /usr/local/sbin/installer-part2.sh \
    /etc/systemd/system/installer-part2.service \
    /etc/systemd/system/multi-user.target.wants/installer-part2.service
# systemctl daemon-reload: read the service descriptions again
systemctl daemon-reload
