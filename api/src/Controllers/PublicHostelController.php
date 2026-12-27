<?php
declare(strict_types=1);

final class PublicHostelController
{
    public static function cities(PDO $pdo): never
    {
        $rows = $pdo->query('SELECT id, name, sort_order FROM cities WHERE is_active = 1 ORDER BY sort_order ASC, name ASC')->fetchAll();
        Response::json([
            'cities' => array_map(fn($r) => [
                'id'   => (int)$r['id'],
                'name' => $r['name'],
            ], $rows),
        ]);
    }

    public static function publicSettings(PDO $pdo): never
    {
        $s = Helpers::settings($pdo);
        Response::json([
            'maintenance_mode'    => $s['maintenance_mode'],
            'banner_message'      => $s['banner_message'],
            'commission_fee'      => $s['commission_fee'],
            'verification_price'  => $s['verification_price'],
            'promotion_price'     => $s['promotion_price'],
            'promotion_days'      => $s['promotion_days'],
            'promotion_price_30d' => $s['promotion_price_30d'],
            'promotion_days_30d'  => $s['promotion_days_30d'],
        ]);
    }

    /**
     * GET /v1/hostels
     * Public & Guest accessible LIST ONLY.
     * Strictly withholds owner phone/email and exact street address.
     */
    public static function index(PDO $pdo): never
    {
        Helpers::expirePromotions($pdo);
        Helpers::ensureOwnerAndRoomSchema($pdo);

        $city = Request::query('city');
        $gender = Request::query('gender');
        $verified = Request::query('verified');
        $minPrice = Request::query('min_price');
        $maxPrice = Request::query('max_price');
        $roomType = Request::query('room_type');
        $q = Request::query('q');
        $sort = Request::query('sort', 'recommended');
        $latRaw = Request::query('lat');
        $lngRaw = Request::query('lng');
        $userLat = ($latRaw !== null && is_numeric($latRaw) && (float)$latRaw >= -90 && (float)$latRaw <= 90) ? (float)$latRaw : null;
        $userLng = ($lngRaw !== null && is_numeric($lngRaw) && (float)$lngRaw >= -180 && (float)$lngRaw <= 180) ? (float)$lngRaw : null;
        $hasGps = ($userLat !== null && $userLng !== null);
        $page = max(1, (int)(Request::query('page', '1')));
        $perPage = min(50, max(1, (int)(Request::query('per_page', '20'))));
        $offset = ($page - 1) * $perPage;

        $where = [
            "h.status = 'approved'",
            'h.deleted_at IS NULL',
            'c.is_active = 1',
            'u.is_suspended = 0',
            'u.deleted_at IS NULL',
        ];
        $params = [];

        if ($city !== null && strtolower($city) !== 'all') {
            $where[] = 'LOWER(c.name) = LOWER(?)';
            $params[] = $city;
        }
        if ($gender !== null && in_array(strtolower($gender), ['boys', 'girls'], true)) {
            $where[] = 'h.gender = ?';
            $params[] = strtolower($gender);
        }
        if ($verified === '1' || $verified === 'true') {
            $where[] = 'h.is_verified = 1';
        }
        if ($minPrice !== null && is_numeric($minPrice)) {
            $where[] = 'h.price_per_month >= ?';
            $params[] = (int)$minPrice;
        }
        if ($maxPrice !== null && is_numeric($maxPrice)) {
            $where[] = 'h.price_per_month <= ?';
            $params[] = (int)$maxPrice;
        }
        if ($roomType !== null && strtolower($roomType) !== 'all' && strtolower($roomType) !== 'all rooms') {
            $rtLow = strtolower(trim($roomType));
            if ($rtLow === 'single') {
                $where[] = "(h.room_type = 'single' OR EXISTS (SELECT 1 FROM hostel_room_configs hrc WHERE hrc.hostel_id = h.id AND hrc.accommodation_type = 'single'))";
            } elseif ($rtLow === 'double') {
                $where[] = "(h.room_type = 'double' OR EXISTS (SELECT 1 FROM hostel_room_configs hrc WHERE hrc.hostel_id = h.id AND hrc.accommodation_type = 'double'))";
            } elseif ($rtLow === 'shared') {
                $where[] = "(h.room_type IN ('double','triple') OR EXISTS (SELECT 1 FROM hostel_room_configs hrc WHERE hrc.hostel_id = h.id AND hrc.accommodation_type = 'shared'))";
            } elseif ($rtLow === 'dorm' || $rtLow === 'dormitory') {
                $where[] = "(h.room_type = 'dorm' OR EXISTS (SELECT 1 FROM hostel_room_configs hrc WHERE hrc.hostel_id = h.id AND hrc.accommodation_type = 'dorm'))";
            } else {
                $code = Helpers::roomTypeCode($roomType);
                $where[] = 'h.room_type = ?';
                $params[] = $code;
            }
        }
        if ($q !== null) {
            $where[] = '(h.name LIKE ? OR h.area LIKE ? OR c.name LIKE ?)';
            $like = '%' . $q . '%';
            $params[] = $like;
            $params[] = $like;
            $params[] = $like;
        }

        $whereSql = implode(' AND ', $where);

        $distExpr = 'NULL';
        $selectParams = [];
        if ($hasGps) {
            $distExpr = "(6371 * ACOS(LEAST(1, GREATEST(-1, COS(RADIANS(?)) * COS(RADIANS(h.latitude)) * COS(RADIANS(h.longitude) - RADIANS(?)) + SIN(RADIANS(?)) * SIN(RADIANS(h.latitude))))))";
            $selectParams = [$userLat, $userLng, $userLat];
        }

        $orderSql = match ($sort) {
            'nearest'                  => $hasGps ? 'distance_km IS NULL ASC, distance_km ASC, is_promoted DESC' : 'is_promoted DESC, h.is_verified DESC, avg_rating DESC, h.id ASC',
            'price-low', 'price_asc'   => 'is_promoted DESC, h.price_per_month ASC',
            'price-high', 'price_desc' => 'is_promoted DESC, h.price_per_month DESC',
            'rating'                   => 'is_promoted DESC, avg_rating DESC, review_count DESC',
            'newest'                   => 'is_promoted DESC, h.created_at DESC',
            default                    => 'is_promoted DESC, h.is_verified DESC, avg_rating DESC, h.id ASC',
        };

        $countStmt = $pdo->prepare(
            "SELECT COUNT(*) FROM hostels h
             INNER JOIN cities c ON c.id = h.city_id
             INNER JOIN users u ON u.id = h.owner_id
             WHERE $whereSql"
        );
        $countStmt->execute($params);
        $total = (int)$countStmt->fetchColumn();

        $sql = "SELECT
                    h.id, h.name, h.area, h.latitude, h.longitude, h.distance_label, h.price_per_month, h.room_type,
                    h.gender, h.available_beds, h.total_beds, h.is_verified, h.promoted_until,
                    (h.promoted_until IS NOT NULL AND h.promoted_until > NOW()) AS is_promoted,
                    $distExpr AS distance_km,
                    c.name AS city_name,
                    COALESCE(rv.avg_rating, 4.5) AS avg_rating,
                    COALESCE(rv.review_count, 0) AS review_count
                FROM hostels h
                INNER JOIN cities c ON c.id = h.city_id
                INNER JOIN users u ON u.id = h.owner_id
                LEFT JOIN (
                    SELECT hostel_id, ROUND(AVG(rating), 1) AS avg_rating, COUNT(*) AS review_count
                    FROM reviews
                    WHERE is_hidden = 0 AND status != 'hidden'
                    GROUP BY hostel_id
                ) rv ON rv.hostel_id = h.id
                WHERE $whereSql
                ORDER BY $orderSql
                LIMIT $perPage OFFSET $offset";

        $stmt = $pdo->prepare($sql);
        $stmt->execute(array_merge($selectParams, $params));
        $rows = $stmt->fetchAll();

        $ids = array_map(fn($r) => (int)$r['id'], $rows);
        $imagesByHostel = self::fetchImagesMap($pdo, $ids);
        $facsByHostel = self::fetchFacilitiesMap($pdo, $ids);
        $roomConfigsByHostel = Helpers::fetchRoomConfigsMap($pdo, $ids);

        $data = array_map(function ($r) use ($imagesByHostel, $facsByHostel, $roomConfigsByHostel) {
            $id = (int)$r['id'];
            $imgs = $imagesByHostel[$id] ?? [Helpers::imageUrl(null)];
            $facs = $facsByHostel[$id] ?? [];
            $roomSummary = Helpers::buildRoomSummary($r, $roomConfigsByHostel[$id] ?? [], $facs);
            $distKm = $r['distance_km'] !== null ? round((float)$r['distance_km'], 1) : null;
            return [
                'id'              => $id,
                'name'            => $r['name'],
                'area'            => $r['area'],
                'city'            => $r['city_name'],
                'latitude'        => $r['latitude'] !== null ? (float)$r['latitude'] : null,
                'longitude'       => $r['longitude'] !== null ? (float)$r['longitude'] : null,
                'distance_km'     => $distKm,
                'distance'        => $distKm !== null ? number_format($distKm, 1) . ' km away' : $r['distance_label'],
                'price_per_month' => (int)$r['price_per_month'],
                'room_type'       => $roomSummary['room_type'],
                'room_types'      => $roomSummary['room_types'],
                'single_room'     => $roomSummary['single_room'],
                'double_room'     => $roomSummary['double_room'],
                'shared_room'     => $roomSummary['shared_room'],
                'dorm_room'       => $roomSummary['dorm_room'],
                'room_type_code'  => $r['room_type'],
                'gender'          => $r['gender'],
                'type'            => Helpers::genderLabel($r['gender']),
                'available_beds'  => (int)$r['available_beds'],
                'is_verified'     => (bool)$r['is_verified'],
                'is_promoted'     => (bool)$r['is_promoted'],
                'rating'          => (float)$r['avg_rating'],
                'reviews_count'   => (int)$r['review_count'],
                'facilities'      => $facs,
                'photos'          => $imgs,
                'cover_photo'     => $imgs[0],
            ];
        }, $rows);

        Response::json([
            'data' => $data,
            'meta' => [
                'page'     => $page,
                'per_page' => $perPage,
                'total'    => $total,
            ],
        ]);
    }

