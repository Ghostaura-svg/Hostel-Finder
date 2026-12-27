<?php
declare(strict_types=1);

final class SeekerController
{
    /**
     * GET /v1/hostels/{id}
     * Strictly gated: Guests receive 401. Requires authenticated Seeker (or owning Owner / Admin).
     */
    public static function hostelDetail(PDO $pdo, int $hostelId): never
    {
        $user = Auth::requireUser($pdo, ['seeker', 'owner', 'admin']);

        $stmt = $pdo->prepare(
            "SELECT h.*, c.name AS city_name, u.name AS owner_name, u.phone AS owner_phone, u.is_verified AS owner_verified, u.is_suspended AS owner_suspended
             FROM hostels h
             INNER JOIN cities c ON c.id = h.city_id
             INNER JOIN users u ON u.id = h.owner_id
             WHERE h.id = ? AND h.deleted_at IS NULL LIMIT 1"
        );
        $stmt->execute([$hostelId]);
        $h = $stmt->fetch();

        if (!$h) {
            Response::error('Hostel not found.', 404);
        }

        // Non-admin/non-owner can only view approved listings of active owners
        $isOwnerOfThis = ($user['role'] === 'owner' && (int)$h['owner_id'] === (int)$user['id']);
        if ($user['role'] !== 'admin' && !$isOwnerOfThis) {
            if ($h['status'] !== 'approved' || (int)$h['owner_suspended'] === 1) {
                Response::error('Hostel is not currently available.', 404);
            }
            $pdo->prepare('UPDATE hostels SET views_count = views_count + 1 WHERE id = ?')->execute([$hostelId]);
        }

        $images = PublicHostelController::fetchImagesMap($pdo, [$hostelId])[$hostelId] ?? [Helpers::imageUrl(null)];
        $facilities = PublicHostelController::fetchFacilitiesMap($pdo, [$hostelId])[$hostelId] ?? [];
        $roomConfigs = Helpers::fetchRoomConfigsMap($pdo, [$hostelId])[$hostelId] ?? [];
        $roomSummary = Helpers::buildRoomSummary($h, $roomConfigs, $facilities);

        $revStmt = $pdo->prepare(
            "SELECT r.id, r.rating, r.comment, r.stay_meta, r.created_at, u.name AS seeker_name
             FROM reviews r
             INNER JOIN users u ON u.id = r.seeker_id
             WHERE r.hostel_id = ? AND r.is_hidden = 0 AND r.status != 'hidden'
             ORDER BY r.created_at DESC"
        );
        $revStmt->execute([$hostelId]);
        $reviews = $revStmt->fetchAll();

        $avgRating = count($reviews) > 0
            ? round(array_sum(array_column($reviews, 'rating')) / count($reviews), 1)
            : 4.6;

        $isSaved = false;
        $canReview = false;
        if ($user['role'] === 'seeker') {
            $sv = $pdo->prepare('SELECT 1 FROM saved_hostels WHERE seeker_id = ? AND hostel_id = ?');
            $sv->execute([(int)$user['id'], $hostelId]);
            $isSaved = (bool)$sv->fetchColumn();

            $cr = $pdo->prepare("SELECT 1 FROM applications WHERE seeker_id = ? AND hostel_id = ? AND status IN ('accepted','placed') LIMIT 1");
            $cr->execute([(int)$user['id'], $hostelId]);
            $canReview = (bool)$cr->fetchColumn();
        }

        Response::json([
            'hostel' => [
                'id'              => (int)$h['id'],
                'name'            => $h['name'],
                'area'            => $h['area'],
                'address'         => $h['address'],
                'city'            => $h['city_name'],
                'latitude'        => $h['latitude'] !== null ? (float)$h['latitude'] : null,
                'longitude'       => $h['longitude'] !== null ? (float)$h['longitude'] : null,
                'distance'        => $h['distance_label'],
                'description'     => $h['description'],
                'price_per_month' => (int)$h['price_per_month'],
                'room_type'       => $roomSummary['room_type'],
                'room_types'      => $roomSummary['room_types'],
                'single_room'     => $roomSummary['single_room'],
                'double_room'     => $roomSummary['double_room'],
                'shared_room'     => $roomSummary['shared_room'],
                'dorm_room'       => $roomSummary['dorm_room'],
                'room_type_code'  => $h['room_type'],
                'gender'          => $h['gender'],
                'type'            => Helpers::genderLabel($h['gender']),
                'total_beds'      => (int)$h['total_beds'],
                'available_beds'  => (int)$h['available_beds'],
                'is_verified'     => (bool)$h['is_verified'],
                'is_promoted'     => $h['promoted_until'] !== null && strtotime($h['promoted_until']) > time(),
                'rating'          => $avgRating,
                'reviews_count'   => count($reviews),
                'facilities'      => $facilities,
                'photos'          => $images,
                'cover_photo'     => $images[0],
                'is_saved'        => $isSaved,
                'can_review'      => $canReview,
                'owner'           => [
                    'id'          => (int)$h['owner_id'],
                    'name'        => $h['owner_name'],
                    'phone'       => $h['owner_phone'] ?? '',
                    'is_verified' => (bool)$h['owner_verified'],
                ],
                'reviews' => array_map(fn($r) => [
                    'id'     => (int)$r['id'],
                    'name'   => $r['seeker_name'],
                    'meta'   => $r['stay_meta'] ?: 'Resident',
                    'rating' => (int)$r['rating'],
                    'text'   => $r['comment'],
                    'date'   => Helpers::formatDate($r['created_at']),
                ], $reviews),
            ],
        ]);
    }

