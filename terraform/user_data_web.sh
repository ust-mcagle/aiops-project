#!/bin/bash
exec > >(tee /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1
set -eu
export DEBIAN_FRONTEND=noninteractive

apt-get update -y
apt-get install -y apache2 php libapache2-mod-php php-mysql mariadb-client curl

db() { mysql -h "${db_host}" -u app -p"${db_password}" "$@"; }

# Wait for the RDS primary, then load the data once.
until db -e "SELECT 1" shop; do sleep 10; done
curl -fsSL "${repo_raw_base}/data/cheatsheets.csv" -o /tmp/cheatsheets.csv
db shop -e "CREATE TABLE IF NOT EXISTS cheatsheets (module VARCHAR(100), command VARCHAR(200), description TEXT, example TEXT) CHARACTER SET utf8mb4;"
db --local-infile=1 shop -e "LOAD DATA LOCAL INFILE '/tmp/cheatsheets.csv' INTO TABLE cheatsheets FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '\"' ESCAPED BY '' LINES TERMINATED BY '\n' IGNORE 1 LINES;"
for i in 1 2 3 4 5 6 7 8; do
  db shop -e "INSERT INTO cheatsheets SELECT * FROM cheatsheets;"
done

rm -f /var/www/html/index.html
curl -fsSL "${repo_raw_base}/app/index.php" -o /var/www/html/index.php

cat > /var/www/html/config.php <<'PHP'
<?php
$DB_HOST = '${db_host}';
$DB_READ_HOST = '${db_read_host}';
$DB_USER = 'app';
$DB_PASS = '${db_password}';
$DB_NAME = 'shop';
PHP

systemctl restart apache2
echo "web ready"