    public static function fetchImagesMap(PDO $pdo, array $hostelIds): array
    {
        if (empty($hostelIds)) {
            return [];
        }
        $in = implode(',', array_fill(0, count($hostelIds), '?'));
        $stmt = $pdo->prepare(
            "SELECT hostel_id, path FROM hostel_images WHERE hostel_id IN ($in) ORDER BY is_cover DESC, sort_order ASC, id ASC"
        );
        $stmt->execute($hostelIds);
        $map = [];
        foreach ($stmt->fetchAll() as $r) {
            $map[(int)$r['hostel_id']][] = Helpers::imageUrl($r['path']);
        }
        return $map;
    }

    public static function fetchFacilitiesMap(PDO $pdo, array $hostelIds): array
    {
        if (empty($hostelIds)) {
            return [];
        }
        $in = implode(',', array_fill(0, count($hostelIds), '?'));
        $stmt = $pdo->prepare(
            "SELECT hf.hostel_id, f.name FROM hostel_facilities hf
             INNER JOIN facilities f ON f.id = hf.facility_id
             WHERE hf.hostel_id IN ($in)
             ORDER BY f.sort_order ASC, f.name ASC"
        );
        $stmt->execute($hostelIds);
        $map = [];
        foreach ($stmt->fetchAll() as $r) {
            $map[(int)$r['hostel_id']][] = $r['name'];
        }
        return $map;
    }
}