    public static function saveHostel(PDO $pdo, int $hostelId): never
    {
        $user = Auth::requireUser($pdo, ['seeker']);
        $pdo->prepare('INSERT IGNORE INTO saved_hostels (seeker_id, hostel_id) VALUES (?, ?)')
            ->execute([(int)$user['id'], $hostelId]);
        Response::json(['saved' => true, 'hostel_id' => $hostelId]);
    }

    public static function unsaveHostel(PDO $pdo, int $hostelId): never
    {
        $user = Auth::requireUser($pdo, ['seeker']);
        $pdo->prepare('DELETE FROM saved_hostels WHERE seeker_id = ? AND hostel_id = ?')
            ->execute([(int)$user['id'], $hostelId]);
        Response::json(['saved' => false, 'hostel_id' => $hostelId]);
    }

    public static function mySaved(PDO $pdo): never
    {
        $user = Auth::requireUser($pdo, ['seeker']);
        $stmt = $pdo->prepare(
            "SELECT h.id, h.name, h.area, h.distance_label, h.price_per_month, h.room_type, h.gender,
                    h.available_beds, h.is_verified, h.promoted_until, c.name AS city_name,
                    COALESCE(rv.avg_rating, 4.5) AS avg_rating, COALESCE(rv.review_count, 0) AS review_count
             FROM saved_hostels sv
             INNER JOIN hostels h ON h.id = sv.hostel_id AND h.status = 'approved' AND h.deleted_at IS NULL
             INNER JOIN cities c ON c.id = h.city_id
             INNER JOIN users u ON u.id = h.owner_id AND u.is_suspended = 0
             LEFT JOIN (
                SELECT hostel_id, ROUND(AVG(rating), 1) AS avg_rating, COUNT(*) AS review_count
                FROM reviews WHERE is_hidden = 0 AND status != 'hidden' GROUP BY hostel_id
             ) rv ON rv.hostel_id = h.id
             WHERE sv.seeker_id = ?
             ORDER BY sv.created_at DESC"
        );
        $stmt->execute([(int)$user['id']]);
        $rows = $stmt->fetchAll();

        $ids = array_map(fn($r) => (int)$r['id'], $rows);
        $imgs = PublicHostelController::fetchImagesMap($pdo, $ids);
        $facs = PublicHostelController::fetchFacilitiesMap($pdo, $ids);

        Response::json([
            'data' => array_map(function ($r) use ($imgs, $facs) {
                $id = (int)$r['id'];
                $photos = $imgs[$id] ?? [Helpers::imageUrl(null)];
                return [
                    'id'              => $id,
                    'name'            => $r['name'],
                    'area'            => $r['area'],
                    'city'            => $r['city_name'],
                    'distance'        => $r['distance_label'],
                    'price_per_month' => (int)$r['price_per_month'],
                    'room_type'       => Helpers::roomTypeLabel($r['room_type']),
                    'type'            => Helpers::genderLabel($r['gender']),
                    'available_beds'  => (int)$r['available_beds'],
                    'is_verified'     => (bool)$r['is_verified'],
                    'rating'          => (float)$r['avg_rating'],
                    'reviews_count'   => (int)$r['review_count'],
                    'facilities'      => $facs[$id] ?? [],
                    'photos'          => $photos,
                    'cover_photo'     => $photos[0],
                ];
            }, $rows),
        ]);
    }

