<?php
declare(strict_types=1);

final class Helpers
{
    public static function normalizePhone(string $v): string
    {
        return preg_replace('/[\s\-]+/', '', trim($v)) ?? '';
    }

    public static function isValidPhone(string $v): bool
    {
        return (bool)preg_match('/^03\d{9}$/', self::normalizePhone($v));
    }

    public static function isValidEmail(string $v): bool
    {
        return (bool)filter_var(trim($v), FILTER_VALIDATE_EMAIL);
    }

    public static function normalizeCnic(string $v): string
    {
        $digits = preg_replace('/\D+/', '', trim($v)) ?? '';
        if (strlen($digits) === 13) {
            return substr($digits, 0, 5) . '-' . substr($digits, 5, 7) . '-' . substr($digits, 12, 1);
        }
        return $digits;
    }

    public static function isValidCnic(string $v): bool
    {
        $digits = preg_replace('/\D+/', '', trim($v)) ?? '';
        return (bool)preg_match('/^\d{13}$/', $digits);
    }

    public static function maskCnic(?string $v): string
    {
        if (!$v) {
            return '';
        }
        $digits = preg_replace('/\D+/', '', $v) ?? '';
        if (strlen($digits) !== 13) {
            return '';
        }
        return '*****-*****' . substr($digits, 10, 2) . '-' . substr($digits, 12, 1);
    }

