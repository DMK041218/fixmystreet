#!/bin/bash
# Local development only; all application commands use the copied source.
set -euo pipefail
cd "$FMS_ROOT"

export PGPASSWORD="$POSTGRES_PASSWORD"
if ! psql -h "$FMS_DB_HOST" -U postgres postgres -tAc \
    "SELECT 1 FROM pg_roles WHERE rolname='fms'" | grep -q 1; then
    psql -v ON_ERROR_STOP=1 -h "$FMS_DB_HOST" -U postgres postgres \
        --set=fms_password="$FMS_DB_PASS" <<'SQL'
CREATE ROLE fms LOGIN CREATEDB PASSWORD :'fms_password';
SQL
fi
unset PGPASSWORD

printf '%s:*:*:fms:%s\n' "$FMS_DB_HOST" "$FMS_DB_PASS" > /home/fms/.pgpass
chown fms:fms /home/fms/.pgpass
chmod 600 /home/fms/.pgpass
if ! su -s /bin/bash fms -c \
    "psql -h '$FMS_DB_HOST' postgres -tAc \"SELECT 1 FROM pg_database WHERE datname='fixmystreet'\"" | grep -q 1; then
    su -s /bin/bash fms -c "createdb -h '$FMS_DB_HOST' --owner fms fixmystreet"
fi

mkdir -p ../cache ../upload ../logs ../data
chown fms:fms ../cache ../upload ../logs ../data
# Do not call script/update: it bootstraps Git submodules and CPAN online.
su -s /bin/bash fms -c 'cd "$FMS_ROOT"; bin/update-schema --commit'
su -s /bin/bash fms -c 'cd "$FMS_ROOT"; bin/update-all-reports'
if [ -n "${SUPERUSER_EMAIL:-}" ] && [ -n "${SUPERUSER_PASSWORD:-}" ]; then
    su -s /bin/bash fms -c \
        'cd "$FMS_ROOT"; bin/createsuperuser "$SUPERUSER_EMAIL" "$SUPERUSER_PASSWORD"'
fi
exec su -s /bin/bash fms -c \
    'cd "$FMS_ROOT"; exec script/server --listen :9000 --env deployment'
