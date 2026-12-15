#!/bin/sh
set -eu
user=${1:?user required}
tmp=$(mktemp /etc/sudoers.d/tivvel.XXXXXX)
trap 'rm -f "$tmp"' EXIT
printf '%s ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1\n' "$user" > "$tmp"
chown root:wheel "$tmp"
chmod 0440 "$tmp"
visudo -cf "$tmp"
mv "$tmp" /etc/sudoers.d/tivvel
trap - EXIT
