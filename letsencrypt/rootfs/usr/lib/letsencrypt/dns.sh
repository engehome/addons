#!/usr/bin/env bash
# shellcheck shell=bash
# ==============================================================================
# Shared helpers for the certbot DNS plugins
# ==============================================================================
readonly DNS_CREDENTIALS="/data/dnsapikey"

# Mapping of certbot credential keys to add-on configuration options.
readonly DNS_CREDENTIAL_OPTIONS=(
    "aws_access_key_id:dns.aws_access_key_id"
    "aws_secret_access_key:dns.aws_secret_access_key"
    "dns_cloudns_auth_password:dns.cloudns_auth_password"
    "dns_desec_token:dns.desec_token"
    "dns_digitalocean_token:dns.digitalocean_token"
    "dns_directadmin_password:dns.directadmin_password"
    "dns_directadmin_url:dns.directadmin_url"
    "dns_directadmin_username:dns.directadmin_username"
    "dns_dnsimple_token:dns.dnsimple_token"
    "dns_dnsmadeeasy_api_key:dns.dnsmadeeasy_api_key"
    "dns_dnsmadeeasy_secret_key:dns.dnsmadeeasy_secret_key"
    "dns_domainoffensive_api_token:dns.domainoffensive_token"
    "dns_dreamhost_api_key:dns.dreamhost_api_key"
    "dns_dreamhost_baseurl:dns.dreamhost_baseurl"
    "dns_duckdns_token:dns.duckdns_token"
    "dns_dynu_auth_token:dns.dynu_auth_token"
    "dns_easydns_endpoint:dns.easydns_endpoint"
    "dns_easydns_userkey:dns.easydns_key"
    "dns_easydns_usertoken:dns.easydns_token"
    "dns_eurodns_apiKey:dns.eurodns_apiKey"
    "dns_eurodns_applicationId:dns.eurodns_applicationId"
    "dns_gehirn_api_secret:dns.gehirn_api_secret"
    "dns_gehirn_api_token:dns.gehirn_api_token"
    "dns_godaddy_key:dns.godaddy_key"
    "dns_godaddy_secret:dns.godaddy_secret"
    "dns_hetzner_api_token:dns.hetzner_api_token"
    "dns_hurricane_electric_pass:dns.he_pass"
    "dns_hurricane_electric_user:dns.he_user"
    "dns_infomaniak_token:dns.infomaniak_api_token"
    "dns_inwx_password:dns.inwx_password"
    "dns_inwx_shared_secret:dns.inwx_shared_secret"
    "dns_inwx_username:dns.inwx_username"
    "dns_ionos_endpoint:dns.ionos_endpoint"
    "dns_ionos_prefix:dns.ionos_prefix"
    "dns_ionos_secret:dns.ionos_secret"
    "dns_joker_domain:dns.joker_domain"
    "dns_joker_password:dns.joker_password"
    "dns_joker_username:dns.joker_username"
    "dns_linode_key:dns.linode_key"
    "dns_linode_version:dns.linode_version"
    "dns_loopia_password:dns.loopia_password"
    "dns_loopia_user:dns.loopia_user"
    "dns_luadns_email:dns.luadns_email"
    "dns_luadns_token:dns.luadns_token"
    "dns_mijn_host_api_key:dns.mijn_host_api_key"
    "dns_namecheap_api_key:dns.namecheap_api_key"
    "dns_namecheap_username:dns.namecheap_username"
    "dns_netcup_api_key:dns.netcup_api_key"
    "dns_netcup_api_password:dns.netcup_api_password"
    "dns_netcup_customer_id:dns.netcup_customer_id"
    "dns_njalla_token:dns.njalla_token"
    "dns_noris_token:dns.noris_token"
    "dns_nsone_api_key:dns.nsone_api_key"
    "dns_ovh_application_key:dns.ovh_application_key"
    "dns_ovh_application_secret:dns.ovh_application_secret"
    "dns_ovh_consumer_key:dns.ovh_consumer_key"
    "dns_ovh_endpoint:dns.ovh_endpoint"
    "dns_plesk_api_url:dns.plesk_api_url"
    "dns_plesk_password:dns.plesk_password"
    "dns_plesk_username:dns.plesk_username"
    "dns_porkbun_key:dns.porkbun_key"
    "dns_porkbun_secret:dns.porkbun_secret"
    "dns_rfc2136_algorithm:dns.rfc2136_algorithm"
    "dns_rfc2136_name:dns.rfc2136_name"
    "dns_rfc2136_port:dns.rfc2136_port"
    "dns_rfc2136_secret:dns.rfc2136_secret"
    "dns_rfc2136_server:dns.rfc2136_server"
    "dns_rfc2136_sign_query:dns.rfc2136_sign_query"
    "dns_sakuracloud_api_secret:dns.sakuracloud_api_secret"
    "dns_sakuracloud_api_token:dns.sakuracloud_api_token"
    "dns_simply_account_name:dns.simply_account_name"
    "dns_simply_api_key:dns.simply_api_key"
    "dns_transip_username:dns.transip_username"
    "dns_websupport_identifier:dns.websupport_identifier"
    "dns_websupport_secret_key:dns.websupport_secret_key"
)

