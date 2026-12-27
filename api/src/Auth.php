<?php
declare(strict_types=1);

final class Auth
{
    public static function issueToken(PDO $pdo, int $userId, string $deviceLabel = 'app'): string
    {
        $raw = bin2hex(random_bytes(32));
        $hash = hash('sha256', $raw);
        $ttl = max(1, (int)Config::get('token_ttl_days', 30));

        $stmt = $pdo->prepare(
            'INSERT INTO auth_tokens (user_id, token_hash, device_label, expires_at) VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL ? DAY))'
        );
        $stmt->execute([$userId, $hash, $deviceLabel, $ttl]);
        return $raw;
    }

    public static function revokeCurrentToken(PDO $pdo): void
    {
        $raw = Request::bearerToken();
        if ($raw) {
            $hash = hash('sha256', $raw);
            $pdo->prepare('UPDATE auth_tokens SET revoked_at = NOW() WHERE token_hash = ?')->execute([$hash]);
        }
    }

    public static function revokeAllForUser(PDO $pdo, int $userId): void
    {
        $pdo->prepare('UPDATE auth_tokens SET revoked_at = NOW() WHERE user_id = ? AND revoked_at IS NULL')
            ->execute([$userId]);
    }

    public static function user(PDO $pdo): ?array
    {
        // 1. Bearer token auth (Flutter app + API clients)
        $raw = Request::bearerToken();
        if ($raw !== null) {
            $hash = hash('sha256', $raw);
            $stmt = $pdo->prepare(
                'SELECT u.* FROM auth_tokens t
                 INNER JOIN users u ON u.id = t.user_id
                 WHERE t.token_hash = ? AND t.revoked_at IS NULL AND t.expires_at > NOW() AND u.deleted_at IS NULL
                 LIMIT 1'
            );
            $stmt->execute([$hash]);
            $user = $stmt->fetch();
            if ($user) {
                if ((int)$user['is_suspended'] === 1) {
                    Response::error('Your account has been suspended. Please contact Hostel Finder support.', 403);
                }
                $pdo->prepare('UPDATE auth_tokens SET last_used_at = NOW() WHERE token_hash = ?')->execute([$hash]);
                return $user;
            }
            return null;
        }

        // 2. PHP Session auth (Admin web dashboard cookie session)
        if (session_status() === PHP_SESSION_ACTIVE && !empty($_SESSION['hh_admin_id'])) {
            $stmt = $pdo->prepare('SELECT * FROM users WHERE id = ? AND role = "admin" AND deleted_at IS NULL LIMIT 1');
            $stmt->execute([(int)$_SESSION['hh_admin_id']]);
            $admin = $stmt->fetch();
            if ($admin && (int)$admin['is_suspended'] === 0) {
                return $admin;
            }
        }

        return null;
    }

    public static function requireUser(PDO $pdo, ?array $roles = null): array
    {
        $user = self::user($pdo);
        if (!$user) {
            Response::error('Sign in required to access this resource.', 401);
        }
        if ($roles !== null && !in_array($user['role'], $roles, true)) {
            Response::error('You do not have permission to perform this action.', 403);
        }
        return $user;
    }
}
