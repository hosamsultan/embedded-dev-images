#!/usr/bin/env bash
# Load the ESP-IDF environment (export.sh), then run the given command.
# Sourced (as idf-env.sh) from /etc/bash.bashrc it only loads the environment.
if [ -z "${IDF_ENV_LOADED:-}" ]; then
    # export.sh is chatty: run it once, and show its output only if it fails.
    _idf_log=$(mktemp)
    if . "${IDF_PATH:?IDF_PATH not set}/export.sh" >"$_idf_log" 2>&1; then
        export IDF_ENV_LOADED=1
    else
        cat "$_idf_log" >&2
    fi
    rm -f "$_idf_log"
    unset _idf_log
fi
# Executed (not sourced): run the command.
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    exec "$@"
fi
