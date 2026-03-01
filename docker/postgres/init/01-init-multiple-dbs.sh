#!/bin/sh
set -eu

echo "Initializing PostgreSQL roles and databases for n8n and Evolution API..."

psql \
  -v ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" \
  --dbname postgres \
  -v n8n_db_name="$N8N_DB_NAME" \
  -v n8n_db_user="$N8N_DB_USER" \
  -v n8n_db_password="$N8N_DB_PASSWORD" \
  -v evolution_db_name="$EVOLUTION_DB_NAME" \
  -v evolution_db_user="$EVOLUTION_DB_USER" \
  -v evolution_db_password="$EVOLUTION_DB_PASSWORD" <<-'EOSQL'
SELECT format('CREATE ROLE %I LOGIN PASSWORD %L', :'n8n_db_user', :'n8n_db_password')
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'n8n_db_user');
\gexec

SELECT format('CREATE DATABASE %I OWNER %I', :'n8n_db_name', :'n8n_db_user')
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = :'n8n_db_name');
\gexec

SELECT format('CREATE ROLE %I LOGIN PASSWORD %L', :'evolution_db_user', :'evolution_db_password')
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'evolution_db_user');
\gexec

SELECT format('CREATE DATABASE %I OWNER %I', :'evolution_db_name', :'evolution_db_user')
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = :'evolution_db_name');
\gexec
EOSQL

echo "PostgreSQL initialization finished."
