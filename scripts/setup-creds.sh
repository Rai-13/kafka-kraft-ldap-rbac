#!/usr/bin/env bash
# ── setup-creds.sh ──────────────────────────────────────────────────
# Creates the credential files required by the Confluent dub entrypoint
# Run: chmod +x setup-creds.sh && ./setup-creds.sh
# ────────────────────────────────────────────────────────────────────

set -euo pipefail

SECRETS_DIR="./certs/ssl"
PASSWORD="password123"

mkdir -p "${SECRETS_DIR}"

for BROKER in broker1 broker2 broker3; do
  echo -n "${PASSWORD}" > "${SECRETS_DIR}/${BROKER}_key_creds"
  echo -n "${PASSWORD}" > "${SECRETS_DIR}/${BROKER}_keystore_creds"
  echo -n "${PASSWORD}" > "${SECRETS_DIR}/${BROKER}_truststore_creds"
  echo "✓ Created creds for ${BROKER}"
done

echo -n "${PASSWORD}" > "${SECRETS_DIR}/schema-registry_key_creds"
echo -n "${PASSWORD}" > "${SECRETS_DIR}/schema-registry_keystore_creds"
echo -n "${PASSWORD}" > "${SECRETS_DIR}/schema-registry_truststore_creds"
echo "✓ Created creds for schema-registry"

echo ""
echo "All credential files created in ${SECRETS_DIR}/"
ls -la "${SECRETS_DIR}/"*_creds