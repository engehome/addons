#!/usr/bin/env bash
# shellcheck shell=bash
# ==============================================================================
# Shared handling of service failures
# s6-overlay docs: https://github.com/just-containers/s6-overlay
# ==============================================================================

# ------------------------------------------------------------------------------
# Takes down the S6 supervision tree when a service fails.
#
# Arguments:
#   $1 Exit code of the service
# ------------------------------------------------------------------------------
function service::finish() {
    if [[ "${1}" -ne 0 ]] && [[ "${1}" -ne 256 ]]; then
        bashio::log.warning "Halt add-on"
        exec /run/s6/basedir/bin/halt
    fi

    bashio::log.info "Service restart after closing"
}
