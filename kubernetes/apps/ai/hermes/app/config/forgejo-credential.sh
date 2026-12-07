#!/bin/sh
set -eu

# Supply a password only; take the Forgejo username from the HTTPS remote URL.
[ "${1:-}" = get ] || exit 0
protocol= host= username=
while IFS= read -r line && [ -n "$line" ]; do
    case "$line" in
        protocol=*) protocol=${line#protocol=} ;;
        host=*) host=${line#host=} ;;
        username=*) username=${line#username=} ;;
    esac
done

[ "$protocol" = https ] && [ "$host" = git.franta.us ] && [ -n "$username" ] || exit 0
token=$(cat /mnt/secrets/forges/forgejo/git.franta.us)
[ -n "$token" ] || exit 1
printf 'password=%s\n' "$token"
