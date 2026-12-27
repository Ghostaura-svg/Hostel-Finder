<?php
declare(strict_types=1);

/**
 * Loads configuration from api/config/config.php and/or api/.env (environment variables).
 */
final class Config
{
    private static ?array $cache = null;

    public static function all(): array
    {
        if (self::$cache !== null) {
            return self::$cache;
        }

        // Load .env if present
        $envFile = dirname(__DIR__) . '/.env';
        if (is_file($envFile) && is_readable($envFile)) {
            $lines = file($envFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) ?: [];
            foreach ($lines as $line) {
                $line = trim($line);
                if ($line === '' || str_starts_with($line, '#') || !str_contains($line, '=')) {
                    continue;
                }
                [$k, $v] = explode('=', $line, 2);
                $k = trim($k);
                $v = trim($v, " \t\n\r\0\x0B\"'");
                if ($k !== '' && getenv($k) === false) {
                    putenv("$k=$v");
                    $_ENV[$k] = $v;
                }
            }
        }

        $fileCfg = [];
        $phpCfg = __DIR__ . '/config.php';
        if (is_file($phpCfg)) {
            $loaded = require $phpCfg;
            if (is_array($loaded)) {
                $fileCfg = $loaded;
            }
        }

        $dbCfg = $fileCfg['db'] ?? [];
        self::$cache = [
            'app_env'        => getenv('APP_ENV') ?: ($fileCfg['app_env'] ?? 'production'),
            'app_url'        => rtrim((string)(getenv('APP_URL') ?: ($fileCfg['app_url'] ?? '')), '/'),
            'admin_origin'   => getenv('ADMIN_ORIGIN') ?: ($fileCfg['admin_origin'] ?? 'https://hfadmin.makdeveloperspk.com'),
            'cors_origins'   => $fileCfg['cors_origins'] ?? ['*'],
            'token_ttl_days' => (int)(getenv('TOKEN_TTL_DAYS') ?: ($fileCfg['token_ttl_days'] ?? 30)),
            'db' => [
                'host'     => getenv('DB_HOST') ?: ($dbCfg['host'] ?? '127.0.0.1'),
                'port'     => (int)(getenv('DB_PORT') ?: ($dbCfg['port'] ?? 3306)),
                'database' => getenv('DB_DATABASE') ?: ($dbCfg['database'] ?? 'hostel_hunt'),
                'username' => getenv('DB_USERNAME') ?: ($dbCfg['username'] ?? 'root'),
                'password' => getenv('DB_PASSWORD') !== false ? (string)getenv('DB_PASSWORD') : ($dbCfg['password'] ?? ''),
                'charset'  => 'utf8mb4',
            ],
            'mail' => [
                'host'       => getenv('SMTP_HOST') ?: ($fileCfg['mail']['host'] ?? ''),
                'port'       => (int)(getenv('SMTP_PORT') ?: ($fileCfg['mail']['port'] ?? 465)),
                'encryption' => getenv('SMTP_ENCRYPTION') ?: ($fileCfg['mail']['encryption'] ?? 'ssl'),
                'username'   => getenv('SMTP_USER') ?: ($fileCfg['mail']['username'] ?? ''),
                'password'   => getenv('SMTP_PASS') !== false ? (string)getenv('SMTP_PASS') : ($fileCfg['mail']['password'] ?? ''),
                'from_email' => getenv('SMTP_FROM_EMAIL') ?: ($fileCfg['mail']['from_email'] ?? 'noreply@makdeveloperspk.com'),
                'from_name'  => getenv('SMTP_FROM_NAME') ?: ($fileCfg['mail']['from_name'] ?? 'Hostel Finder'),
            ],
        ];

        return self::$cache;
    }

    public static function get(string $key, mixed $default = null): mixed
    {
        $cfg = self::all();
        return $cfg[$key] ?? $default;
    }
}
