<?php
/**
 * Copy this file to api/config/config.php (or create api/.env) on Hostinger.
 * Never commit real credentials to git.
 */
return [
    'app_env'        => 'production', // local | staging | production
    'app_url'        => 'https://hostelfinder.makdeveloperspk.com',
    'admin_origin'   => 'https://hfadmin.makdeveloperspk.com',
    'cors_origins'   => ['https://hfadmin.makdeveloperspk.com'],
    'token_ttl_days' => 30,
    'db' => [
        'host'     => '127.0.0.1',
        'port'     => 3306,
        'database' => 'uXXXXXXXXX_hostelhunt',
        'username' => 'uXXXXXXXXX_hhuser',
        'password' => 'REPLACE_WITH_STRONG_DB_PASSWORD',
        'charset'  => 'utf8mb4',
    ],
];
