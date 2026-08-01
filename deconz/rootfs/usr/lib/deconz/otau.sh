#!/usr/bin/env bash
# shellcheck shell=bash
# ==============================================================================
# Shared helpers for the OTA firmware updaters
# ==============================================================================
readonly OTAU_DIR="/data/otau"
readonly OTAU_RETRY_SECONDS=18000
readonly OTAU_INTERVAL_SECONDS=259200

# ------------------------------------------------------------------------------
# Announces an OTA updater run and ensures the firmware folder exists.
#
# Arguments:
#   $1 Name of the vendor, used for logging
# ------------------------------------------------------------------------------
function otau::start() {
    mkdir -p "${OTAU_DIR}"
    bashio::log.info "Running the ${1} OTA updater..."
}

# ------------------------------------------------------------------------------
# Fetches the firmware index of a vendor and writes it to stdout.
#
# Arguments:
#   $1 URL of the firmware index
#
# Returns:
#   0 on success, 1 when the index could not be fetched.
# ------------------------------------------------------------------------------
function otau::fetch_index() {
    curl -sL "${1}"
}

# ------------------------------------------------------------------------------
# Checks if a firmware file has been downloaded before.
#
# Arguments:
#   $1 Name of the firmware file within the firmware folder
# ------------------------------------------------------------------------------
function otau::is_downloaded() {
    [ -e "${OTAU_DIR}/${1}" ]
}

# ------------------------------------------------------------------------------
# Downloads a firmware file.
#
# Arguments:
#   $1 URL of the firmware file
#   $2 Name of the firmware file within the firmware folder
# ------------------------------------------------------------------------------
function otau::download() {
    curl -s -L -o "${OTAU_DIR}/${2}" "${1}"
}

# ------------------------------------------------------------------------------
# Logs why the updater gave up and suspends it until the next attempt.
#
# Arguments:
#   $1 Reason to log
# ------------------------------------------------------------------------------
function otau::sleep_until_retry() {
    bashio::log.info "${1}"
    exec sleep "${OTAU_RETRY_SECONDS}"
}

# ------------------------------------------------------------------------------
# Suspends the updater until the next scheduled run.
# ------------------------------------------------------------------------------
function otau::sleep_until_next_run() {
    exec sleep "${OTAU_INTERVAL_SECONDS}"
}
