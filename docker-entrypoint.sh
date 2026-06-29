#!/usr/bin/env bash
set -e

ADMIN_USERNAME="${SUPERSET_ADMIN_USERNAME:-admin}"
ADMIN_FIRSTNAME="${SUPERSET_ADMIN_FIRSTNAME:-Admin}"
ADMIN_LASTNAME="${SUPERSET_ADMIN_LASTNAME:-User}"
ADMIN_EMAIL="${SUPERSET_ADMIN_EMAIL:-admin@example.com}"
ADMIN_PASSWORD="${SUPERSET_ADMIN_PASSWORD:-admin}"

echo "Running Superset DB migrations..."
superset db upgrade

echo "Creating Superset admin user if it does not already exist..."
superset fab create-admin \
  --username "$ADMIN_USERNAME" \
  --firstname "$ADMIN_FIRSTNAME" \
  --lastname "$ADMIN_LASTNAME" \
  --email "$ADMIN_EMAIL" \
  --password "$ADMIN_PASSWORD" || echo "Admin user may already exist, continuing..."

echo "Initializing Superset..."
superset init

echo "Starting Superset..."
exec superset run -h 0.0.0.0 -p 8088