    public static function apply(PDO $pdo, int $hostelId): never
    {
        Helpers::rateLimit($pdo, 'apply', 15, 600);
        $user = Auth::requireUser($pdo, ['seeker']);
        $b = Request::body();

        $st = $pdo->prepare("SELECT h.*, c.name AS city_name FROM hostels h INNER JOIN cities c ON c.id = h.city_id WHERE h.id = ? AND h.status = 'approved' AND h.deleted_at IS NULL LIMIT 1");
        $st->execute([$hostelId]);
        $hostel = $st->fetch();
        if (!$hostel) {
            Response::error('Hostel is not available for applications.', 404);
        }

        // Prevent duplicate active application per seeker+hostel
        $dup = $pdo->prepare("SELECT id FROM applications WHERE seeker_id = ? AND hostel_id = ? AND status IN ('pending','accepted','placed') LIMIT 1");
        $dup->execute([(int)$user['id'], $hostelId]);
        if ($dup->fetch()) {
            Response::error('You already have an active application for this hostel.', 422);
        }

        $name = trim((string)($b['name'] ?? $user['name']));
        $phone = Helpers::normalizePhone((string)($b['phone'] ?? ($b['mobile'] ?? ($user['phone'] ?? ''))));
        $seekerType = Helpers::seekerTypeCode((string)($b['seeker_type'] ?? ($user['seeker_type'] ?? 'student')));
        $university = trim((string)($b['university'] ?? ''));
        $course = trim((string)($b['course'] ?? ''));
        $organization = trim((string)($b['organization'] ?? ''));
        $designation = trim((string)($b['designation'] ?? ''));
        $stayReason = trim((string)($b['stay_reason'] ?? ''));
        $moveInMonth = trim((string)($b['move_in_month'] ?? ''));
        $message = trim((string)($b['message'] ?? ''));

        $errors = [];
        if (mb_strlen($name) < 3) {
            $errors['name'] = ['Please enter your full name.'];
        }
        if (!Helpers::isValidPhone($phone)) {
            $errors['phone'] = ['Enter a valid 11-digit mobile number starting with 03.'];
        }
        if ($seekerType === 'student' && mb_strlen($university) < 2) {
            $errors['university'] = ['Please enter your university or college name.'];
        }
        if ($seekerType === 'working' && mb_strlen($organization) < 2) {
            $errors['organization'] = ['Please enter your organization or company name.'];
        }
        if ($seekerType === 'other' && mb_strlen($stayReason) < 2) {
            $errors['stay_reason'] = ['Please tell the owner your reason for stay or occupation.'];
        }
        if ($moveInMonth === '') {
            $errors['move_in_month'] = ['Please select your move-in month.'];
        }
        if (!empty($errors)) {
            Response::error('Please fix the highlighted fields.', 422, $errors);
        }

        Helpers::ensureOwnerAndRoomSchema($pdo);
        $accomType = strtolower(trim((string)($b['accommodation_type'] ?? '')));
        if (!in_array($accomType, ['single', 'shared'], true)) {
            $accomType = ($hostel['room_type'] === 'single') ? 'single' : 'shared';
        }
        $seq = (int)$pdo->query('SELECT COALESCE(MAX(id), 0) + 1 FROM applications')->fetchColumn();
        $ref = sprintf('HH-%s-%04d', date('Y'), $seq);

        $ins = $pdo->prepare(
            'INSERT INTO applications (reference, seeker_id, hostel_id, accommodation_type, applicant_name, applicant_phone, seeker_type, university, course, organization, designation, stay_reason, move_in_month, message, status)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, "pending")'
        );
        $ins->execute([
            $ref,
            (int)$user['id'],
            $hostelId,
            $accomType,
            $name,
            $phone,
            $seekerType,
            $seekerType === 'student' ? $university : null,
            ($seekerType === 'student' && $course !== '') ? $course : null,
            $seekerType === 'working' ? $organization : null,
            ($seekerType === 'working' && $designation !== '') ? $designation : null,
            $seekerType === 'other' ? $stayReason : null,
            $moveInMonth,
            $message !== '' ? $message : null,
        ]);

        $appId = (int)$pdo->lastInsertId();
        Helpers::notify(
            $pdo,
            (int)$hostel['owner_id'],
            'new_application',
            'New application for ' . $hostel['name'],
            $name . ' applied for move-in ' . $moveInMonth . ' (Ref ' . $ref . ').',
            ['application_id' => $appId, 'hostel_id' => $hostelId]
        );

        Response::json([
            'application' => [
                'id'                => $appId,
                'reference'         => $ref,
                'hostel_id'         => $hostelId,
                'hostel_name'       => $hostel['name'],
                'area'              => $hostel['area'],
                'city'              => $hostel['city_name'],
                'price_per_month'   => (int)$hostel['price_per_month'],
                'applicant_name'    => $name,
                'applicant_phone'   => $phone,
                'seeker_type'       => $seekerType,
                'seeker_type_label' => Helpers::seekerTypeLabel($seekerType),
                'university'        => $university,
                'course'            => $course,
                'organization'      => $organization,
                'designation'       => $designation,
                'stay_reason'       => $stayReason,
                'move_in_month'     => $moveInMonth,
                'status'            => 'pending',
            ],
        ], 201);
    }

