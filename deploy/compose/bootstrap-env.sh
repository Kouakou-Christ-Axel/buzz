#!/usr/bin/env bash
# Generate deploy/compose/.env from .env.vmi.example with fresh random secrets.
#
#   ./bootstrap-env.sh <owner-pubkey-hex>
#
# Run it ON THE SERVER so secrets never leave it. Refuses to overwrite an
# existing .env (secrets must stay stable across restarts). Prints no secret.
set -euo pipefail
umask 077

cd "$(dirname "${BASH_SOURCE[0]}")"

owner="${1:-}"
if [[ ! "$owner" =~ ^[0-9a-f]{64}$ ]]; then
  echo "usage: $0 <owner-pubkey-hex>   (64 lowercase hex chars, your Nostr public key)" >&2
  exit 1
fi
if [[ -e .env ]]; then
  echo ".env already exists; refusing to overwrite (move it away first if you really want new secrets)." >&2
  exit 1
fi
command -v openssl >/dev/null || { echo "openssl is required" >&2; exit 1; }

cp .env.vmi.example .env

set_kv() { # set_kv KEY VALUE  (values are hex/alnum, safe for sed)
  sed -i "s|^$1=.*|$1=$2|" .env
}

set_kv RELAY_OWNER_PUBKEY "$owner"
set_kv BUZZ_RELAY_PRIVATE_KEY "$(openssl rand -hex 32)"
set_kv BUZZ_GIT_HOOK_HMAC_SECRET "$(openssl rand -hex 32)"
set_kv POSTGRES_PASSWORD "$(openssl rand -hex 24)"
set_kv REDIS_PASSWORD "$(openssl rand -hex 24)"
set_kv BUZZ_S3_ACCESS_KEY "$(openssl rand -hex 10)"
set_kv BUZZ_S3_SECRET_KEY "$(openssl rand -hex 20)"

if grep -v '^[[:space:]]*#' .env | grep -q CHANGE_ME; then
  echo "bug: placeholders left in .env" >&2
  rm -f .env
  exit 1
fi
chmod 600 .env
echo ".env created (mode 600). Back it up somewhere safe: BUZZ_RELAY_PRIVATE_KEY must never change."
