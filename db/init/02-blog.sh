
#!/bin/bash

# Para el script si da error
set -e

# Creo la base de datos y el usuario de WordPress
mariadb -uroot -p"${MARIADB_ROOT_PASSWORD}" <<SQL

CREATE DATABASE IF NOT EXISTS \`${WP_DB_NAME}\`
    CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS '${WP_DB_USER}'@'%' IDENTIFIED BY '${WP_DB_PASS}';

GRANT ALL PRIVILEGES ON \`${WP_DB_NAME}\`.* TO '${WP_DB_USER}'@'%';

SQL