    public static function myApplications(PDO $pdo): never
    {
        $user = Auth::requireUser($pdo, ['seeker']);
        $stmt = $pdo->prepare(
            "SELECT a.*, h.name AS hostel_name, h.area, h.price_per_month, h.room_type, c.name AS city_name
             FROM applications a
             INNER JOIN hostels h ON h.id = a.hostel_id
             INNER JOIN cities c ON c.id = h.city_id
             WHERE a.seeker_id = ?
             ORDER BY a.created_at DESC"
        );
        $stmt->execute([(int)$user['id']]);
        $rows = $stmt->fetchAll();

        $hIds = array_values(array_unique(array_map(fn($r) => (int)$r['hostel_id'], $rows)));
        $imgs = PublicHostelController::fetchImagesMap($pdo, $hIds);

        Response::json([
            'data' => array_map(function ($r) use ($imgs) {
                $hid = (int)$r['hostel_id'];
                $detail = match ($r['seeker_type']) {
                    'working' => $r['organization'] ?? '',
                    'other'   => $r['stay_reason'] ?? '',
                    default   => $r['university'] ?? '',
                };
                $extra = match ($r['seeker_type']) {
                    'working' => $r['designation'] ?? '',
                    'student' => $r['course'] ?? '',
                    default   => '',
                };
                return [
                    'id'                => (int)$r['id'],
                    'reference'         => $r['reference'],
                    'hostel_id'         => $hid,
                    'hostel_name'       => $r['hostel_name'],
                    'area'              => $r['area'],
                    'city'              => $r['city_name'],
                    'price_per_month'   => (int)$r['price_per_month'],
                    'room_type'         => Helpers::roomTypeLabel($r['room_type']),
                    'cover_photo'       => ($imgs[$hid][0] ?? Helpers::imageUrl(null)),
                    'seeker_type'       => $r['seeker_type'],
                    'seeker_type_label' => Helpers::seekerTypeLabel($r['seeker_type']),
                    'detail'            => $detail,
                    'extra'             => $extra,
                    'move_in_month'     => $r['move_in_month'],
                    'status'            => $r['status'],
                    'created_at'        => Helpers::formatDate($r['created_at']),
                ];
            }, $rows),
        ]);
    }

