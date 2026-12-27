<?php
declare(strict_types=1);

final class OwnerController
{
    private static function requireVerifiedOwner(array $owner): void
    {
        $status = Helpers::ownerVerificationStatus($owner);
        if ($status === 'verified') {
            return;
        }
        $msg = match ($status) {
            'pending'  => 'Your owner verification is under review. Hostel management unlocks once approved.',
            'rejected' => 'Your owner verification was rejected. Please resubmit your verification details to unlock hostel management.',
            default    => 'Your owner account is not verified yet. Complete owner verification to add and manage hostels.',
        };
        Response::error($msg, 403, ['owner_verification' => [$status]]);
    }

    public static function requestAccountVerification(PDO $pdo): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        $uid = (int)$owner['id'];
        $status = Helpers::ownerVerificationStatus($owner);

        if ($status === 'verified') {
            Response::error('Your hostel owner account is already verified.', 422);
        }
        if ($status === 'pending') {
            Response::error('Your verification request is already under review.', 422);
        }

        $b = !empty($_POST) ? $_POST : Request::body();
        $docsNote = trim((string)($b['docs_note'] ?? ''));
        $city = trim((string)($b['city'] ?? ''));
        $cnicInput = trim((string)($b['cnic'] ?? ''));

        $existingCnic = trim((string)($owner['cnic'] ?? ''));
        $finalCnic = $existingCnic;
        if ($cnicInput !== '') {
            if (!Helpers::isValidCnic($cnicInput)) {
                Response::error('Enter a valid 13-digit Pakistani CNIC (e.g. 12345-1234567-1).', 422, [
                    'cnic' => ['Enter a valid 13-digit CNIC number.'],
                ]);
            }
            $finalCnic = Helpers::normalizeCnic($cnicInput);
            $dup = $pdo->prepare('SELECT id FROM users WHERE cnic = ? AND id != ? AND deleted_at IS NULL LIMIT 1');
            $dup->execute([$finalCnic, $uid]);
            if ($dup->fetch()) {
                Response::error('This CNIC is already registered to another account.', 422, [
                    'cnic' => ['CNIC already registered.'],
                ]);
            }
        } elseif ($finalCnic === '') {
            Response::error('Please provide your 13-digit CNIC number for owner verification.', 422, [
                'cnic' => ['CNIC is required for owner verification.'],
            ]);
        }