# Credential entries that are not user configurable.
readonly DNS_CREDENTIAL_STATIC=(
    "dns_inwx_url:https://api.domrobot.com"
    "dns_transip_key_file:/data/transip-rsa.key"
)

# ------------------------------------------------------------------------------
# Writes the certbot credentials file from the add-on configuration.
# ------------------------------------------------------------------------------
function dns::credentials.write() {
    local entry
    local key
    local value

    : > "${DNS_CREDENTIALS}"
    chmod 600 "${DNS_CREDENTIALS}"

    for entry in "${DNS_CREDENTIAL_OPTIONS[@]}"; do
        key="${entry%%:*}"
        value="$(bashio::config "${entry#*:}")"
        echo "${key} = ${value}" >> "${DNS_CREDENTIALS}"
    done

    for entry in "${DNS_CREDENTIAL_STATIC[@]}"; do
        echo "${entry%%:*} = ${entry#*:}" >> "${DNS_CREDENTIALS}"
    done
}

# ------------------------------------------------------------------------------
# Appends a configuration option to the certbot credentials file.
#
# Arguments:
#   $1 Certbot credentials key
#   $2 Add-on configuration option
# ------------------------------------------------------------------------------
function dns::credentials.append() {
    local key=${1}
    local option=${2}

    echo "${key} = $(bashio::config "${option}")" >> "${DNS_CREDENTIALS}"
}

# ------------------------------------------------------------------------------
# Appends a configuration option to the certbot credentials file, but only
# when it has been set.
#
# Arguments:
#   $1 Certbot credentials key
#   $2 Add-on configuration option
# ------------------------------------------------------------------------------
function dns::credentials.append_if_set() {
    local key=${1}
    local option=${2}

    bashio::config.exists "${option}" || return 0
    echo "${key} = $(bashio::config "${option}")" >> "${DNS_CREDENTIALS}"
}

# Add-on configuration options that need a value, per DNS provider. Providers
# listed here take the standard certbot credentials arguments, unless the
# add-on handles them explicitly.
declare -A DNS_REQUIRED_OPTIONS=(
    ['dns-azure']='dns.azure_config'
    ['dns-cloudflare']=''
    ['dns-cloudns']='dns.cloudns_auth_password'
    ['dns-desec']='dns.desec_token'
    ['dns-digitalocean']='dns.digitalocean_token'
    ['dns-directadmin']='dns.directadmin_url dns.directadmin_username dns.directadmin_password'
    ['dns-domainoffensive']='dns.domainoffensive_token'
    ['dns-dreamhost']='dns.dreamhost_baseurl dns.dreamhost_api_key'
    ['dns-duckdns']='dns.duckdns_token'
    ['dns-dynu']='dns.dynu_auth_token'
    ['dns-easydns']='dns.easydns_key dns.easydns_token dns.easydns_endpoint'
    ['dns-eurodns']='dns.eurodns_applicationId dns.eurodns_apiKey'
    ['dns-gandi']=''
    ['dns-godaddy']='dns.godaddy_secret dns.godaddy_key'
    ['dns-google']='dns.google_creds'
    ['dns-he']='dns.he_user dns.he_pass'
    ['dns-hetzner']='dns.hetzner_api_token'
    ['dns-infomaniak']='dns.infomaniak_api_token'
    ['dns-inwx']='dns.inwx_username dns.inwx_password dns.inwx_shared_secret'
    ['dns-ionos']='dns.ionos_prefix dns.ionos_secret dns.ionos_endpoint'
    ['dns-joker']='dns.joker_username dns.joker_password'
    ['dns-loopia']='dns.loopia_user dns.loopia_password'
    ['dns-mijn-host']='dns.mijn_host_api_key'
    ['dns-namecheap']='dns.namecheap_username dns.namecheap_api_key'
    ['dns-netcup']='dns.netcup_customer_id dns.netcup_api_key dns.netcup_api_password'
    ['dns-njalla']='dns.njalla_token'
    ['dns-noris']='dns.noris_token'
    ['dns-plesk']='dns.plesk_username dns.plesk_password dns.plesk_api_url'
    ['dns-porkbun']='dns.porkbun_key dns.porkbun_secret'
    ['dns-rfc2136']=''
    ['dns-route53']='dns.aws_access_key_id dns.aws_secret_access_key'
    ['dns-simply']='dns.simply_account_name dns.simply_api_key'
    ['dns-transip']='dns.transip_username dns.transip_api_key'
    ['dns-websupport']='dns.websupport_identifier dns.websupport_secret_key'
)

# ------------------------------------------------------------------------------
# Requires the configuration options of a known DNS provider to have a value.
#
# Arguments:
#   $1 Certbot DNS plugin name
#
# Returns:
#   0 when the provider is known, 1 otherwise.
# ------------------------------------------------------------------------------
function dns::config.require_provider_options() {
    local provider=${1}
    local option

    if ! [[ -v "DNS_REQUIRED_OPTIONS[${provider}]" ]]; then
        return 1
    fi

    for option in ${DNS_REQUIRED_OPTIONS[${provider}]}; do
        bashio::config.require "${option}"
    done
}

# ------------------------------------------------------------------------------
# Raises the DNS propagation time for providers that need more time.
#
# Arguments:
#   $1 Minimum propagation time in seconds
#   $2 Reason to log
# ------------------------------------------------------------------------------
function dns::propagation.minimum() {
    local minimum=${1}
    local reason=${2}

    if (( PROPAGATION_SECONDS < minimum )); then
        bashio::log.info \
            "Increasing DNS propagation limit to at least ${minimum} seconds: ${reason}"
        PROPAGATION_SECONDS=${minimum}
    fi
}

# ------------------------------------------------------------------------------
# Appends the certbot arguments shared by all credentials based DNS plugins.
#
# Arguments:
#   $1 Certbot plugin name
#   $2 Selector, either "authenticator" (default) or "plugin", to pick between
#      "--authenticator <plugin>" and the "--<plugin>" shorthand
#   $3 Whether to pass the propagation time, either "true" (default) or "false"
# ------------------------------------------------------------------------------
function dns::acme.credentials_args() {
    local plugin=${1}
    local selector=${2:-authenticator}
    local propagation=${3:-true}

    if [ "${selector}" == "plugin" ]; then
        ACME_ARGUMENTS+=("--${plugin}")
    else
        ACME_ARGUMENTS+=("--authenticator" "${plugin}")
    fi

    ACME_ARGUMENTS+=("--${plugin}-credentials" "${DNS_CREDENTIALS}")

    if [ "${propagation}" == "true" ]; then
        ACME_ARGUMENTS+=("--${plugin}-propagation-seconds" "${PROPAGATION_SECONDS}")
    fi
}

# ------------------------------------------------------------------------------
# Copies a credentials file provided by the user in /share into /data.
#
# Arguments:
#   $1 Name of the file in /share
#   $2 Target path in /data
#   $3 Human readable name of the provider, used for logging
# ------------------------------------------------------------------------------
function dns::credentials.copy_from_share() {
    local name=${1}
    local target=${2}
    local provider=${3}

    if ! [ -f "/share/${name}" ]; then
        bashio::log.error \
            "${provider} credentials file '${name}' not found in /share directory"
        exit 1
    fi

    cp -f "/share/${name}" "${target}"
    chmod 600 "${target}"
}
