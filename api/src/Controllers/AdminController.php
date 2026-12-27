<?php
declare(strict_types=1);

final class AdminController
{
    public static function login(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'admin_login', 15, 300);
        $b = Request::body();
        $email = strtolower(trim((string)($b['email'] ?? '')));
        $password = (string)($b['password'] ?? '');

        if ($email === '' || $password === '') {
            Response::error('Please fix the highlighted fields and try again.', 422);
        }

        $stmt = $pdo->prepare('SELECT * FROM users WHERE LOWER(email) = ? AND role = "admin" AND deleted_at IS NULL LIMIT 1');
        $stmt->execute([$email]);
        $admin = $stmt->fetch();

        if (!$admin || !password_verify($password, (string)$admin['password_hash'])) {
            Response::error('Incorrect email or password. Check your details and try again — the dashboard stays locked.', 401);
        }
        if ((int)$admin['is_suspended'] === 1) {
            Response::error('This admin account is disabled.', 403);
        }

        if (session_status() === PHP_SESSION_ACTIVE) {
            session_regenerate_id(true);
            $_SESSION['hh_admin_id'] = (int)$admin['id'];
        }

        $token = Auth::issueToken($pdo, (int)$admin['id'], 'admin-web');
        Helpers::audit($pdo, (int)$admin['id'], 'user', 'admin_login', 'user', (int)$admin['id'], $admin['name'] . ' logged into Admin Dashboard');