        $existingFront = (string)($owner['cnic_front_path'] ?? '');
        $existingBack = (string)($owner['cnic_back_path'] ?? '');
        $hasNewFront = !empty($_FILES['cnic_front']) && ($_FILES['cnic_front']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE;
        $hasNewBack = !empty($_FILES['cnic_back']) && ($_FILES['cnic_back']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE;

        if (!$hasNewFront && $existingFront === '') {
            Response::error('Please upload a clear photo of your CNIC (front side) for owner verification.', 422, [
                'cnic_front' => ['CNIC front photo or PDF is required.'],
            ]);
        }

        $frontPath = $existingFront;
        $backPath = $existingBack;
        $newFrontSaved = null;
        $newBackSaved = null;
        if ($hasNewFront) {
            $savedFront = ImageUpload::savePrivateDocument($_FILES['cnic_front'], 'cnic', 'cnic_front');
            $frontPath = $savedFront['path'];
            $newFrontSaved = $frontPath;
        }
        if ($hasNewBack) {
            $savedBack = ImageUpload::savePrivateDocument($_FILES['cnic_back'], 'cnic', 'cnic_back');
            $backPath = $savedBack['path'];
            $newBackSaved = $backPath;
        }

        $finalNote = $docsNote !== '' ? mb_substr($docsNote, 0, 255) : 'CNIC uploaded for owner verification';

        $pdo->prepare(
            "UPDATE users
             SET cnic = ?,
                 cnic_front_path = NULLIF(?, ''),
                 cnic_back_path = NULLIF(?, ''),
                 cnic_uploaded_at = NOW(),
                 city_name = COALESCE(NULLIF(?, ''), city_name),
                 owner_verification_status = 'pending',
                 owner_verification_note = ?
             WHERE id = ?"
        )->execute([$finalCnic, $frontPath, $backPath, $city, $finalNote, $uid]);

        if ($newFrontSaved !== null && $existingFront !== '' && $existingFront !== $newFrontSaved) {
            ImageUpload::deletePrivateDocument($existingFront);
        }
        if ($newBackSaved !== null && $existingBack !== '' && $existingBack !== $newBackSaved) {
            ImageUpload::deletePrivateDocument($existingBack);
        }

        Helpers::audit(
            $pdo,
            null,
            'badge',
            'owner_verification_requested',
            'user',
            $uid,
            $owner['name'] . ' submitted CNIC for owner verification'
        );
        Helpers::notify(
            $pdo,
            $uid,
            'owner_verification_pending',
            'Verification under review',
            'Your CNIC has been received and is under admin review.'
        );

        $fresh = $pdo->prepare('SELECT * FROM users WHERE id = ?');
        $fresh->execute([$uid]);
        $userRow = $fresh->fetch();

        Response::json([
            'message' => 'CNIC submitted — our admin team is reviewing your verification.',
            'user'    => Helpers::serializeUser($userRow),
        ], 201);
    }

    public static function dashboard(PDO $pdo): never
    {
        $owner = Auth::requireUser($pdo, ['owner']);
        $ownerId = (int)$owner['id'];
        Helpers::ensureContactTrackingSchema($pdo);
        Helpers::ensureOwnerAndRoomSchema($pdo);

        $hStmt = $pdo->prepare("SELECT * FROM hostels WHERE owner_id = ? AND deleted_at IS NULL ORDER BY id ASC");
        $hStmt->execute([$ownerId]);
        $listings = $hStmt->fetchAll();

        $ids = array_map(fn($r) => (int)$r['id'], $listings);
        $roomConfigsMap = Helpers::fetchRoomConfigsMap($pdo, $ids);
        $facsMap = PublicHostelController::fetchFacilitiesMap($pdo, $ids);

        $totalViews = 0;
        $totalCallClicks = 0;
        $totalContactClicks = 0;
        $totalBeds = 0;
        $availBeds = 0;
        $totalSingleRooms = 0;
        $availSingleRooms = 0;
        $totalSharedRooms = 0;
        $totalSharedBeds = 0;
        $availSharedBeds = 0;
        $pendingListings = 0;
        $hasVerified = false;

        foreach ($listings as $l) {
            $hid = (int)$l['id'];
            $totalViews += (int)$l['views_count'];
            $totalCallClicks += (int)($l['call_clicks'] ?? 0);
            $totalContactClicks += (int)($l['contact_clicks'] ?? 0);
            $totalBeds += (int)$l['total_beds'];
            $availBeds += (int)$l['available_beds'];

            $summary = Helpers::buildRoomSummary($l, $roomConfigsMap[$hid] ?? [], $facsMap[$hid] ?? []);
            if ($summary['single_room'] !== null) {
                $totalSingleRooms += (int)$summary['single_room']['total_rooms'];
                $availSingleRooms += (int)$summary['single_room']['available_rooms'];
            }
            if ($summary['shared_room'] !== null) {
                $totalSharedRooms += (int)$summary['shared_room']['total_rooms'];
                $totalSharedBeds += (int)$summary['shared_room']['total_beds'];
                $availSharedBeds += (int)$summary['shared_room']['available_beds'];
            }

            if ($l['status'] === 'pending') {
                $pendingListings++;
            }
            if ((int)$l['is_verified'] === 1) {
                $hasVerified = true;
            }
        }
        $filledBeds = max(0, $totalBeds - $availBeds);
        $occupancy = $totalBeds > 0 ? (int)round(($filledBeds / $totalBeds) * 100) : 0;

        $appStats = $pdo->prepare(
            "SELECT
                SUM(CASE WHEN a.status = 'pending' THEN 1 ELSE 0 END) AS pending_apps,
                SUM(CASE WHEN a.status IN ('accepted','placed') THEN 1 ELSE 0 END) AS accepted_apps,
                COUNT(*) AS total_apps
             FROM applications a
             INNER JOIN hostels h ON h.id = a.hostel_id
             WHERE h.owner_id = ? AND h.deleted_at IS NULL"
        );
        $appStats->execute([$ownerId]);
        $as = $appStats->fetch() ?: ['pending_apps' => 0, 'accepted_apps' => 0, 'total_apps' => 0];

        $revStmt = $pdo->prepare(
            "SELECT ROUND(AVG(r.rating), 1) AS avg_rating, COUNT(*) AS review_count
             FROM reviews r
             INNER JOIN hostels h ON h.id = r.hostel_id
             WHERE h.owner_id = ? AND h.deleted_at IS NULL AND r.is_hidden = 0 AND r.status != 'hidden'"
        );
        $revStmt->execute([$ownerId]);
        $rv = $revStmt->fetch() ?: ['avg_rating' => null, 'review_count' => 0];

        $ownerVerifStatus = Helpers::ownerVerificationStatus($owner);

        Response::json([
            'dashboard' => [
                'views'                     => $totalViews,
                'call_clicks'               => $totalCallClicks,
                'contact_clicks'            => $totalContactClicks,
                'pending_apps'              => (int)$as['pending_apps'],
                'accepted_apps'             => (int)$as['accepted_apps'],
                'total_apps'                => (int)$as['total_apps'],
                'total_listings'            => count($listings),
                'pending_listings'          => $pendingListings,
                'total_rooms'               => $totalSingleRooms + $totalSharedRooms,
                'total_single_rooms'        => $totalSingleRooms,
                'available_single_rooms'    => $availSingleRooms,
                'occupied_single_rooms'     => max(0, $totalSingleRooms - $availSingleRooms),
                'total_shared_rooms'        => $totalSharedRooms,
                'total_shared_beds'         => $totalSharedBeds,
                'available_shared_beds'     => $availSharedBeds,
                'occupied_shared_beds'      => max(0, $totalSharedBeds - $availSharedBeds),
                'available_rooms'           => $availSingleRooms,
                'available_beds'            => $availSharedBeds,
                'beds_total'                => $totalBeds,
                'beds_filled'               => $filledBeds,
                'occupancy_percent'         => $occupancy,
                'commission_due'            => 0,
                'commission_fee'            => 0,
                'has_verified_hostel'       => $hasVerified,
                'owner_verification_status' => $ownerVerifStatus,
                'owner_verification_note'   => (string)($owner['owner_verification_note'] ?? ''),
                'email_verified'            => !empty($owner['email_verified_at']),
                'avg_rating'                => $rv['avg_rating'] !== null ? (float)$rv['avg_rating'] : 0.0,
                'reviews_count'             => (int)$rv['review_count'],
                'primary_hostel_name'       => $listings[0]['name'] ?? '',
                'primary_hostel_area'       => $listings[0]['area'] ?? '',
            ],
        ]);
    }

    public static function myHostels(PDO $pdo): never
    {
        $owner = Auth::requireUser($pdo, ['owner']);
        Helpers::ensureContactTrackingSchema($pdo);
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $stmt = $pdo->prepare(
            "SELECT h.*, c.name AS city_name
             FROM hostels h
             INNER JOIN cities c ON c.id = h.city_id
             WHERE h.owner_id = ? AND h.deleted_at IS NULL
             ORDER BY h.created_at DESC"
        );
        $stmt->execute([(int)$owner['id']]);
        $rows = $stmt->fetchAll();

        $ids = array_map(fn($r) => (int)$r['id'], $rows);
        $imgs = PublicHostelController::fetchImagesMap($pdo, $ids);
        $facs = PublicHostelController::fetchFacilitiesMap($pdo, $ids);
        $roomConfigs = Helpers::fetchRoomConfigsMap($pdo, $ids);

        $verifMap = [];
        $promoMap = [];
        if (!empty($ids)) {
            $in = implode(',', array_fill(0, count($ids), '?'));
            $vSt = $pdo->prepare("SELECT hostel_id, status FROM verification_requests WHERE hostel_id IN ($in) ORDER BY id DESC");
            $vSt->execute($ids);
            foreach ($vSt->fetchAll() as $vr) {
                $hid = (int)$vr['hostel_id'];
                if (!isset($verifMap[$hid])) {
                    $verifMap[$hid] = $vr['status'];
                }
            }
            $pSt = $pdo->prepare("SELECT hostel_id, plan_label, status, ends_at FROM promotions WHERE hostel_id IN ($in) ORDER BY id DESC");
            $pSt->execute($ids);
            foreach ($pSt->fetchAll() as $pr) {
                $hid = (int)$pr['hostel_id'];
                if (!isset($promoMap[$hid])) {
                    $promoMap[$hid] = $pr;
                }
            }
        }

        Response::json([
            'data' => array_map(function ($r) use ($imgs, $facs, $roomConfigs, $verifMap, $promoMap) {
                $id = (int)$r['id'];
                $photos = $imgs[$id] ?? [Helpers::imageUrl(null)];
                $promo = $promoMap[$id] ?? null;
                $legacyFacs = $facs[$id] ?? [];
                $roomSummary = Helpers::buildRoomSummary($r, $roomConfigs[$id] ?? [], $legacyFacs);
                return [
                    'id'                  => $id,
                    'name'                => $r['name'],
                    'city'                => $r['city_name'],
                    'area'                => $r['area'],
                    'address'             => $r['address'],
                    'latitude'            => $r['latitude'] !== null ? (float)$r['latitude'] : null,
                    'longitude'           => $r['longitude'] !== null ? (float)$r['longitude'] : null,
                    'price_per_month'     => (int)$r['price_per_month'],
                    'room_type'           => $roomSummary['room_type'],
                    'room_types'          => $roomSummary['room_types'],
                    'single_room'         => $roomSummary['single_room'],
                    'double_room'         => $roomSummary['double_room'],
                    'shared_room'         => $roomSummary['shared_room'],
                    'dorm_room'           => $roomSummary['dorm_room'],
                    'room_type_code'      => $r['room_type'],
                    'gender'              => $r['gender'],
                    'type'                => Helpers::genderLabel($r['gender']),
                    'total_beds'          => (int)$r['total_beds'],
                    'available_beds'      => (int)$r['available_beds'],
                    'beds_filled'         => max(0, (int)$r['total_beds'] - (int)$r['available_beds']),
                    'status'              => $r['status'],
                    'rejection_reason'    => $r['rejection_reason'],
                    'is_verified'         => (bool)$r['is_verified'],
                    'verification_status' => (bool)$r['is_verified'] ? 'approved' : ($verifMap[$id] ?? 'none'),
                    'has_document'        => !empty($r['document_path']),
                    'document_status'     => (string)($r['document_status'] ?? 'none'),
                    'document_note'       => (string)($r['document_note'] ?? ''),
                    'document_mime'       => (string)($r['document_mime'] ?? ''),
                    'document_uploaded_at'=> $r['document_uploaded_at'] ?? null,
                    'document_reviewed_at'=> $r['document_reviewed_at'] ?? null,
                    'promotion_status'    => $promo ? $promo['status'] : 'none',
                    'promotion_plan'      => $promo ? $promo['plan_label'] : '',
                    'views_count'         => (int)$r['views_count'],
                    'call_clicks'         => (int)($r['call_clicks'] ?? 0),
                    'contact_clicks'      => (int)($r['contact_clicks'] ?? 0),
                    'description'         => $r['description'],
                    'facilities'          => $legacyFacs,
                    'photos'              => $photos,
                    'cover_photo'         => $photos[0],
                ];
            }, $rows),
        ]);
    }

    public static function createHostel(PDO $pdo): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        self::requireVerifiedOwner($owner);

        // Support multipart/form-data (`payload` JSON string + required `document` file) or JSON
        $b = [];
        if (isset($_POST['payload']) && is_string($_POST['payload'])) {
            $decoded = json_decode($_POST['payload'], true);
            if (is_array($decoded)) {
                $b = $decoded;
            }
        } elseif (!empty($_POST)) {
            $b = $_POST;
        } else {
            $b = Request::body();
        }
        if (empty($b) && empty($_FILES)) {
            Response::error('Upload failed or document exceeds 8 MB.', 422, [
                'document' => ['Please upload a valid hostel document (max 8 MB).'],
            ]);
        }

        $validated = self::validateHostelPayload($pdo, $b, null);

        if (empty($_FILES['document']) || ($_FILES['document']['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) {
            Response::error('Please upload a hostel verification document (ownership deed, rent agreement, utility bill, or registration).', 422, [
                'document' => ['Hostel document is required when adding a hostel.'],
            ]);
        }
        $savedDoc = ImageUpload::savePrivateDocument($_FILES['document'], 'hostel_docs', 'document');

        // Hostel goes LIVE immediately while the uploaded document waits for admin review
        $initialStatus = 'approved';

        $pdo->beginTransaction();
        try {
            [$defaultLat, $defaultLng] = Helpers::defaultCoordsForCityArea($validated['city_name'], $validated['area']);
            $lat = $validated['latitude'] ?? $defaultLat;
            $lng = $validated['longitude'] ?? $defaultLng;
            $ins = $pdo->prepare(
                "INSERT INTO hostels (
                    owner_id, city_id, name, area, address, latitude, longitude, description,
                    price_per_month, room_type, gender, total_beds, available_beds, status,
                    document_path, document_mime, document_status, document_uploaded_at
                 ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', NOW())"
            );
            $ins->execute([
                (int)$owner['id'],
                $validated['city_id'],
                $validated['name'],
                $validated['area'],
                $validated['address'],
                $lat,
                $lng,
                $validated['description'],
                $validated['price_per_month'],
                $validated['room_type'],
                $validated['gender'],
                $validated['total_beds'],
                $validated['available_beds'],
                $initialStatus,
                $savedDoc['path'],
                $savedDoc['mime'],
            ]);

            $hostelId = (int)$pdo->lastInsertId();
            self::syncRoomConfigs($pdo, $hostelId, $validated['room_configs']);
            self::syncFacilities($pdo, $hostelId, $validated['facilities']);

            $coverPath = trim((string)($b['cover_photo_path'] ?? 'uploads/hostels/hostel_01.jpg'));
            if (!str_starts_with($coverPath, 'uploads/hostels/')) {
                $coverPath = 'uploads/hostels/hostel_01.jpg';
            }
            $pdo->prepare('INSERT INTO hostel_images (hostel_id, path, sort_order, is_cover) VALUES (?, ?, 0, 1)')
                ->execute([$hostelId, $coverPath]);

            $pdo->commit();
        } catch (Throwable $e) {
            $pdo->rollBack();
            @unlink(dirname(__DIR__, 2) . '/' . $savedDoc['path']);
            throw $e;
        }

        Helpers::audit($pdo, null, 'file', 'listing_published_doc_pending', 'hostel', $hostelId, $owner['name'] . ' published ' . $validated['name'] . ' (live) — hostel document pending admin review');

        Response::json([
            'id'              => $hostelId,
            'status'          => $initialStatus,
            'document_status' => 'pending',
            'has_document'    => true,
            'name'            => $validated['name'],
            'area'            => $validated['area'],
            'city'            => $validated['city_name'],
            'latitude'        => $lat,
            'longitude'       => $lng,
            'price_per_month' => $validated['price_per_month'],
            'room_type'       => $validated['room_type_label'],
            'room_types'      => array_keys($validated['room_configs']),
            'available_beds'  => $validated['available_beds'],
        ], 201);
    }

    public static function updateHostel(PDO $pdo, int $hostelId): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        self::requireVerifiedOwner($owner);
        $h = self::requireOwnedHostel($pdo, (int)$owner['id'], $hostelId);
        $b = Request::body();
        $validated = self::validateHostelPayload($pdo, $b, $hostelId);

        $settings = Helpers::settings($pdo);
        $nextStatus = $h['status'] === 'rejected'
            ? ($settings['auto_approve_listings'] ? 'approved' : 'pending')
            : $h['status'];

        $nextLat = $validated['latitude'] ?? ($h['latitude'] !== null ? (float)$h['latitude'] : null);
        $nextLng = $validated['longitude'] ?? ($h['longitude'] !== null ? (float)$h['longitude'] : null);
        if ($nextLat === null || $nextLng === null) {
            [$nextLat, $nextLng] = Helpers::defaultCoordsForCityArea($validated['city_name'], $validated['area']);
        }

        $pdo->beginTransaction();
        try {
            $upd = $pdo->prepare(
                'UPDATE hostels SET city_id = ?, name = ?, area = ?, address = ?, latitude = ?, longitude = ?, description = ?, price_per_month = ?, room_type = ?, gender = ?, total_beds = ?, available_beds = ?, status = ?, rejection_reason = NULL
                 WHERE id = ? AND owner_id = ?'
            );
            $upd->execute([
                $validated['city_id'],
                $validated['name'],
                $validated['area'],
                $validated['address'],
                $nextLat,
                $nextLng,
                $validated['description'],
                $validated['price_per_month'],
                $validated['room_type'],
                $validated['gender'],
                $validated['total_beds'],
                $validated['available_beds'],
                $nextStatus,
                $hostelId,
                (int)$owner['id'],
            ]);

            self::syncRoomConfigs($pdo, $hostelId, $validated['room_configs']);
            self::syncFacilities($pdo, $hostelId, $validated['facilities']);
            $pdo->commit();
        } catch (Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }

        Response::json([
            'id'        => $hostelId,
            'status'    => $nextStatus,
            'latitude'  => $nextLat,
            'longitude' => $nextLng,
            'message'   => 'Changes saved for ' . $validated['name'],
        ]);
    }

    public static function deleteHostel(PDO $pdo, int $hostelId): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        self::requireVerifiedOwner($owner);
        self::requireOwnedHostel($pdo, (int)$owner['id'], $hostelId);
        $pdo->prepare('UPDATE hostels SET deleted_at = NOW() WHERE id = ? AND owner_id = ?')
            ->execute([$hostelId, (int)$owner['id']]);
        Response::json(['message' => 'Listing deleted']);
    }

