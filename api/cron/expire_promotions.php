<?php
declare(strict_types=1);

/**
 * Optional Hostinger Cron Job (run hourly):
 *   php /home/uXXXXXXXXX/domains/hostelfinder.makdeveloperspk.com/public_html/cron/expire_promotions.php
 */
require_once dirname(__DIR__) . '/config/env.php';
require_once dirname(__DIR__) . '/config/database.php';
require_once dirname(__DIR__) . '/src/Helpers.php';

$pdo = Database::pdo();
Helpers::expirePromotions($pdo);
echo "Expired overdue promotions at " . date('Y-m-d H:i:s') . PHP_EOL;