        Response::json([
            'token' => $token,
            'admin' => Helpers::serializeUser($admin),
        ]);
    }

    public static function logout(PDO $pdo): never
    {
        Auth::revokeCurrentToken($pdo);
        if (session_status() === PHP_SESSION_ACTIVE) {
            $_SESSION = [];
            session_destroy();
        }
        Response::json(['message' => 'Logged out — log in again to open the admin dashboard']);
    }

    public static function me(PDO $pdo): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        Response::json(['admin' => Helpers::serializeUser($admin)]);
    }

    public static function forgotPassword(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'admin_forgot', 8, 600);
        $b = Request::body();
        $email = strtolower(trim((string)($b['email'] ?? '')));

        if ($email === '' || !Helpers::isValidEmail($email)) {
            Response::error('Enter a valid admin email address.', 422);
        }

        $stmt = $pdo->prepare('SELECT id, name, email FROM users WHERE LOWER(email) = ? AND role = "admin" AND deleted_at IS NULL LIMIT 1');
        $stmt->execute([$email]);
        $admin = $stmt->fetch();

        if (!$admin) {
            Response::error('No admin account found for that email address.', 404);
        }

        Helpers::ensurePasswordResetTokenColumn($pdo);
        $code = (string)random_int(100000, 999999);
        $rawToken = bin2hex(random_bytes(32));
        $pdo->prepare('UPDATE password_resets SET used_at = NOW() WHERE user_id = ? AND used_at IS NULL')
            ->execute([(int)$admin['id']]);
        $pdo->prepare(
            'INSERT INTO password_resets (user_id, code_hash, token_hash, expires_at) VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL 30 MINUTE))'
        )->execute([(int)$admin['id'], hash('sha256', $code), hash('sha256', $rawToken)]);

        $baseUrl = rtrim((string)Config::get('app_url', 'https://hostelfinder.makdeveloperspk.com'), '/');
        $resetUrl = $baseUrl . '/reset-password?token=' . $rawToken;

        $sent = Mailer::sendPasswordResetLink((string)$admin['email'], (string)$admin['name'], $resetUrl, $code, 'Hostel Finder Admin');
        if (!$sent['ok']) {
            Response::error(
                'Could not deliver the reset email right now. Check SMTP configuration in Hostinger or try again shortly.',
                503
            );
        }

        Helpers::audit($pdo, (int)$admin['id'], 'mail', 'admin_password_reset_requested', 'user', (int)$admin['id'], $admin['name'] . ' requested an admin password reset link');

        Response::json([
            'message'      => 'A password reset link and 6-digit code have been sent to ' . Mailer::maskEmail((string)$admin['email']) . '. Click the link in your email to set a new password (or enter the code below).',
            'masked_email' => Mailer::maskEmail((string)$admin['email']),
        ]);
    }

    public static function resetPassword(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'admin_reset', 12, 600);
        $b = Request::body();
        $email = strtolower(trim((string)($b['email'] ?? '')));
        $code = trim((string)($b['code'] ?? ''));
        $newPass = (string)($b['password'] ?? '');

        if ($email === '' || !Helpers::isValidEmail($email) || !preg_match('/^\d{6}$/', $code) || mb_strlen($newPass) < 6) {
            Response::error('Enter your admin email, the 6-digit code, and a new password (at least 6 characters).', 422);
        }

        $stmt = $pdo->prepare('SELECT id, name FROM users WHERE LOWER(email) = ? AND role = "admin" AND deleted_at IS NULL LIMIT 1');
        $stmt->execute([$email]);
        $admin = $stmt->fetch();
        if (!$admin) {
            Response::error('Invalid or expired reset code.', 422);
        }

        $rs = $pdo->prepare(
            'SELECT id FROM password_resets WHERE user_id = ? AND code_hash = ? AND used_at IS NULL AND expires_at > NOW() ORDER BY id DESC LIMIT 1'
        );
        $rs->execute([(int)$admin['id'], hash('sha256', $code)]);
        $reset = $rs->fetch();
        if (!$reset) {
            Response::error('Invalid or expired reset code.', 422);
        }

        $pdo->prepare('UPDATE users SET password_hash = ? WHERE id = ?')
            ->execute([password_hash($newPass, PASSWORD_BCRYPT), (int)$admin['id']]);
        $pdo->prepare('UPDATE password_resets SET used_at = NOW() WHERE id = ?')
            ->execute([(int)$reset['id']]);
        Auth::revokeAllForUser($pdo, (int)$admin['id']);

        Helpers::audit($pdo, (int)$admin['id'], 'lock', 'admin_password_reset', 'user', (int)$admin['id'], $admin['name'] . ' reset the admin password');

        Response::json(['message' => 'Admin password updated. Log in with your new password.']);
    }

    public static function updateProfile(PDO $pdo): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        $aid = (int)$admin['id'];
        $b = Request::body();

        $name = trim((string)($b['name'] ?? $admin['name']));
        $email = strtolower(trim((string)($b['email'] ?? $admin['email'])));
        $currentPassword = (string)($b['current_password'] ?? '');
        $newPassword = (string)($b['new_password'] ?? '');

        if (mb_strlen($name) < 2) {
            Response::error('Enter a valid admin name.', 422);
        }
        if (!Helpers::isValidEmail($email)) {
            Response::error('Enter a valid admin email address.', 422);
        }

        $dup = $pdo->prepare('SELECT id FROM users WHERE LOWER(email) = ? AND id != ? AND deleted_at IS NULL LIMIT 1');
        $dup->execute([$email, $aid]);
        if ($dup->fetch()) {
            Response::error('That email address is already registered to another account.', 422);
        }

        if ($newPassword !== '') {
            if (!password_verify($currentPassword, (string)$admin['password_hash'])) {
                Response::error('Current password is incorrect.', 422);
            }
            if (mb_strlen($newPassword) < 6) {
                Response::error('New password must be at least 6 characters.', 422);
            }
            $pdo->prepare('UPDATE users SET name = ?, email = ?, password_hash = ? WHERE id = ?')
                ->execute([$name, $email, password_hash($newPassword, PASSWORD_BCRYPT), $aid]);
        } else {
            $pdo->prepare('UPDATE users SET name = ?, email = ? WHERE id = ?')
                ->execute([$name, $email, $aid]);
        }

        Helpers::audit($pdo, $aid, 'user', 'admin_profile_updated', 'user', $aid, $name . ' updated admin account settings');

        $fresh = $pdo->prepare('SELECT * FROM users WHERE id = ?');
        $fresh->execute([$aid]);
        Response::json([
            'message' => 'Admin account updated.',
            'admin'   => Helpers::serializeUser($fresh->fetch()),
        ]);
    }

    /**
     * GET /v1/admin/overview (returns full dashboard state for fast, live-synced admin UI)
     */
    public static function overview(PDO $pdo): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        Helpers::expirePromotions($pdo);
        Helpers::ensureContactTrackingSchema($pdo);
        Helpers::ensureOwnerAndRoomSchema($pdo);

        $settings = Helpers::settings($pdo);

        $citiesRows = $pdo->query('SELECT id, name, is_active, sort_order FROM cities ORDER BY sort_order ASC, name ASC')->fetchAll();
        $cities = array_map(fn($c) => [
            'id'      => (int)$c['id'],
            'name'    => $c['name'],
            'enabled' => (bool)$c['is_active'],
        ], $citiesRows);

        $hostelRows = $pdo->query(
            "SELECT h.*, c.name AS city_name, u.name AS owner_name, u.phone AS owner_phone, u.is_verified AS owner_verified,
                    COALESCE(rv.avg_rating, 0) AS avg_rating, COALESCE(rv.review_count, 0) AS review_count
             FROM hostels h
             INNER JOIN cities c ON c.id = h.city_id
             INNER JOIN users u ON u.id = h.owner_id
             LEFT JOIN (
                SELECT hostel_id, ROUND(AVG(rating), 1) AS avg_rating, COUNT(*) AS review_count
                FROM reviews WHERE is_hidden = 0 AND status != 'hidden' GROUP BY hostel_id
             ) rv ON rv.hostel_id = h.id
             WHERE h.deleted_at IS NULL
             ORDER BY h.created_at DESC"
        )->fetchAll();

        $hIds = array_map(fn($r) => (int)$r['id'], $hostelRows);
        $imgs = PublicHostelController::fetchImagesMap($pdo, $hIds);
        $facs = PublicHostelController::fetchFacilitiesMap($pdo, $hIds);

        $hostels = array_map(function ($r) use ($imgs, $facs) {
            $id = (int)$r['id'];
            $total = (int)$r['total_beds'];
            $avail = (int)$r['available_beds'];
            return [
                'id'        => $id,
                'name'      => $r['name'],
                'area'      => $r['area'],
                'city'      => $r['city_name'],
                'price'     => (int)$r['price_per_month'],
                'owner'     => $r['owner_name'],
                'owner_id'  => (int)$r['owner_id'],
                'status'        => $r['status'],
                'verified'      => (bool)$r['is_verified'],
                'hasDoc'        => !empty($r['document_path']),
                'docStatus'     => (string)($r['document_status'] ?? 'none'),
                'docMime'       => (string)($r['document_mime'] ?? ''),
                'docNote'       => (string)($r['document_note'] ?? ''),
                'docUploadedAt' => $r['document_uploaded_at'] ? Helpers::formatDate($r['document_uploaded_at']) : '',
                'docReviewedAt' => $r['document_reviewed_at'] ? Helpers::formatDate($r['document_reviewed_at']) : '',
                'img'       => ($imgs[$id][0] ?? Helpers::imageUrl(null)),
                'type'      => $r['gender'] === 'girls' ? 'Girls' : 'Boys',
                'room'      => Helpers::roomTypeLabel($r['room_type']),
                'beds'      => $total,
                'filled'    => max(0, $total - $avail),
                'rating'        => (float)$r['avg_rating'],
                'reviews'       => (int)$r['review_count'],
                'views'         => (int)$r['views_count'],
                'callClicks'    => (int)($r['call_clicks'] ?? 0),
                'contactClicks' => (int)($r['contact_clicks'] ?? 0),
                'submitted'     => Helpers::formatDate($r['created_at']),
                'fac'       => $facs[$id] ?? [],
            ];
        }, $hostelRows);

        $seekerRows = $pdo->query("SELECT * FROM users WHERE role = 'seeker' AND deleted_at IS NULL ORDER BY created_at DESC")->fetchAll();
        $seekers = array_map(function ($u) {
            $typeLabel = Helpers::seekerTypeShortLabel($u['seeker_type']);
            $detail = match ($u['seeker_type']) {
                'working' => trim(($u['organization'] ?? '') . ($u['designation'] ? ' — ' . $u['designation'] : '')),
                'other'   => (string)($u['stay_reason'] ?? ''),
                default   => (string)($u['university'] ?? ''),
            };
            return [
                'id'     => (int)$u['id'],
                'name'   => $u['name'],
                'type'   => $typeLabel,
                'detail' => $detail ?: '—',
                'city'   => $u['city_name'] ?: 'Islamabad',
                'phone'  => $u['phone'] ?: ($u['email'] ?: '—'),
                'status' => (int)$u['is_suspended'] === 1 ? 'suspended' : 'active',
                'joined' => date('M Y', strtotime($u['created_at']) ?: time()),
            ];
        }, $seekerRows);

        $ownerRows = $pdo->query("SELECT * FROM users WHERE role = 'owner' AND deleted_at IS NULL ORDER BY created_at DESC")->fetchAll();
        $owners = array_map(function ($u) {
            $vStatus = Helpers::ownerVerificationStatus($u);
            return [
                'id'                 => (int)$u['id'],
                'name'               => $u['name'],
                'city'               => $u['city_name'] ?: '—',
                'phone'              => $u['phone'] ?: ($u['email'] ?: '—'),
                'email'              => $u['email'] ?: '—',
                'cnic'               => Helpers::maskCnic($u['cnic'] ?? null) ?: '—',
                'hasCnicFront'       => !empty($u['cnic_front_path']),
                'hasCnicBack'        => !empty($u['cnic_back_path']),
                'cnicUploadedAt'     => $u['cnic_uploaded_at'] ? Helpers::formatDate($u['cnic_uploaded_at']) : '',
                'verified'           => $vStatus === 'verified',
                'verificationStatus' => $vStatus,
                'verificationNote'   => (string)($u['owner_verification_note'] ?? ''),
                'emailVerified'      => !empty($u['email_verified_at']),
                'status'             => (int)$u['is_suspended'] === 1 ? 'suspended' : 'active',
                'joined'             => date('M Y', strtotime($u['created_at']) ?: time()),
            ];
        }, $ownerRows);

        $appRows = $pdo->query(
            "SELECT a.*, p.status AS pay_status, p.amount AS pay_amount
             FROM applications a
             LEFT JOIN payments p ON p.application_id = a.id AND p.type = 'commission'
             ORDER BY a.created_at DESC"
        )->fetchAll();
        $applications = array_map(function ($a) use ($settings) {
            $commStatus = '—';
            if ($a['pay_status']) {
                $commStatus = $a['pay_status'];
            } elseif (in_array($a['status'], ['accepted', 'placed'], true)) {
                $commStatus = 'due';
            }
            $typeLabel = Helpers::seekerTypeShortLabel($a['seeker_type']);
            $detail = match ($a['seeker_type']) {
                'working' => trim(($a['organization'] ?? '') . ($a['designation'] ? ' — ' . $a['designation'] : '')),
                'other'   => (string)($a['stay_reason'] ?? ''),
                default   => (string)($a['university'] ?? ''),
            };
            return [
                'id'               => (int)$a['id'],
                'reference'        => $a['reference'],
                'seeker'           => $a['applicant_name'],
                'seekerType'       => $typeLabel,
                'seekerDetail'     => $detail ?: '—',
                'hostelId'         => (int)$a['hostel_id'],
                'moveIn'           => $a['move_in_month'],
                'status'           => $a['status'],
                'commission'       => (int)($a['pay_amount'] ?: $settings['commission_fee']),
                'commissionStatus' => $commStatus,
                'date'             => Helpers::formatDate($a['created_at']),
            ];
        }, $appRows);

        $payRows = $pdo->query(
            "SELECT p.*, u.name AS payer_name
             FROM payments p
             INNER JOIN users u ON u.id = p.payer_id
             WHERE p.type IN ('verification', 'promotion')
             ORDER BY p.created_at DESC"
        )->fetchAll();
        $payments = array_map(fn($p) => [
            'id'     => $p['reference'],
            'dbId'   => (int)$p['id'],
            'date'   => Helpers::formatDate($p['created_at']),
            'payer'  => $p['payer_name'],
            'type'   => $p['type'] === 'verification' ? 'Verification fee' : 'Promotion fee',
            'detail' => $p['detail'],
            'amount' => (int)$p['amount'],
            'method' => $p['method'] ?: '—',
            'status' => $p['status'] === 'due' ? 'pending' : $p['status'],
            'appId'  => $p['application_id'] ? (int)$p['application_id'] : null,
        ], $payRows);

        $verifRows = $pdo->query(
            "SELECT v.*, u.name AS owner_name, p.status AS pay_status
             FROM verification_requests v
             INNER JOIN users u ON u.id = v.owner_id
             LEFT JOIN payments p ON p.id = v.payment_id
             ORDER BY v.created_at DESC"
        )->fetchAll();
        $verifReqs = array_map(fn($v) => [
            'id'       => (int)$v['id'],
            'hostelId' => (int)$v['hostel_id'],
            'owner'    => $v['owner_name'],
            'date'     => Helpers::formatDate($v['created_at']),
            'fee'      => ($v['pay_status'] === 'paid') ? 'paid' : 'unpaid',
            'docs'     => $v['docs_note'],
            'status'   => $v['status'],
        ], $verifRows);

        $promoRows = $pdo->query('SELECT * FROM promotions ORDER BY created_at DESC')->fetchAll();
        $promotions = array_map(function ($pr) {
            $daysLeft = max(0, (int)ceil((strtotime($pr['ends_at']) - time()) / 86400));
            return [
                'id'       => (int)$pr['id'],
                'hostelId' => (int)$pr['hostel_id'],
                'plan'     => $pr['plan_label'],
                'start'    => Helpers::formatDate($pr['starts_at']),
                'daysLeft' => $pr['status'] === 'expired' ? 0 : $daysLeft,
                'status'   => $pr['status'],
            ];
        }, $promoRows);

        $repRows = $pdo->query(
            "SELECT r.*, u.name AS reporter_name
             FROM reports r
             LEFT JOIN users u ON u.id = r.reporter_id
             ORDER BY r.created_at DESC"
        )->fetchAll();
        $reports = array_map(fn($r) => [
            'id'       => (int)$r['id'],
            'type'     => $r['reason_label'],
            'hostelId' => (int)$r['hostel_id'],
            'reporter' => $r['reporter_name'] ?: 'Seeker',
            'detail'   => $r['detail'],
            'date'     => Helpers::formatDate($r['created_at']),
            'status'   => $r['status'] === 'listing_removed' ? 'resolved' : $r['status'],
        ], $repRows);

        $revRows = $pdo->query(
            "SELECT r.*, u.name AS seeker_name
             FROM reviews r
             INNER JOIN users u ON u.id = r.seeker_id
             ORDER BY r.created_at DESC"
        )->fetchAll();
        $reviews = array_map(fn($r) => [
            'id'       => (int)$r['id'],
            'seeker'   => $r['seeker_name'],
            'hostelId' => (int)$r['hostel_id'],
            'rating'   => (int)$r['rating'],
            'text'     => $r['comment'],
            'date'     => Helpers::formatDate($r['created_at']),
            'status'   => $r['is_hidden'] ? 'hidden' : $r['status'],
        ], $revRows);

        $actRows = $pdo->query('SELECT icon, summary, created_at FROM audit_logs ORDER BY created_at DESC LIMIT 15')->fetchAll();
        $activity = array_map(fn($a) => [
            'icon' => $a['icon'],
            'text' => htmlspecialchars($a['summary'], ENT_QUOTES, 'UTF-8'),
            'time' => Helpers::formatRelativeTime($a['created_at']),
        ], $actRows);

        $range = strtolower(trim((string)Request::query('range', 'this month')));
        $rangeStart = match ($range) {
            'last 30 days', '30d'  => date('Y-m-d 00:00:00', strtotime('-30 days')),
            'last 3 months', '3m'  => date('Y-m-d 00:00:00', strtotime('-3 months')),
            'this year', 'year'    => date('Y-01-01 00:00:00'),
            'all', 'all time'      => '2000-01-01 00:00:00',
            default                => date('Y-m-01 00:00:00'),
        };

        $rangeAppsStmt = $pdo->prepare('SELECT COUNT(*) FROM applications WHERE created_at >= ?');
        $rangeAppsStmt->execute([$rangeStart]);
        $rangeAppsCount = (int)$rangeAppsStmt->fetchColumn();

        $rangeRevStmt = $pdo->prepare("SELECT COALESCE(SUM(amount), 0) FROM payments WHERE type IN ('verification', 'promotion') AND status = 'paid' AND created_at >= ?");
        $rangeRevStmt->execute([$rangeStart]);
        $rangeRevenue = (int)$rangeRevStmt->fetchColumn();

        $rangeDuesStmt = $pdo->prepare("SELECT COALESCE(SUM(amount), 0) FROM payments WHERE type IN ('verification', 'promotion') AND status = 'due' AND created_at >= ?");
        $rangeDuesStmt->execute([$rangeStart]);
        $rangeDues = (int)$rangeDuesStmt->fetchColumn();

        $rangeContactsStmt = $pdo->prepare('SELECT COUNT(*) FROM hostel_contact_events WHERE created_at >= ?');
        $rangeContactsStmt->execute([$rangeStart]);
        $rangeContacts = (int)$rangeContactsStmt->fetchColumn();

        $totalCallClicks = (int)$pdo->query('SELECT COALESCE(SUM(call_clicks), 0) FROM hostels WHERE deleted_at IS NULL')->fetchColumn();
        $totalContactClicks = (int)$pdo->query('SELECT COALESCE(SUM(contact_clicks), 0) FROM hostels WHERE deleted_at IS NULL')->fetchColumn();

        $supportTickets = [];
        try {
            $stRows = $pdo->query(
                "SELECT s.*, u.name AS user_name, u.role AS user_role, u.email AS user_email, u.phone AS user_phone
                 FROM support_tickets s
                 INNER JOIN users u ON u.id = s.user_id
                 ORDER BY s.created_at DESC LIMIT 50"
            )->fetchAll();
            $supportTickets = array_map(fn($t) => [
                'id'      => (int)$t['id'],
                'user'    => $t['user_name'],
                'role'    => $t['user_role'],
                'contact' => $t['user_email'] ?: ($t['user_phone'] ?: '—'),
                'subject' => $t['subject'],
                'message' => $t['message'],
                'status'  => $t['status'],
                'date'    => Helpers::formatDate($t['created_at']),
            ], $stRows);
        } catch (Throwable) {
            $supportTickets = [];
        }

        // 6-month chart series (computed from live DB or baseline)
        $chartMonths = [];
        $chartRevenue = [];
        $chartApps = [];
        for ($i = 5; $i >= 0; $i--) {
            $mTs = strtotime("first day of -$i months");
            $start = date('Y-m-01 00:00:00', $mTs);
            $end = date('Y-m-01 00:00:00', strtotime('+1 month', $mTs));
            $chartMonths[] = date('M', $mTs);

            $revStmt = $pdo->prepare("SELECT COALESCE(SUM(amount), 0) FROM payments WHERE type IN ('verification', 'promotion') AND status = 'paid' AND created_at >= ? AND created_at < ?");
            $revStmt->execute([$start, $end]);
            $chartRevenue[] = round(((int)$revStmt->fetchColumn()) / 1000, 1);

            $appStmt = $pdo->prepare("SELECT COUNT(*) FROM applications WHERE created_at >= ? AND created_at < ?");
            $appStmt->execute([$start, $end]);
            $chartApps[] = (int)$appStmt->fetchColumn();
        }

        Response::json([
            'admin'        => Helpers::serializeUser($admin),
            'rangeStats'   => [
                'apps'          => $rangeAppsCount,
                'revenue'       => $rangeRevenue,
                'dues'          => $rangeDues,
                'contacts'      => $rangeContacts,
                'totalCalls'    => $totalCallClicks,
                'totalContacts' => $totalContactClicks,
            ],
            'settings'     => [
                'commission'  => $settings['commission_fee'],
                'verification'=> $settings['verification_price'],
                'promotion'   => $settings['promotion_price'],
                'autoApprove' => $settings['auto_approve_listings'],
                'maintenance' => $settings['maintenance_mode'],
                'banner'      => $settings['banner_message'],
            ],
            'cities'         => $cities,
            'hostels'        => $hostels,
            'seekers'        => $seekers,
            'owners'         => $owners,
            'applications'   => $applications,
            'payments'       => $payments,
            'verifReqs'      => $verifReqs,
            'promotions'     => $promotions,
            'reports'        => $reports,
            'reviews'        => $reviews,
            'supportTickets' => $supportTickets,
            'activity'       => $activity,
            'chart'          => [
                'months'  => $chartMonths,
                'revenue' => $chartRevenue,
                'apps'    => $chartApps,
            ],
        ]);
    }

    public static function hostelAction(PDO $pdo, int $hostelId, string $action): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare('SELECT * FROM hostels WHERE id = ? AND deleted_at IS NULL LIMIT 1');
        $st->execute([$hostelId]);
        $h = $st->fetch();
        if (!$h) {
            Response::error('Hostel not found.', 404);
        }

        $b = Request::body();
        switch ($action) {
            case 'approve':
                $pdo->prepare("UPDATE hostels SET status = 'approved', rejection_reason = NULL WHERE id = ?")->execute([$hostelId]);
                Helpers::audit($pdo, (int)$admin['id'], 'check', 'hostel_approved', 'hostel', $hostelId, $h['name'] . ' approved and published');
                Helpers::notify($pdo, (int)$h['owner_id'], 'hostel_approved', 'Listing approved', $h['name'] . ' is now live for seekers.');
                Response::json(['message' => $h['name'] . ' is now live for seekers']);

            case 'reject':
                $reason = trim((string)($b['reason'] ?? 'Details require revision'));
                $pdo->prepare("UPDATE hostels SET status = 'rejected', rejection_reason = ? WHERE id = ?")->execute([$reason, $hostelId]);
                Helpers::audit($pdo, (int)$admin['id'], 'x', 'hostel_rejected', 'hostel', $hostelId, $h['name'] . ' rejected — ' . $reason);
                Helpers::notify($pdo, (int)$h['owner_id'], 'hostel_rejected', 'Listing rejected', $h['name'] . ' was rejected: ' . $reason);
                Response::json(['message' => 'Listing rejected — owner notified with the reason']);

            case 'pause':
                $pdo->prepare("UPDATE hostels SET status = 'paused' WHERE id = ?")->execute([$hostelId]);
                Response::json(['message' => 'Listing paused — hidden from seekers']);

            case 'activate':
                $pdo->prepare("UPDATE hostels SET status = 'approved' WHERE id = ?")->execute([$hostelId]);
                Response::json(['message' => 'Listing is live again']);

            case 'verify':
                $next = (int)$h['is_verified'] === 1 ? 0 : 1;
                $pdo->prepare('UPDATE hostels SET is_verified = ? WHERE id = ?')->execute([$next, $hostelId]);
                Response::json(['is_verified' => (bool)$next, 'message' => $next ? $h['name'] . ' now shows the Verified badge' : 'Verified badge removed from ' . $h['name']]);

            case 'remove':
                $pdo->prepare('UPDATE hostels SET deleted_at = NOW() WHERE id = ?')->execute([$hostelId]);
                Helpers::audit($pdo, (int)$admin['id'], 'trash', 'hostel_removed', 'hostel', $hostelId, $h['name'] . ' removed by admin');
                Helpers::notify($pdo, (int)$h['owner_id'], 'hostel_removed', 'Listing removed', $h['name'] . ' was removed by Hostel Finder admin.');
                Response::json(['message' => 'Listing removed']);

            default:
                Response::error('Unknown hostel action.', 400);
        }
    }

    public static function hostelDocumentAction(PDO $pdo, int $hostelId, string $action): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $admin = Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare('SELECT * FROM hostels WHERE id = ? AND deleted_at IS NULL LIMIT 1');
        $st->execute([$hostelId]);
        $h = $st->fetch();
        if (!$h) {
            Response::error('Hostel not found.', 404);
        }
        if (empty($h['document_path'])) {
            Response::error('No hostel document uploaded for this listing.', 422);
        }

        $b = Request::body();
        if ($action === 'approve') {
            $pdo->prepare(
                "UPDATE hostels
                 SET document_status = 'approved',
                     document_note = NULL,
                     document_reviewed_at = NOW(),
                     document_reviewed_by = ?
                 WHERE id = ?"
            )->execute([(int)$admin['id'], $hostelId]);
            Helpers::audit($pdo, (int)$admin['id'], 'check', 'hostel_doc_approved', 'hostel', $hostelId, 'Approved hostel document for ' . $h['name']);
            Helpers::notify($pdo, (int)$h['owner_id'], 'hostel_doc_approved', 'Hostel document approved', 'Your uploaded document for ' . $h['name'] . ' has been reviewed and approved by Hostel Finder.');
            Response::json(['document_status' => 'approved', 'message' => 'Hostel document approved for ' . $h['name']]);
        }

        if ($action === 'reject') {
            $reason = trim((string)($b['reason'] ?? 'Document was unclear or incomplete. Please upload a clearer hostel proof document.'));
            if ($reason === '') {
                $reason = 'Document was unclear or incomplete. Please upload a clearer hostel proof document.';
            }
            $pdo->prepare(
                "UPDATE hostels
                 SET document_status = 'rejected',
                     document_note = ?,
                     document_reviewed_at = NOW(),
                     document_reviewed_by = ?
                 WHERE id = ?"
            )->execute([mb_substr($reason, 0, 255), (int)$admin['id'], $hostelId]);
            Helpers::audit($pdo, (int)$admin['id'], 'x', 'hostel_doc_rejected', 'hostel', $hostelId, 'Rejected hostel document for ' . $h['name'] . ' — ' . $reason);
            Helpers::notify($pdo, (int)$h['owner_id'], 'hostel_doc_rejected', 'Hostel document needs attention', 'Your document for ' . $h['name'] . ' needs re-upload: ' . $reason);
            Response::json(['document_status' => 'rejected', 'message' => 'Document flagged for ' . $h['name'] . ' — owner notified']);
        }

        Response::error('Unknown document action.', 400);
    }

    public static function viewOwnerCnicDocument(PDO $pdo, int $userId, string $side): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare('SELECT cnic_front_path, cnic_back_path FROM users WHERE id = ? AND role = "owner" AND deleted_at IS NULL LIMIT 1');
        $st->execute([$userId]);
        $u = $st->fetch();
        if (!$u) {
            Response::error('Owner not found.', 404);
        }
        $path = $side === 'back' ? ($u['cnic_back_path'] ?? null) : ($u['cnic_front_path'] ?? null);
        ImageUpload::streamPrivateDocument($path);
    }

    public static function viewHostelDocument(PDO $pdo, int $hostelId): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare('SELECT document_path, document_mime FROM hostels WHERE id = ? AND deleted_at IS NULL LIMIT 1');
        $st->execute([$hostelId]);
        $h = $st->fetch();
        if (!$h) {
            Response::error('Hostel not found.', 404);
        }
        ImageUpload::streamPrivateDocument($h['document_path'] ?? null, (string)($h['document_mime'] ?? ''));
    }

    public static function userAction(PDO $pdo, int $userId, string $action): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare('SELECT * FROM users WHERE id = ? AND role != "admin" AND deleted_at IS NULL LIMIT 1');
        $st->execute([$userId]);
        $u = $st->fetch();
        if (!$u) {
            Response::error('User not found.', 404);
        }

        if ($action === 'suspend') {
            $pdo->prepare('UPDATE users SET is_suspended = 1 WHERE id = ?')->execute([$userId]);
            Auth::revokeAllForUser($pdo, $userId);
            Helpers::audit($pdo, (int)$admin['id'], 'user', 'user_suspended', 'user', $userId, $u['name'] . ' suspended');
            Response::json(['message' => $u['name'] . ($u['role'] === 'seeker' ? ' suspended — they can no longer apply' : ' suspended')]);
        }
        if ($action === 'activate') {
            $pdo->prepare('UPDATE users SET is_suspended = 0 WHERE id = ?')->execute([$userId]);
            Response::json(['message' => $u['name'] . ' activated']);
        }
        if ($action === 'verify-owner') {
            Helpers::ensureOwnerAndRoomSchema($pdo);
            $pdo->prepare("UPDATE users SET is_verified = 1, owner_verification_status = 'verified', owner_verified_at = NOW(), owner_verification_note = NULL WHERE id = ? AND role = 'owner'")
                ->execute([$userId]);
            Helpers::audit($pdo, (int)$admin['id'], 'badge', 'owner_verified', 'user', $userId, $u['name'] . ' approved as a verified hostel owner');
            Helpers::notify($pdo, $userId, 'owner_verified', 'Account verified!', 'Your hostel owner account is now verified. You can now add and manage hostels.');
            Response::json(['message' => $u['name'] . ' is now a verified owner']);
        }
        if ($action === 'reject-owner') {
            Helpers::ensureOwnerAndRoomSchema($pdo);
            $b = Request::body();
            $reason = trim((string)($b['reason'] ?? 'Verification details could not be confirmed. Please review and resubmit.'));
            $pdo->prepare("UPDATE users SET is_verified = 0, owner_verification_status = 'rejected', owner_verification_note = ? WHERE id = ? AND role = 'owner'")
                ->execute([$reason, $userId]);
            Helpers::audit($pdo, (int)$admin['id'], 'x', 'owner_verification_rejected', 'user', $userId, $u['name'] . ' owner verification rejected');
            Helpers::notify($pdo, $userId, 'owner_verification_rejected', 'Verification needs attention', 'Your owner verification request was not approved: ' . $reason);
            Response::json(['message' => 'Owner verification rejected for ' . $u['name']]);
        }
        Response::error('Unknown user action.', 400);
    }

    public static function markCommissionPaid(PDO $pdo, int $appId): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        $pdo->prepare("UPDATE payments SET status = 'paid', paid_at = NOW(), method = COALESCE(method, 'Bank transfer') WHERE application_id = ? AND type = 'commission'")
            ->execute([$appId]);
        $pdo->prepare("UPDATE applications SET status = 'placed' WHERE id = ? AND status = 'accepted'")
            ->execute([$appId]);
        Helpers::audit($pdo, (int)$admin['id'], 'wallet', 'commission_paid', 'application', $appId, 'Commission for placement #' . $appId . ' marked paid');
        Response::json(['message' => 'Commission marked paid for placement #' . $appId]);
    }

    public static function markPaymentPaid(PDO $pdo, string $refOrId): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare('SELECT * FROM payments WHERE reference = ? OR id = ? LIMIT 1');
        $st->execute([$refOrId, is_numeric($refOrId) ? (int)$refOrId : 0]);
        $pay = $st->fetch();
        if (!$pay) {
            Response::error('Payment not found.', 404);
        }

        $pdo->prepare("UPDATE payments SET status = 'paid', paid_at = NOW(), method = COALESCE(method, 'Bank transfer') WHERE id = ?")
            ->execute([(int)$pay['id']]);
        if ($pay['application_id']) {
            $pdo->prepare("UPDATE applications SET status = 'placed' WHERE id = ? AND status = 'accepted'")
                ->execute([(int)$pay['application_id']]);
        }
        Helpers::audit($pdo, (int)$admin['id'], 'wallet', 'payment_paid', 'payment', (int)$pay['id'], $pay['reference'] . ' marked paid');
        Response::json(['message' => $pay['reference'] . ' marked paid']);
    }

    public static function exportPaymentsCsv(PDO $pdo): never
    {
        Auth::requireUser($pdo, ['admin']);
        $rows = $pdo->query(
            "SELECT p.reference, p.created_at, u.name AS payer, p.type, p.detail, p.amount, COALESCE(p.method, '—') AS method, p.status
             FROM payments p INNER JOIN users u ON u.id = p.payer_id
             WHERE p.type IN ('verification', 'promotion')
             ORDER BY p.created_at DESC"
        )->fetchAll();

        $csvRows = [['Transaction', 'Date', 'Payer', 'Type', 'Detail', 'Amount (Rs)', 'Method', 'Status']];
        foreach ($rows as $r) {
            $csvRows[] = [
                $r['reference'],
                Helpers::formatDate($r['created_at']),
                $r['payer'],
                $r['type'] === 'verification' ? 'Verification fee' : 'Promotion fee',
                $r['detail'],
                $r['amount'],
                $r['method'],
                $r['status'],
            ];
        }
        Response::csv('hostel-finder-payments.csv', $csvRows);
    }

    public static function verificationAction(PDO $pdo, int $reqId, string $action): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare(
            "SELECT v.*, h.name AS hostel_name, p.status AS pay_status
             FROM verification_requests v
             INNER JOIN hostels h ON h.id = v.hostel_id
             LEFT JOIN payments p ON p.id = v.payment_id
             WHERE v.id = ? LIMIT 1"
        );
        $st->execute([$reqId]);
        $vr = $st->fetch();
        if (!$vr) {
            Response::error('Verification request not found.', 404);
        }

        if ($action === 'approve') {
            if ($vr['pay_status'] !== 'paid') {
                $settings = Helpers::settings($pdo);
                Response::error('Fee is unpaid — ask the owner to pay Rs ' . number_format($settings['verification_price']) . ' first', 422);
            }
            $pdo->prepare("UPDATE verification_requests SET status = 'approved', reviewed_by = ? WHERE id = ?")
                ->execute([(int)$admin['id'], $reqId]);
            $pdo->prepare('UPDATE hostels SET is_verified = 1 WHERE id = ?')->execute([(int)$vr['hostel_id']]);
            Helpers::audit($pdo, (int)$admin['id'], 'badge', 'verification_approved', 'hostel', (int)$vr['hostel_id'], $vr['hostel_name'] . ' received the Verified badge');
            Response::json(['message' => $vr['hostel_name'] . ' now shows the Verified badge']);
        }

        if ($action === 'reject') {
            $pdo->prepare("UPDATE verification_requests SET status = 'rejected', reviewed_by = ? WHERE id = ?")
                ->execute([(int)$admin['id'], $reqId]);
            Response::json(['message' => 'Verification request rejected — owner notified']);
        }
        Response::error('Invalid action.', 400);
    }

    public static function promotionAction(PDO $pdo, int $promoId, string $action): never
    {
        Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare('SELECT p.*, h.name AS hostel_name FROM promotions p INNER JOIN hostels h ON h.id = p.hostel_id WHERE p.id = ? LIMIT 1');
        $st->execute([$promoId]);
        $pr = $st->fetch();
        if (!$pr) {
            Response::error('Promotion not found.', 404);
        }
        $next = $action === 'pause' ? 'paused' : 'active';
        $pdo->prepare('UPDATE promotions SET status = ? WHERE id = ?')->execute([$next, $promoId]);
        if ($next === 'paused') {
            $pdo->prepare('UPDATE hostels SET promoted_until = NULL WHERE id = ?')->execute([(int)$pr['hostel_id']]);
        } else {
            $pdo->prepare('UPDATE hostels SET promoted_until = ? WHERE id = ?')->execute([$pr['ends_at'], (int)$pr['hostel_id']]);
        }
        Response::json(['message' => 'Promotion ' . $next . ' for ' . $pr['hostel_name']]);
    }

    public static function reportAction(PDO $pdo, int $reportId, string $action): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare('SELECT r.*, h.name AS hostel_name, h.owner_id FROM reports r INNER JOIN hostels h ON h.id = r.hostel_id WHERE r.id = ? LIMIT 1');
        $st->execute([$reportId]);
        $rp = $st->fetch();
        if (!$rp) {
            Response::error('Report not found.', 404);
        }

        if ($action === 'remove-listing') {
            $pdo->prepare('UPDATE hostels SET deleted_at = NOW() WHERE id = ?')->execute([(int)$rp['hostel_id']]);
            $pdo->prepare("UPDATE reports SET status = 'listing_removed' WHERE id = ?")->execute([$reportId]);
            Helpers::audit($pdo, (int)$admin['id'], 'flag', 'report_listing_removed', 'hostel', (int)$rp['hostel_id'], $rp['hostel_name'] . ' removed after a report');
            Helpers::notify($pdo, (int)$rp['owner_id'], 'hostel_removed', 'Listing removed', $rp['hostel_name'] . ' was removed following a report.');
            Response::json(['message' => 'Listing removed and report resolved']);
        }

        $next = $action === 'dismiss' ? 'dismissed' : 'resolved';
        $pdo->prepare('UPDATE reports SET status = ? WHERE id = ?')->execute([$next, $reportId]);
        Response::json(['message' => 'Report ' . $next]);
    }

    public static function reviewAction(PDO $pdo, int $reviewId, string $action): never
    {
        Auth::requireUser($pdo, ['admin']);
        if ($action === 'approve') {
            $pdo->prepare("UPDATE reviews SET status = 'published', is_hidden = 0 WHERE id = ?")->execute([$reviewId]);
            Response::json(['message' => 'Review approved and published']);
        }
        $pdo->prepare("UPDATE reviews SET status = 'hidden', is_hidden = 1 WHERE id = ?")->execute([$reviewId]);
        Response::json(['message' => 'Review hidden from seekers']);
    }

    public static function addCity(PDO $pdo): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        $b = Request::body();
        $name = trim((string)($b['name'] ?? ''));
        if ($name === '') {
            Response::error('Type a city name first', 422);
        }
        $dup = $pdo->prepare('SELECT id FROM cities WHERE LOWER(name) = LOWER(?) LIMIT 1');
        $dup->execute([$name]);
        if ($dup->fetch()) {
            Response::error($name . ' is already on Hostel Finder', 422);
        }
        $order = (int)$pdo->query('SELECT COALESCE(MAX(sort_order), 0) + 1 FROM cities')->fetchColumn();
        $pdo->prepare('INSERT INTO cities (name, is_active, sort_order) VALUES (?, 1, ?)')->execute([$name, $order]);
        Helpers::audit($pdo, (int)$admin['id'], 'pin', 'city_added', 'city', (int)$pdo->lastInsertId(), $name . ' added as a new city');
        Response::json(['message' => $name . ' added — owners there can now list hostels'], 201);
    }

    public static function toggleCity(PDO $pdo, int $cityId): never
    {
        Auth::requireUser($pdo, ['admin']);
        $b = Request::body();
        $st = $pdo->prepare('SELECT * FROM cities WHERE id = ? LIMIT 1');
        $st->execute([$cityId]);
        $c = $st->fetch();
        if (!$c) {
            Response::error('City not found.', 404);
        }
        $enabled = array_key_exists('enabled', $b) ? ($b['enabled'] ? 1 : 0) : ((int)$c['is_active'] === 1 ? 0 : 1);
        $pdo->prepare('UPDATE cities SET is_active = ? WHERE id = ?')->execute([$enabled, $cityId]);
        Response::json([
            'enabled' => (bool)$enabled,
            'message' => $enabled ? $c['name'] . ' is live again' : $c['name'] . ' disabled — its hostels are hidden from seekers',
        ]);
    }

    public static function updateSettings(PDO $pdo): never
    {
        Auth::requireUser($pdo, ['admin']);
        $b = Request::body();
        $map = [
            'commission_fee'        => $b['commission'] ?? ($b['commission_fee'] ?? null),
            'verification_price'    => $b['verification'] ?? ($b['verification_price'] ?? null),
            'promotion_price'       => $b['promotion'] ?? ($b['promotion_price'] ?? null),
            'auto_approve_listings' => array_key_exists('autoApprove', $b) ? ($b['autoApprove'] ? '1' : '0') : (array_key_exists('auto_approve_listings', $b) ? ($b['auto_approve_listings'] ? '1' : '0') : null),
            'maintenance_mode'      => array_key_exists('maintenance', $b) ? ($b['maintenance'] ? '1' : '0') : (array_key_exists('maintenance_mode', $b) ? ($b['maintenance_mode'] ? '1' : '0') : null),
            'banner_message'        => array_key_exists('banner', $b) ? trim((string)$b['banner']) : (array_key_exists('banner_message', $b) ? trim((string)$b['banner_message']) : null),
        ];

        $stmt = $pdo->prepare('INSERT INTO settings (`key`, `value`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)');
        foreach ($map as $k => $v) {
            if ($v !== null) {
                $stmt->execute([$k, (string)$v]);
            }
        }
        Response::json(['message' => 'Settings saved']);
    }

    public static function resolveSupport(PDO $pdo, int $ticketId): never
    {
        $admin = Auth::requireUser($pdo, ['admin']);
        $st = $pdo->prepare('SELECT id, user_id, subject FROM support_tickets WHERE id = ? LIMIT 1');
        $st->execute([$ticketId]);
        $t = $st->fetch();
        if (!$t) {
            Response::error('Support ticket not found.', 404);
        }
        $pdo->prepare("UPDATE support_tickets SET status = 'resolved' WHERE id = ?")->execute([$ticketId]);
        Helpers::notify($pdo, (int)$t['user_id'], 'support_resolved', 'Support request resolved', 'Your support request "' . $t['subject'] . '" has been reviewed and resolved by Hostel Finder.');
        Helpers::audit($pdo, (int)$admin['id'], 'check', 'support_resolved', 'support_ticket', $ticketId, 'Support ticket #' . $ticketId . ' marked resolved');
        Response::json(['message' => 'Support request #' . $ticketId . ' resolved']);
    }
}
