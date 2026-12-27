#!/bin/bash
# Prints a new random password and its hash. Stores nothing. Runs in Git Bash.

# set: set options of this shell script
# -e: stop at the first command that fails
# -u: stop if an unset variable is used
# -o pipefail: a chain of commands fails if any of them fails
set -euo pipefail

# tr: filter the input
# --delete: remove characters
# --complement: ... all except the listed ones. These are on the same keys on
#   US and German keyboards; the look-alikes i, l, o, 0 and 1 are left out.
# /dev/urandom: endless source of random bytes
# head --bytes=20: take the first 20 characters
# || true: ignore that tr is stopped when head has enough
password=$(tr --delete --complement 'abcdefghjkmnpqrstuvwx23456789' < /dev/urandom | head --bytes=20 || true)

# printf '%s': pass the password on without a line end
# openssl passwd: compute a password hash
# -6: method SHA-512, with a random addition ("salt")
# -stdin: read the password from the input, not from the command line
hash=$(printf '%s' "$password" | openssl passwd -6 -stdin)

echo "Password: $password"
echo "ROOT_PASSWORD_HASH='$hash'"
