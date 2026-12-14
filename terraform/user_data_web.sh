#!/bin/bash
exec > >(tee /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1
set -eu
export DEBIAN_FRONTEND=noninteractive

apt-get update -y
apt-get install -y apache2 php libapache2-mod-php php-mysql curl

rm -f /var/www/html/index.html
curl -fsSL "${repo_raw_base}/app/index.php" -o /var/www/html/index.php

cat > /var/www/html/config.php <<'PHP'
<?php
$DB_HOST = '${db_host}';
$DB_READ_HOST = '${db_host}';
$DB_USER = 'app';
$DB_PASS = '${db_password}';
$DB_NAME = 'shop';
PHP

systemctl restart apache2
echo "web ready"
