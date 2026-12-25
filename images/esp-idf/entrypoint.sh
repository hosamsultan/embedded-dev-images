#!/usr/bin/env bash
# Load the ESP-IDF environment (export.sh), then run the given command.
# Sourced (as idf-env.sh) from /etc/bash.bashrc it only loads the environment.
if [ -z "${IDF_ENV_LOADED:-}" ]; then
    # export.sh is chatty; show its output only if it fails.
    if out=$(. "${IDF_PATH:?IDF_PATH not set}/export.sh" 2>&1); then
        . "${IDF_PATH}/export.sh" >/dev/null 2>&1
        export IDF_ENV_LOADED=1
    else
        printf '%s\n' "$out" >&2
    fi
fi
# Executed (not sourced): run the command.
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    exec "$@"
fi