    public static function addReview(PDO $pdo, int $hostelId): never
    {
        $user = Auth::requireUser($pdo, ['seeker']);
        $b = Request::body();

        // Only seekers with an accepted/placed application may review
        $chk = $pdo->prepare("SELECT id FROM applications WHERE seeker_id = ? AND hostel_id = ? AND status IN ('accepted','placed') LIMIT 1");
        $chk->execute([(int)$user['id'], $hostelId]);
        if (!$chk->fetch()) {
            Response::error('Only seekers with an accepted placement at this hostel can leave a review.', 403);
        }

        $rating = (int)($b['rating'] ?? 0);
        $comment = trim((string)($b['comment'] ?? ''));
        if ($rating < 1 || $rating > 5 || mb_strlen($comment) < 5) {
            Response::error('Please choose a 1–5 star rating and write a short review.', 422);
        }

        $stmt = $pdo->prepare(
            'INSERT INTO reviews (seeker_id, hostel_id, rating, comment, stay_meta, status, is_hidden)
             VALUES (?, ?, ?, ?, "Resident", "published", 0)
             ON DUPLICATE KEY UPDATE rating = VALUES(rating), comment = VALUES(comment), updated_at = NOW()'
        );
        $stmt->execute([(int)$user['id'], $hostelId, $rating, $comment]);
        Response::json(['message' => 'Review submitted.'], 201);
    }

    public static function reportHostel(PDO $pdo, int $hostelId): never
    {
        Helpers::rateLimit($pdo, 'report', 10, 600);
        $user = Auth::requireUser($pdo, ['seeker']);
        $b = Request::body();

        $reason = (string)($b['reason'] ?? 'wrong_information');
        if (!in_array($reason, ['fake_listing', 'wrong_information', 'other'], true)) {
            $reason = 'other';
        }
        $reasonLabel = trim((string)($b['reason_label'] ?? match ($reason) {
            'fake_listing'      => 'Fake listing',
            'wrong_information' => 'Wrong information',
            default             => 'Other',
        }));
        $detail = trim((string)($b['detail'] ?? ''));
        if (mb_strlen($detail) < 5) {
            Response::error('Please describe the issue with this listing.', 422);
        }

        $stmt = $pdo->prepare(
            'INSERT INTO reports (reporter_id, hostel_id, reason, reason_label, detail, status) VALUES (?, ?, ?, ?, ?, "open")'
        );
        $stmt->execute([(int)$user['id'], $hostelId, $reason, $reasonLabel, $detail]);

        $hName = (string)$pdo->query("SELECT name FROM hostels WHERE id = $hostelId")->fetchColumn();
        Helpers::audit($pdo, null, 'flag', 'report_opened', 'report', (int)$pdo->lastInsertId(), 'New report on ' . $hName . ': ' . strtolower($reasonLabel));

        Response::json(['message' => 'Report submitted. Our team will review it shortly.'], 201);
    }

    public static function myNotifications(PDO $pdo): never
    {
        $user = Auth::requireUser($pdo, ['seeker', 'owner']);
        $stmt = $pdo->prepare('SELECT id, type, title, body, data, read_at, created_at FROM notifications WHERE user_id = ? ORDER BY created_at DESC LIMIT 40');
        $stmt->execute([(int)$user['id']]);
        $rows = $stmt->fetchAll();

        $unread = 0;
        foreach ($rows as $r) {
            if ($r['read_at'] === null) {
                $unread++;
            }
        }

        Response::json([
            'unread_count' => $unread,
            'data' => array_map(fn($r) => [
                'id'         => (int)$r['id'],
                'type'       => $r['type'],
                'title'      => $r['title'],
                'body'       => $r['body'],
                'data'       => $r['data'] ? json_decode((string)$r['data'], true) : null,
                'is_read'    => $r['read_at'] !== null,
                'created_at' => Helpers::formatRelativeTime($r['created_at']),
            ], $rows),
        ]);
    }

