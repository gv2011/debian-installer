#!/bin/bash
# Temporary test, the part that runs on the target system. Copied there and
# started by try-on-installed-system.sh.

# set -euo pipefail: stop at the first failure or unset variable
set -euo pipefail
# Never ask questions while installing packages
export DEBIAN_FRONTEND=noninteractive
# sed --in-place 's/\r$//': remove Windows line endings, as the image build does
sed --in-place 's/\r$//' /cdrom/installer/*

# Fetch the package file that the stick would carry
cp /cdrom/installer/debian.sources /etc/apt/sources.list.d/
apt-get update --error-on=any
# apt-get purge: remove the package and its settings
apt-get purge --yes unattended-upgrades
mkdir -p /cdrom/extra
# cd: change the current folder
# apt-get download: put the package file into the current folder
cd /cdrom/extra
apt-get download unattended-upgrades
cd /root
# Store "no", as the Debian installer does
echo "unattended-upgrades unattended-upgrades/enable_auto_updates boolean false" | debconf-set-selections

# Imitate the installer: /target holds the files of the target OS, here "/" itself,
# and in-target runs a program in it
ln --symbolic --no-dereference --force / /target
printf '#!/bin/sh\nexec "$@"\n' > /usr/local/bin/in-target
chmod 755 /usr/local/bin/in-target
# Keep the SSH key that is in use
cp /root/.ssh/authorized_keys /cdrom/installer/root-key.pub

sh /cdrom/installer/late.sh

# Remove the imitation and the copied files, this script included
rm /target /usr/local/bin/in-target /root/try-steps-on-target.sh
rm --recursive /cdrom/installer /cdrom/extra
