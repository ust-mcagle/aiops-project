#!/bin/bash
exec > >(tee /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1
set -eu
export DEBIAN_FRONTEND=noninteractive

echo "== installing packages"
apt-get update -y
apt-get -o DPkg::Lock::Timeout=300 install -y apache2 php libapache2-mod-php php-mysql mariadb-server curl

echo "== downloading app and data"
BASE="${repo_raw_base}"
rm -f /var/www/html/index.html
curl -fsSL -o /var/www/html/index.php "$BASE/app/index.php"
curl -fsSL -o /tmp/cheatsheets.csv "$BASE/data/cheatsheets.csv"

cat > /var/www/html/config.php <<'PHPEOF'
<?php
$DB_HOST = 'localhost';
$DB_READ_HOST = 'localhost';
$DB_USER = 'app';
$DB_PASS = '${db_password}';
$DB_NAME = 'shop';
PHPEOF

echo "== setting up database"
systemctl enable --now mariadb
mariadb -e "CREATE DATABASE IF NOT EXISTS shop CHARACTER SET utf8mb4;"
mariadb -e "CREATE USER IF NOT EXISTS 'app'@'localhost' IDENTIFIED BY '${db_password}';"
mariadb -e "GRANT ALL ON shop.* TO 'app'@'localhost';"
mariadb shop -e "CREATE TABLE cheatsheets (module VARCHAR(100), command VARCHAR(200), description TEXT, example TEXT) CHARACTER SET utf8mb4;"
mariadb -e "SET GLOBAL local_infile=1;"
mariadb --local-infile=1 shop -e "LOAD DATA LOCAL INFILE '/tmp/cheatsheets.csv' INTO TABLE cheatsheets CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '\"' ESCAPED BY '' LINES TERMINATED BY '\n' IGNORE 1 LINES;"

echo "== padding table so the database has real work to do"
for i in 1 2 3 4 5 6 7 8; do
  mariadb shop -e "INSERT INTO cheatsheets SELECT * FROM cheatsheets;"
done

systemctl restart apache2
echo "== user-data finished"
