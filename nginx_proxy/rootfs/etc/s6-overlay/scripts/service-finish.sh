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
#   $1 Name of the service
#   $2 Exit code of the service
#   $3 Signal that stopped the service
# ------------------------------------------------------------------------------
function service::finish() {
    local service=${1}
    local exit_code_service=${2}
    local exit_code_signal=${3}
    local exit_code_container

    exit_code_container=$(</run/s6-linux-init-container-results/exitcode)

    bashio::log.info \
        "Service ${service} exited with code ${exit_code_service}" \
        "(by signal ${exit_code_signal})"

    if [[ "${exit_code_service}" -eq 256 ]]; then
        if [[ "${exit_code_container}" -eq 0 ]]; then
            echo $((128 + exit_code_signal)) > /run/s6-linux-init-container-results/exitcode
        fi
        [[ "${exit_code_signal}" -eq 15 ]] && exec /run/s6/basedir/bin/halt
    elif [[ "${exit_code_service}" -ne 0 ]]; then
        if [[ "${exit_code_container}" -eq 0 ]]; then
            echo "${exit_code_service}" > /run/s6-linux-init-container-results/exitcode
        fi
        exec /run/s6/basedir/bin/halt
    fi
}
