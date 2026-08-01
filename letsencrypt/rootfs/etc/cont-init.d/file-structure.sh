#!/usr/bin/with-contenv bashio
# shellcheck shell=bash
# ==============================================================================
# Init folder & structures
# ==============================================================================
# shellcheck disable=SC1091
# shellcheck source=letsencrypt/rootfs/usr/lib/letsencrypt/dns.sh
source /usr/lib/letsencrypt/dns.sh

mkdir -p /data/workdir
mkdir -p /data/letsencrypt

# Setup Let's encrypt config
dns::credentials.write

# ClouDNS
# Only a single non-empty auth option must be in /data/dnsapikey when using ClouDNS to avoid a certbot error
dns::credentials.append_if_set "dns_cloudns_auth_id" 'dns.cloudns_auth_id'
dns::credentials.append_if_set "dns_cloudns_sub_auth_id" 'dns.cloudns_sub_auth_id'
dns::credentials.append_if_set "dns_cloudns_sub_auth_user" 'dns.cloudns_sub_auth_user'

## Prepare TransIP RSA key
if bashio::config.exists 'dns.transip_api_key'; then
      TRANSIP_API_KEY=$(bashio::config 'dns.transip_api_key')
      echo "${TRANSIP_API_KEY}" | openssl rsa -out /data/transip-rsa.key
      chmod 600 /data/transip-rsa.key
fi

# TransIP global_key conditional write out to config
dns::credentials.append_if_set "dns_transip_global_key" 'dns.transip_global_key'

# Cleanup removed add-on options
for option in \
    'dns.cloudxns_api_key' \
    'dns.cloudxns_secret_key' \
    'keytype' \
    'dns.google_domains_access_token' \
    'dns.google_domains_zone' \
; do
    if bashio::config.exists "${option}"; then
        bashio::addon.option "${option}"
    fi
done
