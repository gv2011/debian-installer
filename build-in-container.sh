#!/bin/bash
# Builds out/installer.iso. Runs in a Debian container, started by build-image.sh.

# set: set options of this shell script
# -e: stop at the first command that fails
# -u: stop if an unset variable is used
# -o pipefail: a chain of commands fails if any of them fails
set -euo pipefail

# cd: change the current directory
# $0: path of this script
# dirname "$0": the directory that contains this script
cd "$(dirname "$0")"

# Download directory on the Debian server, holding the latest stable release; BASE_URL replaces it, for tests.
base=${BASE_URL:-https://cdimage.debian.org/debian-cd/current/amd64/iso-dvd}

[ -f installer.conf ] || { echo "ERROR: the file installer.conf is missing"; exit 1; }
HOSTNAME=debian KEYBOARD=us ROOT_PASSWORD_HASH='' SSH_PUBLIC_KEY=''
# source: read variable assignments from a file into this script
# tr: replace or delete characters
# --delete '\r': remove Windows line-ending characters
# < installer.conf: the file to read
source <(tr --delete '\r' < installer.conf)

# Each line: stop unless the value has the expected form.
# Key: type, space, at least 40 characters of encoded data.
[[ $SSH_PUBLIC_KEY =~ ^(ssh|ecdsa)-[^\ ]+\ [A-Za-z0-9+/=]{40,} ]] || { echo "ERROR: SSH_PUBLIC_KEY in installer.conf is not a public key"; exit 1; }
# Host name: small letters, digits, "-".
[[ $HOSTNAME =~ ^[a-z0-9-]+$ ]] || { echo "ERROR: HOSTNAME in installer.conf is invalid"; exit 1; }
# Keyboard: small letters.
[[ $KEYBOARD =~ ^[a-z]+$ ]] || { echo "ERROR: KEYBOARD in installer.conf is invalid"; exit 1; }
# Hash: empty, or "$method$data".
[[ -z $ROOT_PASSWORD_HASH || $ROOT_PASSWORD_HASH =~ ^\$[0-9a-z]+\$[A-Za-z0-9./=,\$]+$ ]] || { echo "ERROR: ROOT_PASSWORD_HASH in installer.conf is not a hash"; exit 1; }

# mktemp --directory: create a new, empty temporary directory
stage=$(mktemp --directory)
# trap ... EXIT: run the command when the script ends
# rm --recursive --force: delete the directory and its content without asking
trap 'rm --recursive --force "$stage"' EXIT

# command -v: succeeds if the named program is installed
if ! command -v xorriso >/dev/null || ! command -v curl >/dev/null || ! command -v openssl >/dev/null; then
  # apt-get update: fetch the current list of packages
  # --quiet: less output
  apt-get update --quiet
  # apt-get install: install packages
  # --yes: do not ask for confirmation
  # --quiet: less output
  # --no-install-recommends: only what is strictly needed
  # xorriso: reads and writes ISO images
  # curl: downloads files
  # ca-certificates: needed to check HTTPS servers
  # openssl: creates random data and password hashes
  apt-get install --yes --quiet --no-install-recommends xorriso curl ca-certificates openssl
fi

# mkdir: create directories
# --parents: no error if they exist already
# cache: for the downloaded image
# out: for the result
# log: for records of the builds
mkdir --parents cache out log

# curl: download the list of checksums
# --fail: fail if the server reports an error
# --silent: no progress display
# --show-error: still print error messages
# --location: follow redirections
# --output: file to write
curl --fail --silent --show-error --location --output cache/SHA256SUMS "$base/SHA256SUMS"

# grep: print the matching lines
# --extended-regexp: the pattern is an extended regular expression
# pattern: the line that ends with the name of the first disc of the Debian 13
#   DVD set. The other parts of this software expect Debian 13 (trixie).
line=$(grep --extended-regexp ' debian-13\.[0-9.]+-amd64-DVD-1\.iso$' cache/SHA256SUMS) ||
  { echo "ERROR: $base offers no Debian 13 DVD image"; exit 1; }
# The file name: what follows the last space of the line.
iso=${line##* }

# sha256sum: compare a file with its expected checksum
# --check: read checksum and file name from the input
# --status: print nothing, only succeed or fail
if ! (cd cache && echo "$line" | sha256sum --check --status 2>/dev/null); then
  echo "Downloading $iso"
  # curl: download the image
  # --fail: fail if the server reports an error
  # --location: follow redirections
  # --continue-at -: continue a partial download
  # --output: file to write
  curl --fail --location --continue-at - --output "cache/$iso" "$base/$iso"
  # sha256sum --check: stop if the download is damaged
  (cd cache && echo "$line" | sha256sum --check)
fi

# Fail now, not during the installation, if the image lacks something we rely on.
# xorriso: copy three files out of the image
# -osirrox on: allow copying from the image to the disk
# -indev: image to read
# -extract SOURCE DESTINATION: copy SOURCE of the image to DESTINATION
xorriso -osirrox on -indev "cache/$iso" \
  -extract /dists/trixie/main/binary-amd64/Packages.gz "$stage/Packages.gz" \
  -extract /install.amd/vmlinuz "$stage/vmlinuz" \
  -extract /install.amd/initrd.gz "$stage/initrd.gz"
for p in openssh-server ca-certificates grub-efi-amd64; do
  # zcat: print the content of a compressed file
  # grep --line-regexp: only a whole line counts as a match
  zcat "$stage/Packages.gz" | grep --line-regexp "Package: $p" >/dev/null || { echo "ERROR: the Debian DVD image does not contain the package $p"; exit 1; }
done
# rm --force: delete the three files again
rm --force "$stage"/Packages.gz "$stage"/vmlinuz "$stage"/initrd.gz

# "$stage/root" collects what is added to the image.
# mkdir --parents: create the directory and its parent directories
mkdir --parents "$stage/root/boot/grub"
# cp: copy
# --recursive: a directory with its content
# iso/installer: source
# "$stage/root/": destination
cp --recursive iso/installer "$stage/root/"

# Without a configured password, the hash of a random password is used, which
# nobody keeps. The cleanup removes it. Reason: the Debian installer documents
# no way to set up root as the only account without a password.
if [[ -z $ROOT_PASSWORD_HASH ]]; then
  # openssl rand: print random data
  # -base64 24: 24 random bytes, written as text
  # openssl passwd: compute a password hash
  # -6: method SHA-512, with a random addition ("salt")
  # -stdin: read the password from the input
  ROOT_PASSWORD_HASH=$(openssl rand -base64 24 | openssl passwd -6 -stdin)
fi
# date: print the current date and time
# --utc: in UTC
# --iso-8601=seconds: in the form 2026-12-27T16:00:00+00:00
# >>: add a line at the end of the file
echo "$(date --utc --iso-8601=seconds) $ROOT_PASSWORD_HASH" >> log/root-password-hash.log

# tr --delete '\r': remove Windows line-ending characters
# sed: replace text
# --expression "s|OLD|NEW|g": replace every OLD with NEW
tr --delete '\r' < iso/preseed.cfg |
  sed --expression "s|@HOSTNAME@|$HOSTNAME|g" \
      --expression "s|@KEYBOARD@|$KEYBOARD|g" \
      --expression "s|@ROOT_PASSWORD_HASH@|$ROOT_PASSWORD_HASH|g" > "$stage/root/preseed.cfg"

# md5sum: compute the checksum of a file
# cut: print a part of each line
# --delimiter=' ': parts are separated by spaces
# --fields=1: print the first part, the checksum
md5=$(md5sum "$stage/root/preseed.cfg" | cut --delimiter=' ' --fields=1)
# tr, sed: as above; put the checksum into the boot menu
tr --delete '\r' < iso/grub.cfg | sed "s|@PRESEED_MD5@|$md5|g" > "$stage/root/boot/grub/grub.cfg"
# printf '%s\n': write the value as one line
printf '%s\n' "$SSH_PUBLIC_KEY" > "$stage/root/installer/root-key.pub"
# sed --in-place: change the files themselves
# 's/\r$//': remove the Windows character at the end of each line
sed --in-place 's/\r$//' "$stage"/root/installer/*

rm --force out/installer.iso
# xorriso: write a new image
# -indev: image to read
# -outdev: image to write
# -boot_image any replay: keep the image bootable in the same way
# -overwrite on: files of the image may be replaced
# -map SOURCE DESTINATION: add the content of SOURCE at DESTINATION in the image
xorriso -indev "cache/$iso" -outdev out/installer.iso \
  -boot_image any replay -overwrite on -map "$stage/root" /
echo "Built out/installer.iso from $iso"