    public static function markNotificationsRead(PDO $pdo): never
    {
        $user = Auth::requireUser($pdo, ['seeker', 'owner']);
        $pdo->prepare('UPDATE notifications SET read_at = NOW() WHERE user_id = ? AND read_at IS NULL')
            ->execute([(int)$user['id']]);
        Response::json(['unread_count' => 0, 'message' => 'All notifications marked as read']);
    }

    public static function submitSupport(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'support', 10, 600);
        $user = Auth::requireUser($pdo, ['seeker', 'owner']);
        $b = Request::body();
        $subject = trim((string)($b['subject'] ?? ''));
        $message = trim((string)($b['message'] ?? ''));

        if (mb_strlen($subject) < 3) {
            Response::error('Please enter a short subject.', 422, ['subject' => ['Subject is required.']]);
        }
        if (mb_strlen($message) < 10) {
            Response::error('Please describe your question or issue (at least 10 characters).', 422, ['message' => ['Message too short.']]);
        }

        $pdo->prepare('INSERT INTO support_tickets (user_id, subject, message, status) VALUES (?, ?, ?, "open")')
            ->execute([(int)$user['id'], $subject, $message]);
        $ticketId = (int)$pdo->lastInsertId();

        Helpers::audit(
            $pdo,
            null,
            'message',
            'support_ticket_opened',
            'support_ticket',
            $ticketId,
            $user['name'] . ' submitted a support request: ' . $subject
        );

        Response::json([
            'id'      => $ticketId,
            'message' => 'Support request #' . $ticketId . ' submitted — our team will follow up.',
        ], 201);
    }

    /**
     * POST /v1/hostels/{id}/contact
     * Tracks when a seeker clicks Call, SMS, or Chat on a hostel so Hostel Finder
     * and the hostel owner know how many seekers contacted each hostel via the platform.
     */
    public static function trackContact(PDO $pdo, int $hostelId): never
    {
        Helpers::rateLimit($pdo, 'contact_track', 60, 300);
        Helpers::ensureContactTrackingSchema($pdo);

        $st = $pdo->prepare('SELECT id, name, owner_id, call_clicks, contact_clicks FROM hostels WHERE id = ? AND deleted_at IS NULL LIMIT 1');
        $st->execute([$hostelId]);
        $hostel = $st->fetch();
        if (!$hostel) {
            Response::error('Hostel not found.', 404);
        }

        $user = Auth::user($pdo);
        $b = Request::body();
        $channel = strtolower(trim((string)($b['channel'] ?? 'call')));
        if (!in_array($channel, ['call', 'sms', 'chat'], true)) {
            $channel = 'call';
        }
        $source = strtolower(trim((string)($b['source'] ?? 'app')));
        if (!in_array($source, ['app', 'web'], true)) {
            $source = 'app';
        }

        if ($channel === 'call') {
            $pdo->prepare('UPDATE hostels SET call_clicks = call_clicks + 1, contact_clicks = contact_clicks + 1 WHERE id = ?')
                ->execute([$hostelId]);
        } else {
            $pdo->prepare('UPDATE hostels SET contact_clicks = contact_clicks + 1 WHERE id = ?')
                ->execute([$hostelId]);
        }

        $pdo->prepare(
            'INSERT INTO hostel_contact_events (hostel_id, user_id, channel, source, ip_address) VALUES (?, ?, ?, ?, ?)'
        )->execute([
            $hostelId,
            $user ? (int)$user['id'] : null,
            $channel,
            $source,
            Request::ip(),
        ]);

        $fresh = $pdo->prepare('SELECT call_clicks, contact_clicks FROM hostels WHERE id = ?');
        $fresh->execute([$hostelId]);
        $counts = $fresh->fetch() ?: ['call_clicks' => 0, 'contact_clicks' => 0];

        Response::json([
            'hostel_id'      => $hostelId,
            'channel'        => $channel,
            'call_clicks'    => (int)$counts['call_clicks'],
            'contact_clicks' => (int)$counts['contact_clicks'],
        ]);
    }
}
