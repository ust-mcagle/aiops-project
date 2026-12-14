#!/bin/bash
exec > >(tee /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1
set -eu
export DEBIAN_FRONTEND=noninteractive

apt-get update -y
apt-get install -y mariadb-server curl

# Listen on the network. The security group only allows the web tier in.
cat > /etc/mysql/mariadb.conf.d/99-remote.cnf <<'CNF'
[mysqld]
bind-address = 0.0.0.0
CNF
systemctl restart mariadb

curl -fsSL "${repo_raw_base}/data/cheatsheets.csv" -o /tmp/cheatsheets.csv

mysql -e "SET GLOBAL local_infile=1;"
mysql -e "CREATE DATABASE IF NOT EXISTS shop CHARACTER SET utf8mb4;"
mysql -e "CREATE USER IF NOT EXISTS 'app'@'%' IDENTIFIED BY '${db_password}';"
mysql -e "GRANT ALL PRIVILEGES ON shop.* TO 'app'@'%'; FLUSH PRIVILEGES;"
mysql shop -e "CREATE TABLE IF NOT EXISTS cheatsheets (module VARCHAR(100), command VARCHAR(200), description TEXT, example TEXT) CHARACTER SET utf8mb4;"
mysql --local-infile=1 shop -e "LOAD DATA LOCAL INFILE '/tmp/cheatsheets.csv' INTO TABLE cheatsheets FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '\"' ESCAPED BY '' LINES TERMINATED BY '\n' IGNORE 1 LINES;"

# Double the table 8 times (about 290,000 rows) so the database is the bottleneck.
for i in 1 2 3 4 5 6 7 8; do
  mysql shop -e "INSERT INTO cheatsheets SELECT * FROM cheatsheets;"
done
echo "database ready"