    public static function ensureOwnerAndRoomSchema(PDO $pdo): void
    {
        static $checked = false;
        if ($checked) {
            return;
        }
        $checked = true;
        try {
            $uCols = array_column($pdo->query('DESCRIBE users')->fetchAll(), 'Field');
            if (!in_array('cnic', $uCols, true)) {
                $pdo->exec('ALTER TABLE users ADD COLUMN cnic VARCHAR(20) NULL AFTER phone, ADD UNIQUE KEY uq_users_cnic (cnic)');
            }
            if (!in_array('cnic_front_path', $uCols, true)) {
                $pdo->exec('ALTER TABLE users ADD COLUMN cnic_front_path VARCHAR(255) NULL AFTER cnic');
            }
            if (!in_array('cnic_back_path', $uCols, true)) {
                $pdo->exec('ALTER TABLE users ADD COLUMN cnic_back_path VARCHAR(255) NULL AFTER cnic_front_path');
            }
            if (!in_array('cnic_uploaded_at', $uCols, true)) {
                $pdo->exec('ALTER TABLE users ADD COLUMN cnic_uploaded_at DATETIME NULL AFTER cnic_back_path');
            }
            $addedVerifCol = false;
            if (!in_array('owner_verification_status', $uCols, true)) {
                $pdo->exec("ALTER TABLE users ADD COLUMN owner_verification_status ENUM('not_verified','pending','verified','rejected') NOT NULL DEFAULT 'not_verified' AFTER is_verified");
                $addedVerifCol = true;
            }
            if (!in_array('owner_verification_note', $uCols, true)) {
                $pdo->exec('ALTER TABLE users ADD COLUMN owner_verification_note VARCHAR(255) NULL AFTER owner_verification_status');
            }
            if (!in_array('owner_verified_at', $uCols, true)) {
                $pdo->exec('ALTER TABLE users ADD COLUMN owner_verified_at DATETIME NULL AFTER owner_verification_note');
            }
            if ($addedVerifCol) {
                // Preserve existing owners who were already verified or already have hostel listings
                $pdo->exec(
                    "UPDATE users u
                     LEFT JOIN (SELECT DISTINCT owner_id FROM hostels WHERE deleted_at IS NULL) h ON h.owner_id = u.id
                     SET u.owner_verification_status = 'verified',
                         u.is_verified = 1,
                         u.owner_verified_at = COALESCE(u.owner_verified_at, u.created_at),
                         u.email_verified_at = COALESCE(u.email_verified_at, u.created_at)
                     WHERE u.role = 'owner' AND (u.is_verified = 1 OR h.owner_id IS NOT NULL)"
                );
            }

            $pdo->exec(
                "CREATE TABLE IF NOT EXISTS email_otps (
                    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
                    email VARCHAR(190) NOT NULL,
                    purpose ENUM('owner_register','email_verify') NOT NULL DEFAULT 'owner_register',
                    code_hash CHAR(64) NOT NULL,
                    payload_json MEDIUMTEXT NULL,
                    attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
                    resend_count TINYINT UNSIGNED NOT NULL DEFAULT 0,
                    last_sent_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    expires_at DATETIME NOT NULL,
                    used_at DATETIME NULL,
                    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    PRIMARY KEY (id),
                    KEY idx_email_otps_lookup (email, purpose, used_at, expires_at)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
            );

            $pdo->exec(
                "CREATE TABLE IF NOT EXISTS hostel_room_configs (
                    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
                    hostel_id BIGINT UNSIGNED NOT NULL,
                    accommodation_type ENUM('single','double','shared','dorm') NOT NULL,
                    total_rooms INT UNSIGNED NOT NULL DEFAULT 0,
                    available_rooms INT UNSIGNED NOT NULL DEFAULT 0,
                    total_beds INT UNSIGNED NOT NULL DEFAULT 0,
                    available_beds INT UNSIGNED NOT NULL DEFAULT 0,
                    beds_per_room INT UNSIGNED NULL,
                    monthly_rent INT UNSIGNED NOT NULL,
                    facilities_json JSON NULL,
                    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                    PRIMARY KEY (id),
                    UNIQUE KEY uq_hostel_accom_type (hostel_id, accommodation_type),
                    KEY idx_hrc_type_rent (accommodation_type, monthly_rent),
                    CONSTRAINT fk_hrc_hostel FOREIGN KEY (hostel_id) REFERENCES hostels (id) ON DELETE CASCADE
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
            );

            // Safely widen ENUMs on existing installs so Double & Dormitory rooms can be stored independently
            $hrcType = $pdo->query("SHOW COLUMNS FROM hostel_room_configs LIKE 'accommodation_type'")->fetch();
            if ($hrcType && !str_contains((string)($hrcType['Type'] ?? ''), 'double')) {
                $pdo->exec("ALTER TABLE hostel_room_configs MODIFY accommodation_type ENUM('single','double','shared','dorm') NOT NULL");
            }

            $aCols = array_column($pdo->query('DESCRIBE applications')->fetchAll(), 'Field');
            if (!in_array('accommodation_type', $aCols, true)) {
                $pdo->exec("ALTER TABLE applications ADD COLUMN accommodation_type ENUM('single','double','shared','dorm') NULL AFTER hostel_id");
            } else {
                $appType = $pdo->query("SHOW COLUMNS FROM applications LIKE 'accommodation_type'")->fetch();
                if ($appType && !str_contains((string)($appType['Type'] ?? ''), 'double')) {
                    $pdo->exec("ALTER TABLE applications MODIFY accommodation_type ENUM('single','double','shared','dorm') NULL");
                }
            }

            // Safely add GPS coordinates and private document review fields on hostels
            $hCols = array_column($pdo->query('DESCRIBE hostels')->fetchAll(), 'Field');
            if (!in_array('latitude', $hCols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN latitude DOUBLE NULL AFTER address');
            }
            if (!in_array('longitude', $hCols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN longitude DOUBLE NULL AFTER latitude');
            }
            if (!in_array('document_path', $hCols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN document_path VARCHAR(255) NULL AFTER is_verified');
            }
            if (!in_array('document_mime', $hCols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN document_mime VARCHAR(100) NULL AFTER document_path');
            }
            if (!in_array('document_status', $hCols, true)) {
                $pdo->exec("ALTER TABLE hostels ADD COLUMN document_status ENUM('none','pending','approved','rejected') NOT NULL DEFAULT 'none' AFTER document_mime");
            }
            if (!in_array('document_note', $hCols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN document_note VARCHAR(255) NULL AFTER document_status');
            }
            if (!in_array('document_uploaded_at', $hCols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN document_uploaded_at DATETIME NULL AFTER document_note');
            }
            if (!in_array('document_reviewed_at', $hCols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN document_reviewed_at DATETIME NULL AFTER document_uploaded_at');
            }
            if (!in_array('document_reviewed_by', $hCols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN document_reviewed_by BIGINT UNSIGNED NULL AFTER document_reviewed_at');
            }

            // Seed coordinates for existing hostels missing lat/lng so Search Nearby works out of the box
            $missing = $pdo->query(
                "SELECT h.id, h.area, c.name AS city_name
                 FROM hostels h
                 INNER JOIN cities c ON c.id = h.city_id
                 WHERE h.latitude IS NULL OR h.longitude IS NULL"
            )->fetchAll();
            if (!empty($missing)) {
                $upd = $pdo->prepare('UPDATE hostels SET latitude = ?, longitude = ? WHERE id = ?');
                foreach ($missing as $m) {
                    [$lat, $lng] = self::defaultCoordsForCityArea((string)$m['city_name'], (string)$m['area']);
                    $upd->execute([$lat, $lng, (int)$m['id']]);
                }
            }
        } catch (Throwable) {
            // Ignore concurrent schema creation
        }
    }

    /** Approximate coordinates for known Pakistani cities & campus/student areas. */
    public static function defaultCoordsForCityArea(string $city, string $area): array
    {
        $a = strtolower(trim($area));
        $areaMap = [
            'g-11'            => [33.6686, 72.9993],
            'g-13'            => [33.6494, 72.9598],
            'f-10'            => [33.6946, 73.0124],
            'johar town'      => [31.4697, 74.2728],
            'gulberg'         => [31.5102, 74.3441],
            'township'        => [31.4545, 74.3095],
            'bosan road'      => [30.2512, 71.4841],
            'multan cantt'    => [30.1941, 71.4437],
            'clifton'         => [24.8138, 67.0300],
            'gulshan-e-iqbal' => [24.9200, 67.0933],
            'd ground'        => [31.4095, 73.1120],
            'madina town'     => [31.4192, 73.1190],
        ];
        foreach ($areaMap as $needle => $coords) {
            if (str_contains($a, $needle)) {
                return $coords;
            }
        }
        return match (strtolower(trim($city))) {
            'islamabad'  => [33.6844, 73.0479],
            'lahore'     => [31.5204, 74.3587],
            'multan'     => [30.1575, 71.5249],
            'karachi'    => [24.8607, 67.0011],
            'faisalabad' => [31.4504, 73.1350],
            default      => [33.6844, 73.0479],
        };
    }

    public static function fetchRoomConfigsMap(PDO $pdo, array $hostelIds): array
    {
        if (empty($hostelIds)) {
            return [];
        }
        self::ensureOwnerAndRoomSchema($pdo);
        $in = implode(',', array_fill(0, count($hostelIds), '?'));
        $stmt = $pdo->prepare("SELECT * FROM hostel_room_configs WHERE hostel_id IN ($in) ORDER BY accommodation_type ASC");
        $stmt->execute($hostelIds);
        $map = [];
        foreach ($stmt->fetchAll() as $r) {
            $hid = (int)$r['hostel_id'];
            $type = (string)$r['accommodation_type'];
            $facs = [];
            if (!empty($r['facilities_json'])) {
                $decoded = json_decode((string)$r['facilities_json'], true);
                if (is_array($decoded)) {
                    $facs = array_values(array_filter(array_map('strval', $decoded)));
                }
            }
            $totalRooms = (int)$r['total_rooms'];
            $availRooms = (int)$r['available_rooms'];
            $totalBeds = (int)$r['total_beds'];
            $availBeds = (int)$r['available_beds'];
            $map[$hid][$type] = [
                'accommodation_type' => $type,
                'total_rooms'        => $totalRooms,
                'available_rooms'    => $availRooms,
                'occupied_rooms'     => max(0, $totalRooms - $availRooms),
                'total_beds'         => $totalBeds,
                'available_beds'     => $availBeds,
                'occupied_beds'      => max(0, $totalBeds - $availBeds),
                'beds_per_room'      => $r['beds_per_room'] !== null ? (int)$r['beds_per_room'] : null,
                'monthly_rent'       => (int)$r['monthly_rent'],
                'facilities'         => $facs,
            ];
        }
        return $map;
    }

    public static function buildRoomSummary(array $hostelRow, array $configsForHostel, array $legacyFacilities): array
    {
        $single = $configsForHostel['single'] ?? null;
        $double = $configsForHostel['double'] ?? null;
        $shared = $configsForHostel['shared'] ?? null;
        $dorm   = $configsForHostel['dorm'] ?? null;

        // Backward-compatible fallback for legacy hostels created before multi-room support
        if ($single === null && $double === null && $shared === null && $dorm === null) {
            $legacyCode = (string)($hostelRow['room_type'] ?? 'double');
            $total = (int)($hostelRow['total_beds'] ?? 0);
            $avail = (int)($hostelRow['available_beds'] ?? 0);
            $price = (int)($hostelRow['price_per_month'] ?? 0);
            if ($legacyCode === 'single') {
                $single = [
                    'accommodation_type' => 'single',
                    'total_rooms'        => $total,
                    'available_rooms'    => $avail,
                    'occupied_rooms'     => max(0, $total - $avail),
                    'total_beds'         => $total,
                    'available_beds'     => $avail,
                    'occupied_beds'      => max(0, $total - $avail),
                    'beds_per_room'      => 1,
                    'monthly_rent'       => $price,
                    'facilities'         => $legacyFacilities,
                ];
            } elseif ($legacyCode === 'dorm') {
                $dorm = [
                    'accommodation_type' => 'dorm',
                    'total_rooms'        => 0,
                    'available_rooms'    => 0,
                    'occupied_rooms'     => 0,
                    'total_beds'         => $total,
                    'available_beds'     => $avail,
                    'occupied_beds'      => max(0, $total - $avail),
                    'beds_per_room'      => null,
                    'monthly_rent'       => $price,
                    'facilities'         => $legacyFacilities,
                ];
            } else {
                $shared = [
                    'accommodation_type' => 'shared',
                    'total_rooms'        => 0,
                    'available_rooms'    => 0,
                    'occupied_rooms'     => 0,
                    'total_beds'         => $total,
                    'available_beds'     => $avail,
                    'occupied_beds'      => max(0, $total - $avail),
                    'beds_per_room'      => null,
                    'monthly_rent'       => $price,
                    'facilities'         => $legacyFacilities,
                ];
            }
        }

        $types = [];
        $labels = [];
        if ($single !== null) { $types[] = 'single'; $labels[] = 'Single'; }
        if ($double !== null) { $types[] = 'double'; $labels[] = 'Double'; }
        if ($shared !== null) { $types[] = 'shared'; $labels[] = 'Shared'; }
        if ($dorm !== null)   { $types[] = 'dorm';   $labels[] = 'Dormitory'; }

        $label = empty($labels) ? 'Shared' : implode(' & ', array_slice($labels, 0, 2)) . (count($labels) > 2 ? ' +' . (count($labels) - 2) : '');

        return [
            'room_types'   => $types,
            'room_type'    => $label,
            'single_room'  => $single,
            'double_room'  => $double,
            'shared_room'  => $shared,
            'dorm_room'    => $dorm,
        ];
    }

    public static function ownerVerificationStatus(array $u): string
    {
        if (($u['role'] ?? '') !== 'owner') {
            return (int)($u['is_verified'] ?? 0) === 1 ? 'verified' : 'not_verified';
        }
        $st = (string)($u['owner_verification_status'] ?? '');
        if ($st === 'verified' || (int)($u['is_verified'] ?? 0) === 1) {
            return 'verified';
        }
        if (in_array($st, ['pending', 'rejected', 'not_verified'], true)) {
            return $st;
        }
        return 'not_verified';
    }

    public static function imageUrl(?string $path): string
    {
        if (!$path) {
            return Request::baseUrl() . '/uploads/hostels/hostel_01.jpg';
        }
        if (str_starts_with($path, 'http://') || str_starts_with($path, 'https://')) {
            return $path;
        }
        return Request::baseUrl() . '/' . ltrim($path, '/');
    }

    public static function ensureContactTrackingSchema(PDO $pdo): void
    {
        static $checked = false;
        if ($checked) {
            return;
        }
        $checked = true;
        try {
            $cols = array_column($pdo->query('DESCRIBE hostels')->fetchAll(), 'Field');
            if (!in_array('call_clicks', $cols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN call_clicks INT UNSIGNED NOT NULL DEFAULT 0 AFTER views_count');
            }
            if (!in_array('contact_clicks', $cols, true)) {
                $pdo->exec('ALTER TABLE hostels ADD COLUMN contact_clicks INT UNSIGNED NOT NULL DEFAULT 0 AFTER call_clicks');
            }
            $pdo->exec(
                "CREATE TABLE IF NOT EXISTS hostel_contact_events (
                    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
                    hostel_id BIGINT UNSIGNED NOT NULL,
                    user_id BIGINT UNSIGNED NULL,
                    channel ENUM('call','sms','chat') NOT NULL DEFAULT 'call',
                    source ENUM('app','web') NOT NULL DEFAULT 'app',
                    ip_address VARCHAR(45) NULL,
                    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                    PRIMARY KEY (id),
                    KEY idx_contact_hostel_date (hostel_id, created_at),
                    KEY idx_contact_channel (channel, created_at),
                    CONSTRAINT fk_contact_hostel FOREIGN KEY (hostel_id) REFERENCES hostels (id) ON DELETE CASCADE,
                    CONSTRAINT fk_contact_user   FOREIGN KEY (user_id)   REFERENCES users (id)   ON DELETE SET NULL
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
            );
        } catch (Throwable) {
            // Ignore concurrent schema creation
        }
    }

    public static function ensurePasswordResetTokenColumn(PDO $pdo): void
    {
        static $checked = false;
        if ($checked) {
            return;
        }
        $checked = true;
        try {
            $cols = array_column($pdo->query('DESCRIBE password_resets')->fetchAll(), 'Field');
            if (!in_array('token_hash', $cols, true)) {
                $pdo->exec('ALTER TABLE password_resets ADD COLUMN token_hash CHAR(64) NULL AFTER code_hash, ADD KEY idx_password_resets_token (token_hash)');
            }
        } catch (Throwable) {
            // Ignore if already added concurrently
        }
    }

    public static function apkFilePath(): ?string
    {
        $apiRoot = dirname(__DIR__); // .../public_html (or .../api)
        $candidates = [
            dirname($apiRoot) . '/releases/Hostel-Finder.apk',
            $apiRoot . '/downloads/Hostel-Finder.apk',
        ];
        foreach ($candidates as $path) {
            if (is_file($path) && is_readable($path) && (filesize($path) ?: 0) > 0) {
                return $path;
            }
        }
        return null;
    }

    public static function streamApkDownload(string $filePath): never
    {
        $size = (int)filesize($filePath);
        while (ob_get_level() > 0) {
            ob_end_clean();
        }
        header('Content-Type: application/vnd.android.package-archive');
        header('Content-Disposition: attachment; filename="Hostel-Finder.apk"');
        header('Accept-Ranges: bytes');
        header('Cache-Control: public, max-age=3600');
        header('X-Content-Type-Options: nosniff');

        $start = 0;
        $end = $size - 1;
        $rangeHeader = $_SERVER['HTTP_RANGE'] ?? '';
        if ($rangeHeader !== '' && preg_match('/bytes=(\d*)-(\d*)/i', $rangeHeader, $m)) {
            if ($m[1] !== '') {
                $start = (int)$m[1];
            }
            if ($m[2] !== '') {
                $end = (int)$m[2];
            }
            if ($start > $end || $start >= $size) {
                http_response_code(416);
                header("Content-Range: bytes */{$size}");
                exit;
            }
            $end = min($end, $size - 1);
            http_response_code(206);
            header("Content-Range: bytes {$start}-{$end}/{$size}");
        } else {
            http_response_code(200);
        }

        $length = $end - $start + 1;
        header('Content-Length: ' . $length);

        if (strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'HEAD') {
            exit;
        }

        $fp = fopen($filePath, 'rb');
        if ($fp === false) {
            http_response_code(500);
            exit;
        }
        if ($start > 0) {
            fseek($fp, $start);
        }
        $remaining = $length;
        while ($remaining > 0 && !feof($fp)) {
            $chunk = fread($fp, (int)min(65536, $remaining));
            if ($chunk === false || $chunk === '') {
                break;
            }
            echo $chunk;
            $remaining -= strlen($chunk);
            flush();
        }
        fclose($fp);
        exit;
    }

    public static function settings(PDO $pdo): array
    {
        $rows = $pdo->query('SELECT `key`, `value` FROM settings')->fetchAll();
        $out = [
            'commission_fee'        => 3000,
            'verification_price'    => 2500,
            'promotion_price'       => 1500,
            'promotion_days'        => 7,
            'promotion_price_30d'   => 4500,
            'promotion_days_30d'    => 30,
            'auto_approve_listings' => false,
            'maintenance_mode'      => false,
            'banner_message'        => '',
        ];
        foreach ($rows as $r) {
            $k = $r['key'];
            $v = $r['value'];
            if (in_array($k, ['commission_fee', 'verification_price', 'promotion_price', 'promotion_days', 'promotion_price_30d', 'promotion_days_30d'], true)) {
                $out[$k] = (int)$v;
            } elseif (in_array($k, ['auto_approve_listings', 'maintenance_mode'], true)) {
                $out[$k] = ($v === '1' || $v === 'true');
            } else {
                $out[$k] = (string)$v;
            }
        }
        return $out;
    }

    public static function expirePromotions(PDO $pdo): void
    {
        $pdo->exec("UPDATE promotions SET status = 'expired' WHERE status = 'active' AND ends_at <= NOW()");
        $pdo->exec("UPDATE hostels SET promoted_until = NULL WHERE promoted_until IS NOT NULL AND promoted_until <= NOW()");
    }

    public static function rateLimit(PDO $pdo, string $action, int $maxHits, int $windowSeconds): void
    {
        $key = $action . ':' . Request::ip();
        $stmt = $pdo->prepare('SELECT hits, window_start FROM rate_limits WHERE bucket_key = ?');
        $stmt->execute([$key]);
        $row = $stmt->fetch();

        $now = new DateTimeImmutable();
        if (!$row) {
            $pdo->prepare('INSERT INTO rate_limits (bucket_key, hits, window_start) VALUES (?, 1, NOW())')
                ->execute([$key]);
            return;
        }

        $start = new DateTimeImmutable($row['window_start']);
        if (($now->getTimestamp() - $start->getTimestamp()) > $windowSeconds) {
            $pdo->prepare('UPDATE rate_limits SET hits = 1, window_start = NOW() WHERE bucket_key = ?')
                ->execute([$key]);
            return;
        }

        if ((int)$row['hits'] >= $maxHits) {
            Response::error('Too many requests. Please wait a moment and try again.', 429);
        }

        $pdo->prepare('UPDATE rate_limits SET hits = hits + 1 WHERE bucket_key = ?')
            ->execute([$key]);
    }

    public static function audit(PDO $pdo, ?int $adminId, string $icon, string $action, string $entityType, ?int $entityId, string $summary, array $detail = []): void
    {
        $stmt = $pdo->prepare(
            'INSERT INTO audit_logs (admin_id, icon, action, entity_type, entity_id, summary, detail) VALUES (?, ?, ?, ?, ?, ?, ?)'
        );
        $stmt->execute([
            $adminId,
            $icon,
            $action,
            $entityType,
            $entityId,
            $summary,
            empty($detail) ? null : json_encode($detail, JSON_UNESCAPED_UNICODE),
        ]);
    }

    public static function notify(PDO $pdo, int $userId, string $type, string $title, string $body, array $data = []): void
    {
        $stmt = $pdo->prepare(
            'INSERT INTO notifications (user_id, type, title, body, data) VALUES (?, ?, ?, ?, ?)'
        );
        $stmt->execute([
            $userId,
            $type,
            $title,
            $body,
            empty($data) ? null : json_encode($data, JSON_UNESCAPED_UNICODE),
        ]);
    }

    public static function roomTypeLabel(string $code): string
    {
        return match ($code) {
            'single' => 'Single',
            'dorm'   => 'Dormitory',
            default  => 'Shared',
        };
    }

    public static function roomTypeCode(string $input): string
    {
        $v = strtolower(trim($input));
        return match (true) {
            $v === 'single' => 'single',
            str_starts_with($v, 'dorm') => 'dorm',
            $v === 'triple' => 'triple',
            default => 'double',
        };
    }

    public static function genderLabel(string $code): string
    {
        return $code === 'girls' ? 'Girls Hostel' : 'Boys Hostel';
    }

    public static function genderCode(string $input): string
    {
        return str_contains(strtolower($input), 'girl') ? 'girls' : 'boys';
    }

    public static function seekerTypeCode(string $input): string
    {
        $v = strtolower(trim($input));
        if (str_contains($v, 'work') || str_contains($v, 'org')) {
            return 'working';
        }
        if (str_contains($v, 'other')) {
            return 'other';
        }
        return 'student';
    }

    public static function seekerTypeLabel(?string $code): string
    {
        return match ($code) {
            'working' => 'Working / organizational person',
            'other'   => 'Other seeker',
            default   => 'Student',
        };
    }

    public static function seekerTypeShortLabel(?string $code): string
    {
        return match ($code) {
            'working' => 'Working person',
            'other'   => 'Other seeker',
            default   => 'Student',
        };
    }

    public static function formatDate(?string $dt): string
    {
        if (!$dt) {
            return '';
        }
        $ts = strtotime($dt);
        return $ts ? date('j M Y', $ts) : $dt;
    }

    public static function formatRelativeTime(?string $dt): string
    {
        if (!$dt) {
            return '';
        }
        $ts = strtotime($dt);
        if (!$ts) {
            return $dt;
        }
        $diff = time() - $ts;
        if ($diff < 120) {
            return 'Just now';
        }
        if ($diff < 3600) {
            return (int)floor($diff / 60) . 'm ago';
        }
        if ($diff < 86400) {
            return (int)floor($diff / 3600) . 'h ago';
        }
        if ($diff < 172800) {
            return 'Yesterday';
        }
        return (int)floor($diff / 86400) . ' days ago';
    }

    public static function serializeUser(array $u): array
    {
        $seekerType = $u['seeker_type'] ?? null;
        $detail = match ($seekerType) {
            'working' => $u['organization'] ?? '',
            'other'   => $u['stay_reason'] ?? '',
            default   => $u['university'] ?? '',
        };
        $ownerStatus = self::ownerVerificationStatus($u);
        return [
            'id'                        => (int)$u['id'],
            'role'                      => $u['role'],
            'name'                      => $u['name'],
            'email'                     => $u['email'] ?? '',
            'phone'                     => $u['phone'] ?? '',
            'cnic_masked'               => self::maskCnic($u['cnic'] ?? null),
            'has_cnic_front'            => !empty($u['cnic_front_path']),
            'has_cnic_back'             => !empty($u['cnic_back_path']),
            'cnic_uploaded_at'          => $u['cnic_uploaded_at'] ?? null,
            'seeker_type'               => $seekerType,
            'seeker_type_label'         => $seekerType ? self::seekerTypeLabel($seekerType) : null,
            'university'                => $u['university'] ?? '',
            'course'                    => $u['course'] ?? '',
            'organization'              => $u['organization'] ?? '',
            'designation'               => $u['designation'] ?? '',
            'stay_reason'               => $u['stay_reason'] ?? '',
            'detail'                    => $detail,
            'city'                      => $u['city_name'] ?? '',
            'primary_hostel'            => $u['primary_hostel'] ?? '',
            'notifications_on'          => (bool)($u['notifications_on'] ?? 1),
            'email_verified'            => !empty($u['email_verified_at']),
            'is_verified'               => $ownerStatus === 'verified',
            'owner_verification_status' => $ownerStatus,
            'owner_verification_note'   => (string)($u['owner_verification_note'] ?? ''),
            'is_suspended'              => (bool)($u['is_suspended'] ?? 0),
            'created_at'                => $u['created_at'] ?? null,
        ];
    }
}
