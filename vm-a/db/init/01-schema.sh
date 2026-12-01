#!/bin/sh
# Az adatbázis első indulásakor fut (docker-entrypoint-initdb.d).
# A "reader" szerep jelszava környezeti változóból jön, nem kerül a repóba.
set -e
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
     -v reader_pw="$READER_PASSWORD" <<'SQL'
CREATE TABLE notes (
    id          serial PRIMARY KEY,
    text        varchar(500) NOT NULL,
    source_ip   varchar(64),
    created_at  timestamptz NOT NULL DEFAULT now()
);
INSERT INTO notes (text, source_ip) VALUES ('Első bejegyzés – az adatbázis inicializálásakor', 'init');

-- csak olvasási jogú szerep a VM B-ről történő közvetlen adatbázis-eléréshez
CREATE ROLE reader LOGIN PASSWORD :'reader_pw';
GRANT CONNECT ON DATABASE itarch TO reader;
GRANT USAGE ON SCHEMA public TO reader;
GRANT SELECT ON notes TO reader;
SQL
