#!/bin/sh
# Entry point of the static-generator container: create the static user and group, then run a command as that user.
#
# Usage: /entrypoint.sh [options] <command> [arguments...]
#
# Arguments:
#   command    The command to run
#   arguments  Passed on to the command
#
# Options:
#   -h, --help  Show this help and exit
#
# Environment:
#   STATIC_UID, STATIC_USER   ID and name of the user (default: 1000, appuser)
#   STATIC_GID, STATIC_GROUP  ID and name of the group (default: 100, appgroup)

# This file is copied into the image on its own, so it can't use utils.sh
case "$1" in
    -h|--help) awk 'NR == 1 && /^#!/ { next } !/^#/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
esac

# Create group if it doesn't exist
if ! getent group ${STATIC_GID:=100} >/dev/null 2>&1; then
    addgroup -g ${STATIC_GID} ${STATIC_GROUP:=appgroup}
fi

# Create user if it doesn't exist
if ! getent passwd ${STATIC_UID:=1000} >/dev/null 2>&1; then
    adduser -D -u ${STATIC_UID} -G ${STATIC_GROUP} ${STATIC_USER:=appuser}
fi

# Execute the command as the target user
exec su-exec ${STATIC_UID}:${STATIC_GID} "$@"
