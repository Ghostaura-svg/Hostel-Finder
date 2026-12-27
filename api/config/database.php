<?php
declare(strict_types=1);

final class Database
{
    private static ?PDO $pdo = null;

    public static function pdo(): PDO
    {
        if (self::$pdo !== null) {
            return self::$pdo;
        }

        $db = Config::get('db');
        $host = (string)$db['host'];
        $opts = [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES   => false,
        ];
        $makeDsn = static fn(string $h): string => sprintf(
            'mysql:host=%s;port=%d;dbname=%s;charset=%s',
            $h,
            (int)$db['port'],
            $db['database'],
            $db['charset'] ?? 'utf8mb4'
        );

        try {
            self::$pdo = new PDO($makeDsn($host), $db['username'], $db['password'], $opts);
        } catch (PDOException $e) {
            if ($host !== 'localhost' && $host !== '127.0.0.1') {
                self::$pdo = new PDO($makeDsn('localhost'), $db['username'], $db['password'], $opts);
            } else {
                throw $e;
            }
        }

        self::$pdo->exec("SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci");
        self::$pdo->exec("SET time_zone = '+05:00'");
        return self::$pdo;
    }
}