    public static function togglePause(PDO $pdo, int $hostelId, bool $pause): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        self::requireVerifiedOwner($owner);
        $h = self::requireOwnedHostel($pdo, (int)$owner['id'], $hostelId);

        if ($pause && $h['status'] !== 'approved') {
            Response::error('Only approved listings can be paused.', 422);
        }
        if (!$pause && $h['status'] !== 'paused') {
            Response::error('Only paused listings can be resumed.', 422);
        }

        $next = $pause ? 'paused' : 'approved';
        $pdo->prepare('UPDATE hostels SET status = ? WHERE id = ?')->execute([$next, $hostelId]);
        Response::json([
            'id'      => $hostelId,
            'status'  => $next,
            'message' => $pause ? $h['name'] . ' paused — hidden from seekers' : $h['name'] . ' is live again',
        ]);
    }

    public static function uploadImage(PDO $pdo, int $hostelId): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        self::requireVerifiedOwner($owner);
        self::requireOwnedHostel($pdo, (int)$owner['id'], $hostelId);

        if (empty($_FILES['image'])) {
            Response::error('No image file uploaded.', 422, ['image' => ['Please select an image to upload.']]);
        }
        $relPath = ImageUpload::saveHostelImage($_FILES['image']);
        $isCover = !empty($_POST['is_cover']) ? 1 : 0;
        if ($isCover) {
            $pdo->prepare('UPDATE hostel_images SET is_cover = 0 WHERE hostel_id = ?')->execute([$hostelId]);
        }
        $order = (int)$pdo->query("SELECT COALESCE(MAX(sort_order), -1) + 1 FROM hostel_images WHERE hostel_id = $hostelId")->fetchColumn();
        $pdo->prepare('INSERT INTO hostel_images (hostel_id, path, sort_order, is_cover) VALUES (?, ?, ?, ?)')
            ->execute([$hostelId, $relPath, $order, $isCover]);

        Response::json([
            'path' => $relPath,
            'url'  => Helpers::imageUrl($relPath),
        ], 201);
    }

    public static function uploadHostelDocument(PDO $pdo, int $hostelId): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        self::requireVerifiedOwner($owner);
        $h = self::requireOwnedHostel($pdo, (int)$owner['id'], $hostelId);

        if (empty($_FILES['document']) || ($_FILES['document']['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) {
            Response::error('Please choose a hostel document to upload.', 422, ['document' => ['Document file is required.']]);
        }
        $oldDocPath = (string)($h['document_path'] ?? '');
        $saved = ImageUpload::savePrivateDocument($_FILES['document'], 'hostel_docs', 'document');
        $pdo->prepare(
            "UPDATE hostels
             SET document_path = ?,
                 document_mime = ?,
                 document_status = 'pending',
                 document_note = NULL,
                 document_uploaded_at = NOW(),
                 document_reviewed_at = NULL,
                 document_reviewed_by = NULL
             WHERE id = ? AND owner_id = ?"
        )->execute([$saved['path'], $saved['mime'], $hostelId, (int)$owner['id']]);
        if ($oldDocPath !== '' && $oldDocPath !== $saved['path']) {
            ImageUpload::deletePrivateDocument($oldDocPath);
        }

        Helpers::audit($pdo, null, 'file', 'hostel_doc_uploaded', 'hostel', $hostelId, $owner['name'] . ' uploaded a hostel document for ' . $h['name'] . ' (pending admin review)');
        Response::json([
            'document_status' => 'pending',
            'has_document'    => true,
            'message'         => 'Document uploaded — pending admin review. Your hostel remains live.',
        ], 201);
    }

    public static function viewOwnCnicDocument(PDO $pdo, string $side): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        $path = $side === 'back' ? ($owner['cnic_back_path'] ?? null) : ($owner['cnic_front_path'] ?? null);
        ImageUpload::streamPrivateDocument($path);
    }

    public static function viewOwnHostelDocument(PDO $pdo, int $hostelId): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        $h = self::requireOwnedHostel($pdo, (int)$owner['id'], $hostelId);
        ImageUpload::streamPrivateDocument($h['document_path'] ?? null, (string)($h['document_mime'] ?? ''));
    }

    public static function applications(PDO $pdo): never
    {
        $owner = Auth::requireUser($pdo, ['owner']);
        $stmt = $pdo->prepare(
            "SELECT a.*, h.name AS hostel_name, h.room_type
             FROM applications a
             INNER JOIN hostels h ON h.id = a.hostel_id
             WHERE h.owner_id = ?
             ORDER BY a.created_at DESC"
        );
        $stmt->execute([(int)$owner['id']]);
        $rows = $stmt->fetchAll();

        $settings = Helpers::settings($pdo);

        Response::json([
            'commission_fee' => $settings['commission_fee'],
            'data' => array_map(function ($r) {
                $detailLabel = match ($r['seeker_type']) {
                    'working' => 'Organization / company',
                    'other'   => 'Reason for stay / occupation',
                    default   => 'University / college',
                };
                $detail = match ($r['seeker_type']) {
                    'working' => $r['organization'] ?? '',
                    'other'   => $r['stay_reason'] ?? '',
                    default   => $r['university'] ?? '',
                };
                $extraLabel = match ($r['seeker_type']) {
                    'working' => 'Job / designation',
                    'student' => 'Course / year',
                    default   => '',
                };
                $extra = match ($r['seeker_type']) {
                    'working' => $r['designation'] ?? '',
                    'student' => $r['course'] ?? '',
                    default   => '',
                };
                $accomLabel = match ($r['accommodation_type'] ?? null) {
                    'single' => 'Single room',
                    'shared' => 'Shared room',
                    default  => Helpers::roomTypeLabel($r['room_type']) . ' room',
                };
                return [
                    'id'                => (int)$r['id'],
                    'reference'         => $r['reference'],
                    'seeker_id'         => (int)$r['seeker_id'],
                    'name'              => $r['applicant_name'],
                    'phone'             => $r['applicant_phone'],
                    'seeker_type'       => $r['seeker_type'],
                    'seeker_type_label' => Helpers::seekerTypeLabel($r['seeker_type']),
                    'detail_label'      => $detailLabel,
                    'detail'            => $detail,
                    'extra_label'       => $extraLabel,
                    'extra'             => $extra,
                    'hostel_id'         => (int)$r['hostel_id'],
                    'hostel_name'       => $r['hostel_name'],
                    'room_type'         => $accomLabel,
                    'move_in_month'     => $r['move_in_month'],
                    'applied'           => Helpers::formatRelativeTime($r['created_at']),
                    'status'            => $r['status'],
                ];
            }, $rows),
        ]);
    }

    public static function decideApplication(PDO $pdo, int $appId, bool $accept): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        self::requireVerifiedOwner($owner);
        $stmt = $pdo->prepare(
            "SELECT a.*, h.owner_id, h.name AS hostel_name, h.available_beds, h.room_type AS hostel_room_type
             FROM applications a
             INNER JOIN hostels h ON h.id = a.hostel_id
             WHERE a.id = ? LIMIT 1"
        );
        $stmt->execute([$appId]);
        $app = $stmt->fetch();

        if (!$app || (int)$app['owner_id'] !== (int)$owner['id']) {
            Response::error('Application not found.', 404);
        }
        if ($app['status'] !== 'pending') {
            Response::error('This application has already been decided.', 422);
        }

        $pdo->beginTransaction();
        try {
            $newStatus = $accept ? 'accepted' : 'rejected';
            $hostelId = (int)$app['hostel_id'];

            if ($accept) {
                $accomType = $app['accommodation_type'] ?? null;
                if (!$accomType) {
                    $accomType = ($app['hostel_room_type'] === 'single') ? 'single' : 'shared';
                }

                $cfgSt = $pdo->prepare('SELECT * FROM hostel_room_configs WHERE hostel_id = ? AND accommodation_type = ? LIMIT 1');
                $cfgSt->execute([$hostelId, $accomType]);
                $cfg = $cfgSt->fetch();
                if ($cfg) {
                    if ($accomType === 'single') {
                        if ((int)$cfg['available_rooms'] <= 0) {
                            $pdo->rollBack();
                            Response::error('No single rooms are currently available in this hostel.', 422);
                        }
                        $pdo->prepare('UPDATE hostel_room_configs SET available_rooms = GREATEST(0, available_rooms - 1), available_beds = GREATEST(0, available_beds - 1) WHERE id = ?')
                            ->execute([(int)$cfg['id']]);
                    } else {
                        if ((int)$cfg['available_beds'] <= 0) {
                            $pdo->rollBack();
                            Response::error('No shared beds are currently available in this hostel.', 422);
                        }
                        $pdo->prepare('UPDATE hostel_room_configs SET available_beds = GREATEST(0, available_beds - 1) WHERE id = ?')
                            ->execute([(int)$cfg['id']]);
                    }
                }

                $pdo->prepare('UPDATE applications SET status = ?, decided_at = NOW() WHERE id = ?')
                    ->execute([$newStatus, $appId]);
                $pdo->prepare('UPDATE hostels SET available_beds = GREATEST(0, available_beds - 1) WHERE id = ?')
                    ->execute([$hostelId]);

                Helpers::audit($pdo, null, 'check', 'placement_accepted', 'application', $appId, 'Application #' . $appId . ' (' . $app['applicant_name'] . ') accepted for ' . $app['hostel_name']);
                Helpers::notify($pdo, (int)$app['seeker_id'], 'application_accepted', 'Application accepted!', 'Your application for ' . $app['hostel_name'] . ' has been accepted.');
            } else {
                $pdo->prepare('UPDATE applications SET status = ?, decided_at = NOW() WHERE id = ?')
                    ->execute([$newStatus, $appId]);
                Helpers::notify($pdo, (int)$app['seeker_id'], 'application_rejected', 'Application update', 'Your application for ' . $app['hostel_name'] . ' was not accepted.');
            }

            $pdo->commit();
            Response::json([
                'id'      => $appId,
                'status'  => $newStatus,
                'message' => $accept
                    ? 'Accepted ' . $app['applicant_name'] . ' — placement confirmed'
                    : 'Application from ' . $app['applicant_name'] . ' rejected',
            ]);
        } catch (Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }
    }

    public static function requestVerification(PDO $pdo, int $hostelId): never
    {
        $owner = Auth::requireUser($pdo, ['owner']);
        $h = self::requireOwnedHostel($pdo, (int)$owner['id'], $hostelId);
        if ((int)$h['is_verified'] === 1) {
            Response::error($h['name'] . ' is already verified.', 422);
        }
        $dup = $pdo->prepare("SELECT id FROM verification_requests WHERE hostel_id = ? AND status = 'pending' LIMIT 1");
        $dup->execute([$hostelId]);
        if ($dup->fetch()) {
            Response::error('A verification request is already pending for ' . $h['name'] . '.', 422);
        }
        $b = Request::body();
        $docs = trim((string)($b['docs_note'] ?? 'CNIC + ownership proof'));

        $settings = Helpers::settings($pdo);
        $price = (int)$settings['verification_price'];

        $nextPay = (int)$pdo->query('SELECT COALESCE(MAX(id), 1042) + 1 FROM payments')->fetchColumn();
        $payRef = 'PAY-' . $nextPay;
        $pdo->prepare(
            'INSERT INTO payments (reference, payer_id, type, hostel_id, detail, amount, status, due_date)
             VALUES (?, ?, "verification", ?, ?, ?, "due", DATE_ADD(CURDATE(), INTERVAL 7 DAY))'
        )->execute([$payRef, (int)$owner['id'], $hostelId, $h['name'] . ' badge', $price]);
        $payId = (int)$pdo->lastInsertId();

        $pdo->prepare(
            'INSERT INTO verification_requests (hostel_id, owner_id, payment_id, docs_note, status) VALUES (?, ?, ?, ?, "pending")'
        )->execute([$hostelId, (int)$owner['id'], $payId, $docs]);

        Helpers::audit($pdo, null, 'badge', 'verification_requested', 'hostel', $hostelId, $owner['name'] . ' requested Verified badge for ' . $h['name']);

        Response::json([
            'message' => 'Request received — our team will contact you',
            'amount'  => $price,
        ], 201);
    }

    public static function promoteHostel(PDO $pdo, int $hostelId): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $owner = Auth::requireUser($pdo, ['owner']);
        self::requireVerifiedOwner($owner);
        $h = self::requireOwnedHostel($pdo, (int)$owner['id'], $hostelId);
        $b = Request::body();
        $plan = (string)($b['plan'] ?? 'promo7');

        $settings = Helpers::settings($pdo);
        $is30 = ($plan === 'promo30' || (int)($b['days'] ?? 0) >= 30);
        $days = $is30 ? (int)$settings['promotion_days_30d'] : (int)$settings['promotion_days'];
        $price = $is30 ? (int)$settings['promotion_price_30d'] : (int)$settings['promotion_price'];
        $label = 'Featured — ' . $days . ' days';

        $nextPay = (int)$pdo->query('SELECT COALESCE(MAX(id), 1042) + 1 FROM payments')->fetchColumn();
        $payRef = 'PAY-' . $nextPay;
        $pdo->prepare(
            'INSERT INTO payments (reference, payer_id, type, hostel_id, detail, amount, status, due_date)
             VALUES (?, ?, "promotion", ?, ?, ?, "due", DATE_ADD(CURDATE(), INTERVAL 7 DAY))'
        )->execute([$payRef, (int)$owner['id'], $hostelId, $h['name'] . ' — ' . $days . ' days featured', $price]);
        $payId = (int)$pdo->lastInsertId();

        $pdo->prepare(
            'INSERT INTO promotions (hostel_id, payment_id, plan_label, starts_at, ends_at, status)
             VALUES (?, ?, ?, NOW(), DATE_ADD(NOW(), INTERVAL ? DAY), "active")'
        )->execute([$hostelId, $payId, $label, $days]);

        $pdo->prepare('UPDATE hostels SET promoted_until = DATE_ADD(NOW(), INTERVAL ? DAY) WHERE id = ?')
            ->execute([$days, $hostelId]);

        Helpers::audit($pdo, null, 'mega', 'promotion_requested', 'hostel', $hostelId, $owner['name'] . ' requested ' . $label . ' for ' . $h['name']);

        Response::json([
            'message' => 'Request received — our team will contact you',
            'plan'    => $label,
            'amount'  => $price,
        ], 201);
    }

    private static function requireOwnedHostel(PDO $pdo, int $ownerId, int $hostelId): array
    {
        $st = $pdo->prepare('SELECT * FROM hostels WHERE id = ? AND owner_id = ? AND deleted_at IS NULL LIMIT 1');
        $st->execute([$hostelId, $ownerId]);
        $h = $st->fetch();
        if (!$h) {
            Response::error('Hostel not found or access denied.', 404);
        }
        return $h;
    }

    private static function normalizeRoomFacilities(array $raw): array
    {
        $clean = [];
        foreach ($raw as $item) {
            $s = trim((string)$item);
            if ($s !== '' && !in_array($s, $clean, true)) {
                $clean[] = $s;
            }
        }
        // Enforce mutual exclusivity between Attached Bathroom and Shared Bathroom within one room config
        if (in_array('Attached Bathroom', $clean, true) && in_array('Shared Bathroom', $clean, true)) {
            $clean = array_values(array_filter($clean, fn($x) => $x !== 'Shared Bathroom'));
        }
        return $clean;
    }

    private static function validateHostelPayload(PDO $pdo, array $b, ?int $editingHostelId = null): array
    {
        $name = trim((string)($b['name'] ?? ''));
        $cityName = trim((string)($b['city'] ?? ''));
        $area = trim((string)($b['area'] ?? ''));
        $address = trim((string)($b['address'] ?? $area));
        $genderInput = (string)($b['gender'] ?? ($b['type'] ?? ''));
        $desc = trim((string)($b['description'] ?? ($b['desc'] ?? '')));

        $errors = [];
        if (mb_strlen($name) < 3) $errors['name'] = ['Please enter the hostel name.'];
        if ($cityName === '') $errors['city'] = ['Please select the city.'];
        if (mb_strlen($area) < 2) $errors['area'] = ['Please enter the area or sector.'];
        if ($genderInput === '') $errors['gender'] = ['Please select boys or girls hostel.'];
        if (mb_strlen($desc) < 20) $errors['description'] = ['Please write a short description (at least 20 characters).'];

        $latRaw = $b['latitude'] ?? null;
        $lngRaw = $b['longitude'] ?? null;
        $latVal = ($latRaw !== null && $latRaw !== '' && is_numeric($latRaw)) ? (float)$latRaw : null;
        $lngVal = ($lngRaw !== null && $lngRaw !== '' && is_numeric($lngRaw)) ? (float)$lngRaw : null;
        if (($latVal !== null) !== ($lngVal !== null)) {
            $errors['location'] = ['Both latitude and longitude are required when pinning location.'];
        } elseif ($latVal !== null && ($latVal < -90 || $latVal > 90 || $lngVal < -180 || $lngVal > 180)) {
            $errors['location'] = ['Pinned map coordinates are out of range.'];
        }

        $cityRow = null;
        if ($cityName !== '') {
            $cleanCity = mb_substr(preg_replace('/\s+/', ' ', $cityName) ?? $cityName, 0, 80);
            $cs = $pdo->prepare('SELECT id, name FROM cities WHERE LOWER(name) = LOWER(?) LIMIT 1');
            $cs->execute([$cleanCity]);
            $cityRow = $cs->fetch();
            if (!$cityRow) {
                // Dynamically register any Pakistani city selected from the live map / geocoder
                $maxSort = (int)($pdo->query('SELECT COALESCE(MAX(sort_order), 10) FROM cities')->fetchColumn() ?: 10);
                try {
                    $pdo->prepare('INSERT INTO cities (name, is_active, sort_order) VALUES (?, 1, ?)')
                        ->execute([$cleanCity, $maxSort + 1]);
                } catch (Throwable) {
                    // Concurrent insert
                }
                $cs->execute([$cleanCity]);
                $cityRow = $cs->fetch();
            }
            if (!$cityRow) {
                $errors['city'] = ['Could not resolve city name.'];
            }
        }

        // Parse multi-room configurations (new format) OR fall back to legacy single-room fields
        $roomConfigs = [];
        $hasRoomConfigsInput = isset($b['room_configs']) && is_array($b['room_configs']);

        if ($hasRoomConfigsInput) {
            $rc = $b['room_configs'];
            $singleIn = isset($rc['single']) && is_array($rc['single']) ? $rc['single'] : null;
            $doubleIn = isset($rc['double']) && is_array($rc['double']) ? $rc['double'] : null;
            $sharedIn = isset($rc['shared']) && is_array($rc['shared']) ? $rc['shared'] : null;
            $dormIn   = isset($rc['dorm']) && is_array($rc['dorm']) ? $rc['dorm'] : null;

            if ($singleIn === null && $doubleIn === null && $sharedIn === null && $dormIn === null) {
                $errors['room_types'] = ['Select at least one accommodation type (Single, Double, Shared, or Dormitory).'];
            }

            if ($doubleIn !== null) {
                $dTotal = (int)($doubleIn['total_rooms'] ?? -1);
                $dAvail = (int)($doubleIn['available_rooms'] ?? -1);
                $dRent = (int)($doubleIn['monthly_rent'] ?? 0);
                $dFacs = self::normalizeRoomFacilities(is_array($doubleIn['facilities'] ?? null) ? $doubleIn['facilities'] : []);
                if ($dTotal < 1 || $dTotal > 500) {
                    $errors['double_total_rooms'] = ['Enter total double rooms (1 to 500).'];
                }
                if ($dAvail < 0) {
                    $errors['double_available_rooms'] = ['Available double rooms cannot be negative.'];
                } elseif ($dTotal >= 1 && $dAvail > $dTotal) {
                    $errors['double_available_rooms'] = ['Available double rooms cannot exceed total double rooms.'];
                }
                if ($dRent < 1000 || $dRent > 500000) {
                    $errors['double_monthly_rent'] = ['Enter a valid monthly rent per double room (Rs 1,000 – Rs 500,000).'];
                }
                $roomConfigs['double'] = [
                    'accommodation_type' => 'double',
                    'total_rooms'        => max(0, $dTotal),
                    'available_rooms'    => max(0, $dAvail),
                    'total_beds'         => max(0, $dTotal) * 2,
                    'available_beds'     => max(0, $dAvail) * 2,
                    'beds_per_room'      => 2,
                    'monthly_rent'       => $dRent,
                    'facilities'         => $dFacs,
                ];
            }

            if ($dormIn !== null) {
                $dmTotal = (int)($dormIn['total_beds'] ?? -1);
                $dmAvail = (int)($dormIn['available_beds'] ?? -1);
                $dmRent = (int)($dormIn['monthly_rent'] ?? 0);
                $dmFacs = self::normalizeRoomFacilities(is_array($dormIn['facilities'] ?? null) ? $dormIn['facilities'] : []);
                if ($dmTotal < 1 || $dmTotal > 2000) {
                    $errors['dorm_total_beds'] = ['Enter total dormitory beds (1 to 2,000).'];
                }
                if ($dmAvail < 0) {
                    $errors['dorm_available_beds'] = ['Available dormitory beds cannot be negative.'];
                } elseif ($dmTotal >= 1 && $dmAvail > $dmTotal) {
                    $errors['dorm_available_beds'] = ['Available dormitory beds cannot exceed total dormitory beds.'];
                }
                if ($dmRent < 1000 || $dmRent > 500000) {
                    $errors['dorm_monthly_rent'] = ['Enter a valid monthly rent per dormitory bed (Rs 1,000 – Rs 500,000).'];
                }
                $roomConfigs['dorm'] = [
                    'accommodation_type' => 'dorm',
                    'total_rooms'        => 0,
                    'available_rooms'    => 0,
                    'total_beds'         => max(0, $dmTotal),
                    'available_beds'     => max(0, $dmAvail),
                    'beds_per_room'      => null,
                    'monthly_rent'       => $dmRent,
                    'facilities'         => $dmFacs,
                ];
            }

            if ($singleIn !== null) {
                $sTotal = (int)($singleIn['total_rooms'] ?? -1);
                $sAvail = (int)($singleIn['available_rooms'] ?? -1);
                $sRent = (int)($singleIn['monthly_rent'] ?? 0);
                $sFacs = self::normalizeRoomFacilities(is_array($singleIn['facilities'] ?? null) ? $singleIn['facilities'] : []);

                if ($sTotal < 1 || $sTotal > 500) {
                    $errors['single_total_rooms'] = ['Enter total single rooms (1 to 500).'];
                }
                if ($sAvail < 0) {
                    $errors['single_available_rooms'] = ['Available single rooms cannot be negative.'];
                } elseif ($sTotal >= 1 && $sAvail > $sTotal) {
                    $errors['single_available_rooms'] = ['Available single rooms cannot exceed total single rooms.'];
                }
                if ($sRent < 1000 || $sRent > 500000) {
                    $errors['single_monthly_rent'] = ['Enter a valid monthly rent per single room (Rs 1,000 – Rs 500,000).'];
                }

                $roomConfigs['single'] = [
                    'accommodation_type' => 'single',
                    'total_rooms'        => max(0, $sTotal),
                    'available_rooms'    => max(0, $sAvail),
                    'total_beds'         => max(0, $sTotal),
                    'available_beds'     => max(0, $sAvail),
                    'beds_per_room'      => 1,
                    'monthly_rent'       => $sRent,
                    'facilities'         => $sFacs,
                ];
            }

            if ($sharedIn !== null) {
                $shTotalBeds = (int)($sharedIn['total_beds'] ?? -1);
                $shAvailBeds = (int)($sharedIn['available_beds'] ?? -1);
                $shRent = (int)($sharedIn['monthly_rent'] ?? 0);
                $shRooms = isset($sharedIn['total_rooms']) && $sharedIn['total_rooms'] !== '' && $sharedIn['total_rooms'] !== null
                    ? (int)$sharedIn['total_rooms']
                    : 0;
                $shBedsPerRoom = isset($sharedIn['beds_per_room']) && $sharedIn['beds_per_room'] !== '' && $sharedIn['beds_per_room'] !== null
                    ? (int)$sharedIn['beds_per_room']
                    : null;
                $shFacs = self::normalizeRoomFacilities(is_array($sharedIn['facilities'] ?? null) ? $sharedIn['facilities'] : []);

                if ($shTotalBeds < 1 || $shTotalBeds > 2000) {
                    $errors['shared_total_beds'] = ['Enter total shared beds (1 to 2,000).'];
                }
                if ($shAvailBeds < 0) {
                    $errors['shared_available_beds'] = ['Available beds cannot be negative.'];
                } elseif ($shTotalBeds >= 1 && $shAvailBeds > $shTotalBeds) {
                    $errors['shared_available_beds'] = ['Available beds cannot exceed total beds.'];
                }
                if ($shRent < 1000 || $shRent > 500000) {
                    $errors['shared_monthly_rent'] = ['Enter a valid monthly rent per bed (Rs 1,000 – Rs 500,000).'];
                }
                if ($shRooms < 0) {
                    $errors['shared_total_rooms'] = ['Shared rooms count cannot be negative.'];
                }
                if ($shBedsPerRoom !== null && ($shBedsPerRoom < 1 || $shBedsPerRoom > 30)) {
                    $errors['shared_beds_per_room'] = ['Beds per room must be between 1 and 30.'];
                }
                if ($shRooms > 0 && $shBedsPerRoom !== null && $shTotalBeds > ($shRooms * $shBedsPerRoom)) {
                    $errors['shared_total_beds'] = ['Total beds cannot exceed shared rooms × beds per room (' . ($shRooms * $shBedsPerRoom) . ').'];
                }

                $roomConfigs['shared'] = [
                    'accommodation_type' => 'shared',
                    'total_rooms'        => max(0, $shRooms),
                    'available_rooms'    => 0,
                    'total_beds'         => max(0, $shTotalBeds),
                    'available_beds'     => max(0, $shAvailBeds),
                    'beds_per_room'      => $shBedsPerRoom,
                    'monthly_rent'       => $shRent,
                    'facilities'         => $shFacs,
                ];
            }
        } else {
            // Backward-compatible legacy payload
            $price = (int)($b['price_per_month'] ?? ($b['price'] ?? 0));
            $roomInput = (string)($b['room_type'] ?? ($b['room'] ?? ''));
            $availBeds = (int)($b['available_beds'] ?? ($b['beds'] ?? 0));
            $totalBeds = max($availBeds, (int)($b['total_beds'] ?? $availBeds));
            $legacyFacs = self::normalizeRoomFacilities(is_array($b['facilities'] ?? null) ? $b['facilities'] : []);

            if ($price < 1000 || $price > 500000) $errors['price_per_month'] = ['Enter a valid monthly rent.'];
            if ($roomInput === '') $errors['room_type'] = ['Please select the room type.'];
            if ($availBeds < 0 || $availBeds > 2000) $errors['available_beds'] = ['Enter available beds (0 or more).'];
            if (count($legacyFacs) < 1) $errors['facilities'] = ['Select at least one facility.'];

            $code = Helpers::roomTypeCode($roomInput);
            if ($code === 'single') {
                $roomConfigs['single'] = [
                    'accommodation_type' => 'single',
                    'total_rooms'        => max(1, $totalBeds),
                    'available_rooms'    => max(0, $availBeds),
                    'total_beds'         => max(1, $totalBeds),
                    'available_beds'     => max(0, $availBeds),
                    'beds_per_room'      => 1,
                    'monthly_rent'       => $price,
                    'facilities'         => $legacyFacs,
                ];
            } else {
                $roomConfigs['shared'] = [
                    'accommodation_type' => 'shared',
                    'total_rooms'        => 0,
                    'available_rooms'    => 0,
                    'total_beds'         => max(1, $totalBeds),
                    'available_beds'     => max(0, $availBeds),
                    'beds_per_room'      => null,
                    'monthly_rent'       => $price,
                    'facilities'         => $legacyFacs,
                ];
            }
        }

        // Protect active bookings on edit
        if ($editingHostelId !== null && empty($errors)) {
            $activeSingle = 0;
            $activeShared = 0;
            $bSt = $pdo->prepare(
                "SELECT COALESCE(a.accommodation_type, CASE WHEN h.room_type = 'single' THEN 'single' ELSE 'shared' END) AS atype, COUNT(*) AS cnt
                 FROM applications a
                 INNER JOIN hostels h ON h.id = a.hostel_id
                 WHERE a.hostel_id = ? AND a.status IN ('accepted','placed')
                 GROUP BY atype"
            );
            $bSt->execute([$editingHostelId]);
            foreach ($bSt->fetchAll() as $br) {
                if ($br['atype'] === 'single') $activeSingle = (int)$br['cnt'];
                if ($br['atype'] === 'shared') $activeShared = (int)$br['cnt'];
            }

            if ($activeSingle > 0 && !isset($roomConfigs['single'])) {
                $errors['room_types'] = ["Cannot remove Single Rooms because {$activeSingle} active single-room booking(s) exist."];
            } elseif (isset($roomConfigs['single']) && $activeSingle > 0) {
                if ($roomConfigs['single']['total_rooms'] < $activeSingle) {
                    $errors['single_total_rooms'] = ["Total single rooms cannot be less than {$activeSingle} active booking(s)."];
                } elseif ($roomConfigs['single']['available_rooms'] > ($roomConfigs['single']['total_rooms'] - $activeSingle)) {
                    $errors['single_available_rooms'] = ['Available single rooms cannot exceed ' . ($roomConfigs['single']['total_rooms'] - $activeSingle) . " due to {$activeSingle} active booking(s)."];
                }
            }

            if ($activeShared > 0 && !isset($roomConfigs['shared'])) {
                $errors['room_types'] = ["Cannot remove Shared Rooms because {$activeShared} active shared-bed booking(s) exist."];
            } elseif (isset($roomConfigs['shared']) && $activeShared > 0) {
                if ($roomConfigs['shared']['total_beds'] < $activeShared) {
                    $errors['shared_total_beds'] = ["Total shared beds cannot be less than {$activeShared} active booking(s)."];
                } elseif ($roomConfigs['shared']['available_beds'] > ($roomConfigs['shared']['total_beds'] - $activeShared)) {
                    $errors['shared_available_beds'] = ['Available shared beds cannot exceed ' . ($roomConfigs['shared']['total_beds'] - $activeShared) . " due to {$activeShared} active booking(s)."];
                }
            }
        }

        if (!empty($errors)) {
            Response::error('Please fix the highlighted fields.', 422, $errors);
        }

        // Compute backward-compatible summary columns for hostels table
        $rents = array_map(fn($c) => (int)$c['monthly_rent'], $roomConfigs);
        $minPrice = !empty($rents) ? min($rents) : 0;
        $hasSingle = isset($roomConfigs['single']);
        $hasDouble = isset($roomConfigs['double']);
        $hasShared = isset($roomConfigs['shared']);
        $hasDorm   = isset($roomConfigs['dorm']);

        $activeLabels = [];
        if ($hasSingle) $activeLabels[] = 'Single';
        if ($hasDouble) $activeLabels[] = 'Double';
        if ($hasShared) $activeLabels[] = 'Shared';
        if ($hasDorm)   $activeLabels[] = 'Dormitory';

        $legacyRoomCode = $hasSingle && !$hasDouble && !$hasShared && !$hasDorm
            ? 'single'
            : ($hasDorm && !$hasSingle && !$hasDouble && !$hasShared ? 'dorm' : 'double');
        $roomTypeLabel = empty($activeLabels)
            ? 'Shared'
            : implode(' & ', array_slice($activeLabels, 0, 2)) . (count($activeLabels) > 2 ? ' +' . (count($activeLabels) - 2) : '');

        $totalCapacity = ($hasSingle ? (int)$roomConfigs['single']['total_rooms'] : 0)
            + ($hasDouble ? (int)$roomConfigs['double']['total_beds'] : 0)
            + ($hasShared ? (int)$roomConfigs['shared']['total_beds'] : 0)
            + ($hasDorm ? (int)$roomConfigs['dorm']['total_beds'] : 0);
        $availCapacity = ($hasSingle ? (int)$roomConfigs['single']['available_rooms'] : 0)
            + ($hasDouble ? (int)$roomConfigs['double']['available_beds'] : 0)
            + ($hasShared ? (int)$roomConfigs['shared']['available_beds'] : 0)
            + ($hasDorm ? (int)$roomConfigs['dorm']['available_beds'] : 0);

        $unionFacs = [];
        foreach ($roomConfigs as $cfg) {
            foreach ($cfg['facilities'] as $f) {
                if (!in_array($f, $unionFacs, true)) {
                    $unionFacs[] = $f;
                }
            }
        }
        if (is_array($b['facilities'] ?? null)) {
            foreach ($b['facilities'] as $f) {
                $fs = trim((string)$f);
                if ($fs !== '' && !in_array($fs, $unionFacs, true)) {
                    $unionFacs[] = $fs;
                }
            }
        }

        return [
            'city_id'         => (int)$cityRow['id'],
            'city_name'       => $cityRow['name'],
            'name'            => $name,
            'area'            => $area,
            'address'         => $address,
            'latitude'        => $latVal,
            'longitude'       => $lngVal,
            'price_per_month' => $minPrice,
            'room_type'       => $legacyRoomCode,
            'room_type_label' => $roomTypeLabel,
            'gender'          => Helpers::genderCode($genderInput),
            'total_beds'      => $totalCapacity,
            'available_beds'  => $availCapacity,
            'description'     => $desc,
            'facilities'      => $unionFacs,
            'room_configs'    => $roomConfigs,
        ];
    }

    private static function syncRoomConfigs(PDO $pdo, int $hostelId, array $roomConfigs): void
    {
        $keepTypes = array_keys($roomConfigs);
        if (empty($keepTypes)) {
            $pdo->prepare('DELETE FROM hostel_room_configs WHERE hostel_id = ?')->execute([$hostelId]);
            return;
        }
        $placeholders = implode(',', array_fill(0, count($keepTypes), '?'));
        $del = $pdo->prepare("DELETE FROM hostel_room_configs WHERE hostel_id = ? AND accommodation_type NOT IN ($placeholders)");
        $del->execute(array_merge([$hostelId], $keepTypes));

        $upsert = $pdo->prepare(
            'INSERT INTO hostel_room_configs
                (hostel_id, accommodation_type, total_rooms, available_rooms, total_beds, available_beds, beds_per_room, monthly_rent, facilities_json)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE
                total_rooms = VALUES(total_rooms),
                available_rooms = VALUES(available_rooms),
                total_beds = VALUES(total_beds),
                available_beds = VALUES(available_beds),
                beds_per_room = VALUES(beds_per_room),
                monthly_rent = VALUES(monthly_rent),
                facilities_json = VALUES(facilities_json)'
        );
        foreach ($roomConfigs as $cfg) {
            $upsert->execute([
                $hostelId,
                $cfg['accommodation_type'],
                $cfg['total_rooms'],
                $cfg['available_rooms'],
                $cfg['total_beds'],
                $cfg['available_beds'],
                $cfg['beds_per_room'],
                $cfg['monthly_rent'],
                json_encode(array_values($cfg['facilities']), JSON_UNESCAPED_UNICODE),
            ]);
        }
    }

    private static function syncFacilities(PDO $pdo, int $hostelId, array $facilityNames): void
    {
        $pdo->prepare('DELETE FROM hostel_facilities WHERE hostel_id = ?')->execute([$hostelId]);
        $find = $pdo->prepare('SELECT id FROM facilities WHERE LOWER(name) = LOWER(?) LIMIT 1');
        $create = $pdo->prepare('INSERT IGNORE INTO facilities (name, icon, sort_order) VALUES (?, "wifi", 99)');
        $ins = $pdo->prepare('INSERT IGNORE INTO hostel_facilities (hostel_id, facility_id) VALUES (?, ?)');
        foreach ($facilityNames as $name) {
            $clean = trim((string)$name);
            if ($clean === '') continue;
            $find->execute([$clean]);
            $fid = $find->fetchColumn();
            if (!$fid) {
                $create->execute([$clean]);
                $find->execute([$clean]);
                $fid = $find->fetchColumn();
            }
            if ($fid) {
                $ins->execute([$hostelId, (int)$fid]);
            }
        }
    }
}
