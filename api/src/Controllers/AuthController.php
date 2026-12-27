<?php
declare(strict_types=1);

final class AuthController
{
    public static function register(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'register', 20, 600);
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $b = Request::body();

        $role = strtolower(trim((string)($b['role'] ?? 'seeker')));
        if ($role === 'student') {
            $role = 'seeker';
        }
        // Admin accounts can NEVER be created via public mobile registration
        if (!in_array($role, ['seeker', 'owner'], true)) {
            Response::error('Invalid account role.', 422, ['role' => ['Role must be seeker or owner.']]);
        }

        $name = trim((string)($b['name'] ?? ''));
        $identifier = trim((string)($b['identifier'] ?? ''));
        $email = trim((string)($b['email'] ?? ''));
        $phone = Helpers::normalizePhone((string)($b['phone'] ?? ''));
        $password = (string)($b['password'] ?? '');

        if ($identifier !== '') {
            if (str_contains($identifier, '@')) {
                $email = strtolower($identifier);
            } else {
                $phone = Helpers::normalizePhone($identifier);
            }
        }
        $email = $email !== '' ? strtolower($email) : '';

        $errors = [];
        if (mb_strlen($name) < 3) {
            $errors['name'] = ['Please enter your full name.'];
        }
        if ($email === '' && $phone === '') {
            $errors['identifier'] = ['Enter a valid mobile number (03…) or email address.'];
        } else {
            if ($email !== '' && !Helpers::isValidEmail($email)) {
                $errors['email'] = ['Enter a valid email address.'];
            }
            if ($phone !== '' && !Helpers::isValidPhone($phone)) {
                $errors['phone'] = ['Enter a valid 11-digit mobile number starting with 03.'];
            }
        }
        if (mb_strlen($password) < 6) {
            $errors['password'] = ['Password must be at least 6 characters.'];
        }

        $seekerType = null;
        $university = null;
        $course = null;
        $organization = null;
        $designation = null;
        $stayReason = null;
        $cityName = trim((string)($b['city'] ?? ''));
        $primaryHostel = trim((string)($b['hostel_name'] ?? ($b['primary_hostel'] ?? '')));

        if ($role === 'seeker') {
            $seekerType = Helpers::seekerTypeCode((string)($b['seeker_type'] ?? 'student'));
            $detail = trim((string)($b['detail'] ?? ''));
            if ($seekerType === 'student') {
                $university = trim((string)($b['university'] ?? $detail));
                $course = trim((string)($b['course'] ?? ''));
                if (mb_strlen($university) < 2) {
                    $errors['university'] = ['Please enter your university or college name.'];
                }
            } elseif ($seekerType === 'working') {
                $organization = trim((string)($b['organization'] ?? $detail));
                $designation = trim((string)($b['designation'] ?? ''));
                if (mb_strlen($organization) < 2) {
                    $errors['organization'] = ['Please enter your organization or company name.'];
                }
            } else {
                // Other seekers do not need to supply a stay reason at signup (collected when applying)
                $rawReason = trim((string)($b['stay_reason'] ?? $detail));
                $stayReason = $rawReason !== '' ? $rawReason : null;
            }
        } else {
            if (mb_strlen($primaryHostel) < 2) {
                $errors['hostel_name'] = ['Please enter your hostel name.'];
            }
            if ($cityName === '') {
                $errors['city'] = ['Please select your city.'];
            }
        }

        if (!empty($errors)) {
            Response::error('Please fix the highlighted fields.', 422, $errors);
        }

        // Duplicate check
        if ($email !== '') {
            $st = $pdo->prepare('SELECT id FROM users WHERE email = ? AND deleted_at IS NULL LIMIT 1');
            $st->execute([$email]);
            if ($st->fetch()) {
                Response::error('An account with this mobile/email already exists. Please log in instead.', 422, ['email' => ['Email already registered.']]);
            }
        }
        if ($phone !== '') {
            $st = $pdo->prepare('SELECT id FROM users WHERE phone = ? AND deleted_at IS NULL LIMIT 1');
            $st->execute([$phone]);
            if ($st->fetch()) {
                Response::error('An account with this mobile/email already exists. Please log in instead.', 422, ['phone' => ['Mobile number already registered.']]);
            }
        }

        $hash = password_hash($password, PASSWORD_BCRYPT);
        $stmt = $pdo->prepare(
            'INSERT INTO users (role, name, email, phone, password_hash, seeker_type, university, course, organization, designation, stay_reason, city_name, primary_hostel)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $stmt->execute([
            $role,
            $name,
            $email !== '' ? $email : null,
            $phone !== '' ? $phone : null,
            $hash,
            $seekerType,
            $university,
            $course !== '' ? $course : null,
            $organization,
            $designation !== '' ? $designation : null,
            $stayReason,
            $cityName !== '' ? $cityName : null,
            $primaryHostel !== '' ? $primaryHostel : null,
        ]);

        $userId = (int)$pdo->lastInsertId();
        $user = $pdo->query("SELECT * FROM users WHERE id = $userId")->fetch();
        $token = Auth::issueToken($pdo, $userId, 'mobile');

        if ($role === 'seeker') {
            Helpers::audit($pdo, null, 'user', 'seeker_joined', 'user', $userId, $name . ' joined as a seeker (' . Helpers::seekerTypeShortLabel($seekerType) . ')' . ($cityName ? ' in ' . $cityName : ''));
        } else {
            Helpers::audit($pdo, null, 'building', 'owner_joined', 'user', $userId, $name . ' registered as a hostel owner in ' . $cityName);
        }

        Response::json([
            'token' => $token,
            'role'  => $user['role'],
            'user'  => Helpers::serializeUser($user),
        ], 201);
    }

    public static function ownerRegisterInit(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'owner_otp_init', 12, 600);
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $b = Request::body();

        $name = trim((string)($b['name'] ?? ''));
        $email = strtolower(trim((string)($b['email'] ?? '')));
        $cnicRaw = trim((string)($b['cnic'] ?? ''));
        $cnic = Helpers::normalizeCnic($cnicRaw);
        $phone = Helpers::normalizePhone((string)($b['phone'] ?? ''));
        $password = (string)($b['password'] ?? '');
        $confirmPassword = (string)($b['confirm_password'] ?? '');

        $errors = [];
        if (mb_strlen($name) < 3) {
            $errors['name'] = ['Please enter your full name (at least 3 characters).'];
        }
        if ($email === '' || !Helpers::isValidEmail($email)) {
            $errors['email'] = ['Enter a valid email address.'];
        }
        if ($cnicRaw === '' || !Helpers::isValidCnic($cnicRaw)) {
            $errors['cnic'] = ['Enter a valid 13-digit Pakistani CNIC (e.g. 12345-1234567-1).'];
        }
        if ($phone === '' || !Helpers::isValidPhone($phone)) {
            $errors['phone'] = ['Enter a valid 11-digit Pakistani mobile number starting with 03.'];
        }
        if (mb_strlen($password) < 6) {
            $errors['password'] = ['Password must be at least 6 characters.'];
        }
        if ($confirmPassword !== '' && $confirmPassword !== $password) {
            $errors['confirm_password'] = ['Passwords do not match.'];
        } elseif (!array_key_exists('confirm_password', $b) || $confirmPassword === '') {
            $errors['confirm_password'] = ['Please confirm your password.'];
        }

        if (!empty($errors)) {
            Response::error('Please fix the highlighted fields.', 422, $errors);
        }

        // Duplicate account checks across email, phone, and CNIC
        $st = $pdo->prepare('SELECT id FROM users WHERE LOWER(email) = ? AND deleted_at IS NULL LIMIT 1');
        $st->execute([$email]);
        if ($st->fetch()) {
            Response::error('An account with this email already exists. Please log in instead.', 422, [
                'email' => ['This email address is already registered.'],
            ]);
        }

        $st = $pdo->prepare('SELECT id FROM users WHERE phone = ? AND deleted_at IS NULL LIMIT 1');
        $st->execute([$phone]);
        if ($st->fetch()) {
            Response::error('An account with this mobile number already exists. Please log in instead.', 422, [
                'phone' => ['This mobile number is already registered.'],
            ]);
        }

        $st = $pdo->prepare('SELECT id FROM users WHERE cnic = ? AND deleted_at IS NULL LIMIT 1');
        $st->execute([$cnic]);
        if ($st->fetch()) {
            Response::error('An account with this CNIC number is already registered.', 422, [
                'cnic' => ['This CNIC number is already registered.'],
            ]);
        }

        // Cooldown check if an active OTP was just sent to this email
        $recent = $pdo->prepare(
            "SELECT id, TIMESTAMPDIFF(SECOND, last_sent_at, NOW()) AS elapsed
             FROM email_otps
             WHERE LOWER(email) = ? AND purpose = 'owner_register' AND used_at IS NULL
             ORDER BY id DESC LIMIT 1"
        );
        $recent->execute([$email]);
        $prev = $recent->fetch();
        if ($prev && (int)$prev['elapsed'] < 45) {
            $wait = 45 - (int)$prev['elapsed'];
            Response::error("A verification code was just sent. Please wait {$wait} seconds before requesting another.", 429);
        }

        $code = (string)random_int(100000, 999999);
        $expiresMinutes = 10;
        $payload = json_encode([
            'name'          => $name,
            'email'         => $email,
            'phone'         => $phone,
            'cnic'          => $cnic,
            'password_hash' => password_hash($password, PASSWORD_BCRYPT),
        ], JSON_UNESCAPED_UNICODE);

        // Invalidate previous unused OTPs for this email
        $pdo->prepare("UPDATE email_otps SET used_at = NOW() WHERE LOWER(email) = ? AND purpose = 'owner_register' AND used_at IS NULL")
            ->execute([$email]);

        $pdo->prepare(
            "INSERT INTO email_otps (email, purpose, code_hash, payload_json, attempts, resend_count, last_sent_at, expires_at)
             VALUES (?, 'owner_register', ?, ?, 0, 0, NOW(), DATE_ADD(NOW(), INTERVAL ? MINUTE))"
        )->execute([$email, hash('sha256', $code), $payload, $expiresMinutes]);
        $otpId = (int)$pdo->lastInsertId();

        $sent = Mailer::sendEmailVerificationOtp($email, $name, $code, $expiresMinutes);
        if (!$sent['ok']) {
            $pdo->prepare('DELETE FROM email_otps WHERE id = ?')->execute([$otpId]);
            Response::error('Unable to send verification email right now. Please check your email address or try again shortly.', 503);
        }

        Response::json([
            'otp_id'             => $otpId,
            'email'              => $email,
            'masked_email'       => Mailer::maskEmail($email),
            'resend_in_seconds'  => 60,
            'expires_in_minutes' => $expiresMinutes,
            'message'            => 'Verification code sent to ' . Mailer::maskEmail($email) . '.',
        ]);
    }

    public static function ownerRegisterResend(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'owner_otp_resend', 10, 600);
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $b = Request::body();

        $otpId = (int)($b['otp_id'] ?? 0);
        $email = strtolower(trim((string)($b['email'] ?? '')));
        $newEmail = strtolower(trim((string)($b['new_email'] ?? '')));

        if ($otpId > 0) {
            $st = $pdo->prepare("SELECT * FROM email_otps WHERE id = ? AND purpose = 'owner_register' AND used_at IS NULL LIMIT 1");
            $st->execute([$otpId]);
        } elseif ($email !== '') {
            $st = $pdo->prepare("SELECT * FROM email_otps WHERE LOWER(email) = ? AND purpose = 'owner_register' AND used_at IS NULL ORDER BY id DESC LIMIT 1");
            $st->execute([$email]);
        } else {
            Response::error('Registration session not found. Please start again.', 422);
        }

        $row = $st->fetch();
        if (!$row) {
            Response::error('Your registration session expired. Please submit your details again.', 422);
        }

        $elapsed = (int)$pdo->query('SELECT TIMESTAMPDIFF(SECOND, ' . $pdo->quote((string)$row['last_sent_at']) . ', NOW())')->fetchColumn();
        if ($elapsed < 60 && $newEmail === '') {
            $wait = 60 - $elapsed;
            Response::error("Please wait {$wait} seconds before requesting a new code.", 429);
        }

        if ((int)$row['resend_count'] >= 5) {
            Response::error('Too many resend attempts. Please wait 10 minutes and try again.', 429);
        }

        $payload = json_decode((string)$row['payload_json'], true);
        if (!is_array($payload)) {
            Response::error('Invalid registration session. Please start again.', 422);
        }

        $targetEmail = $newEmail !== '' ? $newEmail : strtolower((string)$row['email']);
        if (!Helpers::isValidEmail($targetEmail)) {
            Response::error('Enter a valid email address.', 422, ['email' => ['Enter a valid email address.']]);
        }

        if ($newEmail !== '' && $newEmail !== strtolower((string)$row['email'])) {
            $dup = $pdo->prepare('SELECT id FROM users WHERE LOWER(email) = ? AND deleted_at IS NULL LIMIT 1');
            $dup->execute([$targetEmail]);
            if ($dup->fetch()) {
                Response::error('This email address is already registered. Use a different email or log in.', 422, [
                    'email' => ['Email already registered.'],
                ]);
            }
            $payload['email'] = $targetEmail;
        }

        $code = (string)random_int(100000, 999999);
        $expiresMinutes = 10;
        $sent = Mailer::sendEmailVerificationOtp($targetEmail, (string)($payload['name'] ?? 'Hostel Owner'), $code, $expiresMinutes);
        if (!$sent['ok']) {
            Response::error('Unable to send verification email right now. Please try again shortly.', 503);
        }

        $pdo->prepare(
            'UPDATE email_otps
             SET email = ?, code_hash = ?, payload_json = ?, attempts = 0, resend_count = resend_count + 1, last_sent_at = NOW(), expires_at = DATE_ADD(NOW(), INTERVAL ? MINUTE)
             WHERE id = ?'
        )->execute([
            $targetEmail,
            hash('sha256', $code),
            json_encode($payload, JSON_UNESCAPED_UNICODE),
            $expiresMinutes,
            (int)$row['id'],
        ]);

        Response::json([
            'otp_id'             => (int)$row['id'],
            'email'              => $targetEmail,
            'masked_email'       => Mailer::maskEmail($targetEmail),
            'resend_in_seconds'  => 60,
            'expires_in_minutes' => $expiresMinutes,
            'message'            => 'A new verification code was sent to ' . Mailer::maskEmail($targetEmail) . '.',
        ]);
    }

    public static function ownerRegisterVerify(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'owner_otp_verify', 20, 600);
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $b = Request::body();

        $otpId = (int)($b['otp_id'] ?? 0);
        $email = strtolower(trim((string)($b['email'] ?? '')));
        $otp = preg_replace('/\D+/', '', trim((string)($b['otp'] ?? ($b['code'] ?? '')))) ?? '';

        if (!preg_match('/^\d{6}$/', $otp)) {
            Response::error('Enter the 6-digit verification code sent to your email.', 422, [
                'otp' => ['Enter a valid 6-digit code.'],
            ]);
        }

        if ($otpId > 0) {
            $st = $pdo->prepare("SELECT * FROM email_otps WHERE id = ? AND purpose = 'owner_register' AND used_at IS NULL LIMIT 1");
            $st->execute([$otpId]);
        } elseif ($email !== '') {
            $st = $pdo->prepare("SELECT * FROM email_otps WHERE LOWER(email) = ? AND purpose = 'owner_register' AND used_at IS NULL ORDER BY id DESC LIMIT 1");
            $st->execute([$email]);
        } else {
            Response::error('Verification session not found. Please start registration again.', 422);
        }

        $row = $st->fetch();
        if (!$row) {
            Response::error('Verification session expired or already used. Please request a new code.', 422);
        }

        if (strtotime((string)$row['expires_at']) <= time()) {
            Response::error('This verification code has expired. Tap Resend Code to get a fresh one.', 422, [
                'otp' => ['Verification code expired.'],
            ]);
        }

        if ((int)$row['attempts'] >= 5) {
            Response::error('Too many incorrect attempts. Tap Resend Code to request a new code.', 429, [
                'otp' => ['Too many failed attempts.'],
            ]);
        }

        if (!hash_equals((string)$row['code_hash'], hash('sha256', $otp))) {
            $pdo->prepare('UPDATE email_otps SET attempts = attempts + 1 WHERE id = ?')->execute([(int)$row['id']]);
            $left = max(0, 5 - ((int)$row['attempts'] + 1));
            $suffix = $left > 0 ? " ({$left} attempts left)" : ' — please request a new code.';
            Response::error('Incorrect verification code' . $suffix, 422, [
                'otp' => ['Incorrect verification code.'],
            ]);
        }

        $payload = json_decode((string)$row['payload_json'], true);
        if (!is_array($payload)) {
            Response::error('Invalid registration session. Please register again.', 422);
        }

        $regEmail = strtolower((string)($payload['email'] ?? $row['email']));
        $regPhone = (string)($payload['phone'] ?? '');
        $regCnic = (string)($payload['cnic'] ?? '');
        $regName = (string)($payload['name'] ?? '');
        $regHash = (string)($payload['password_hash'] ?? '');

        // Final uniqueness check inside transaction
        $pdo->beginTransaction();
        try {
            $dup = $pdo->prepare('SELECT id FROM users WHERE (LOWER(email) = ? OR phone = ? OR cnic = ?) AND deleted_at IS NULL LIMIT 1');
            $dup->execute([$regEmail, $regPhone, $regCnic]);
            if ($dup->fetch()) {
                $pdo->rollBack();
                Response::error('An account with this email, mobile number, or CNIC already exists. Please log in instead.', 422);
            }

            $ins = $pdo->prepare(
                "INSERT INTO users (role, name, email, phone, cnic, password_hash, is_verified, owner_verification_status, email_verified_at)
                 VALUES ('owner', ?, ?, ?, ?, ?, 0, 'not_verified', NOW())"
            );
            $ins->execute([$regName, $regEmail, $regPhone, $regCnic, $regHash]);
            $userId = (int)$pdo->lastInsertId();

            $pdo->prepare('UPDATE email_otps SET used_at = NOW() WHERE id = ?')->execute([(int)$row['id']]);
            $pdo->commit();
        } catch (Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }

        $userStmt = $pdo->prepare('SELECT * FROM users WHERE id = ?');
        $userStmt->execute([$userId]);
        $user = $userStmt->fetch();
        $token = Auth::issueToken($pdo, $userId, 'mobile');

        Helpers::audit($pdo, null, 'building', 'owner_joined', 'user', $userId, $regName . ' registered as a hostel owner (email verified, owner verification pending)');
        Helpers::notify(
            $pdo,
            $userId,
            'owner_welcome',
            'Welcome to Hostel Finder',
            'Your email is verified. Complete your hostel owner verification to list and manage hostels.'
        );

        Response::json([
            'token'   => $token,
            'role'    => 'owner',
            'user'    => Helpers::serializeUser($user),
            'message' => 'Email verified! Welcome to Hostel Finder.',
        ], 201);
    }

    public static function login(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'login', 25, 300);
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $b = Request::body();

        $identifier = trim((string)($b['identifier'] ?? ($b['email'] ?? ($b['phone'] ?? ''))));
        $password = (string)($b['password'] ?? '');
        $expectedRole = strtolower(trim((string)($b['role'] ?? '')));
        if ($expectedRole === 'student') {
            $expectedRole = 'seeker';
        }

        if ($identifier === '' || $password === '') {
            Response::error('Enter your mobile number or email and password.', 422);
        }

        $isEmail = str_contains($identifier, '@');
        $lookup = $isEmail ? strtolower($identifier) : Helpers::normalizePhone($identifier);

        $sql = $isEmail
            ? 'SELECT * FROM users WHERE LOWER(email) = ? AND deleted_at IS NULL LIMIT 1'
            : 'SELECT * FROM users WHERE phone = ? AND deleted_at IS NULL LIMIT 1';
        $stmt = $pdo->prepare($sql);
        $stmt->execute([$lookup]);
        $user = $stmt->fetch();

        // Admin accounts cannot log in through the mobile /auth/login endpoint
        if (!$user || $user['role'] === 'admin' || !password_verify($password, (string)$user['password_hash'])) {
            Response::error('Incorrect mobile/email or password. Please check your details and try again.', 401);
        }

        if ($expectedRole !== '' && $user['role'] !== $expectedRole) {
            $label = $expectedRole === 'owner' ? 'hostel owner' : 'hostel seeker';
            Response::error("This account is not a $label account. Please switch to the correct login option.", 403);
        }

        if ((int)$user['is_suspended'] === 1) {
            Response::error('Your account has been suspended. Please contact Hostel Finder support.', 403);
        }

        $token = Auth::issueToken($pdo, (int)$user['id'], 'mobile');

        Response::json([
            'token' => $token,
            'role'  => $user['role'],
            'user'  => Helpers::serializeUser($user),
        ]);
    }

    public static function logout(PDO $pdo): never
    {
        Auth::requireUser($pdo);
        Auth::revokeCurrentToken($pdo);
        Response::json(['message' => 'Logged out']);
    }

    public static function me(PDO $pdo): never
    {
        Helpers::ensureOwnerAndRoomSchema($pdo);
        $user = Auth::requireUser($pdo);
        Response::json(['user' => Helpers::serializeUser($user)]);
    }

    public static function updatePreferences(PDO $pdo): never
    {
        $user = Auth::requireUser($pdo, ['seeker', 'owner']);
        $b = Request::body();
        if (array_key_exists('notifications_on', $b)) {
            $on = $b['notifications_on'] ? 1 : 0;
            $pdo->prepare('UPDATE users SET notifications_on = ? WHERE id = ?')->execute([$on, (int)$user['id']]);
        }
        $fresh = $pdo->prepare('SELECT * FROM users WHERE id = ?');
        $fresh->execute([(int)$user['id']]);
        Response::json(['user' => Helpers::serializeUser($fresh->fetch())]);
    }

    public static function updateProfile(PDO $pdo): never
    {
        $user = Auth::requireUser($pdo, ['seeker', 'owner']);
        $uid = (int)$user['id'];
        $b = Request::body();

        $name = array_key_exists('name', $b) ? trim((string)$b['name']) : (string)$user['name'];
        $email = array_key_exists('email', $b) ? strtolower(trim((string)$b['email'])) : (string)($user['email'] ?? '');
        $phone = array_key_exists('phone', $b) ? Helpers::normalizePhone((string)$b['phone']) : (string)($user['phone'] ?? '');
        $city = array_key_exists('city', $b) ? trim((string)$b['city']) : (string)($user['city_name'] ?? '');

        $errors = [];
        if (mb_strlen($name) < 3) {
            $errors['name'] = ['Please enter your full name.'];
        }
        if ($email === '' && $phone === '') {
            $errors['email'] = ['Keep at least a valid email or mobile number on your account.'];
        }
        if ($email !== '' && !Helpers::isValidEmail($email)) {
            $errors['email'] = ['Enter a valid email address.'];
        }
        if ($phone !== '' && !Helpers::isValidPhone($phone)) {
            $errors['phone'] = ['Enter a valid 11-digit mobile number starting with 03.'];
        }
        if (!empty($errors)) {
            Response::error('Please fix the highlighted fields.', 422, $errors);
        }

        if ($email !== '') {
            $dup = $pdo->prepare('SELECT id FROM users WHERE LOWER(email) = ? AND id != ? AND deleted_at IS NULL LIMIT 1');
            $dup->execute([$email, $uid]);
            if ($dup->fetch()) {
                Response::error('This email address is already used by another account.', 422, ['email' => ['Email already in use.']]);
            }
        }
        if ($phone !== '') {
            $dup = $pdo->prepare('SELECT id FROM users WHERE phone = ? AND id != ? AND deleted_at IS NULL LIMIT 1');
            $dup->execute([$phone, $uid]);
            if ($dup->fetch()) {
                Response::error('This mobile number is already used by another account.', 422, ['phone' => ['Mobile number already in use.']]);
            }
        }

        $pdo->prepare('UPDATE users SET name = ?, email = ?, phone = ?, city_name = ? WHERE id = ?')
            ->execute([$name, $email !== '' ? $email : null, $phone !== '' ? $phone : null, $city !== '' ? $city : null, $uid]);

        $fresh = $pdo->prepare('SELECT * FROM users WHERE id = ?');
        $fresh->execute([$uid]);
        Response::json([
            'message' => 'Profile updated.',
            'user'    => Helpers::serializeUser($fresh->fetch()),
        ]);
    }

    public static function changePassword(PDO $pdo): never
    {
        $user = Auth::requireUser($pdo, ['seeker', 'owner']);
        $uid = (int)$user['id'];
        $b = Request::body();

        $current = (string)($b['current_password'] ?? '');
        $next = (string)($b['new_password'] ?? '');

        if (!password_verify($current, (string)$user['password_hash'])) {
            Response::error('Current password is incorrect.', 422, ['current_password' => ['Incorrect password.']]);
        }
        if (mb_strlen($next) < 6) {
            Response::error('New password must be at least 6 characters.', 422, ['new_password' => ['At least 6 characters.']]);
        }

        $pdo->prepare('UPDATE users SET password_hash = ? WHERE id = ?')
            ->execute([password_hash($next, PASSWORD_BCRYPT), $uid]);

        Response::json(['message' => 'Password updated successfully.']);
    }

    public static function forgotPassword(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'forgot', 10, 600);
        $b = Request::body();
        $identifier = trim((string)($b['identifier'] ?? ($b['email'] ?? '')));
        if ($identifier === '' || (!Helpers::isValidEmail($identifier) && !Helpers::isValidPhone($identifier))) {
            Response::error('Enter a valid mobile number (03…) or email address.', 422, [
                'identifier' => ['Enter a valid mobile number (03…) or email address.'],
            ]);
        }

        $isEmail = str_contains($identifier, '@');
        $lookup = $isEmail ? strtolower($identifier) : Helpers::normalizePhone($identifier);
        $stmt = $pdo->prepare($isEmail
            ? 'SELECT id, email, phone, name FROM users WHERE LOWER(email) = ? AND role != "admin" AND deleted_at IS NULL LIMIT 1'
            : 'SELECT id, email, phone, name FROM users WHERE phone = ? AND role != "admin" AND deleted_at IS NULL LIMIT 1');
        $stmt->execute([$lookup]);
        $user = $stmt->fetch();

        if (!$user) {
            Response::error('No seeker or owner account was found with that email or mobile number.', 404);
        }

        $targetEmail = trim((string)($user['email'] ?? ''));
        if ($targetEmail === '' || !Helpers::isValidEmail($targetEmail)) {
            Response::error(
                'This mobile-only account has no email address linked for OTP delivery. Please add an email in Profile or contact Hostel Finder support.',
                422
            );
        }

        Helpers::ensurePasswordResetTokenColumn($pdo);
        $code = (string)random_int(100000, 999999);
        $rawToken = bin2hex(random_bytes(32));
        $pdo->prepare('UPDATE password_resets SET used_at = NOW() WHERE user_id = ? AND used_at IS NULL')
            ->execute([(int)$user['id']]);
        $pdo->prepare(
            'INSERT INTO password_resets (user_id, code_hash, token_hash, expires_at) VALUES (?, ?, ?, DATE_ADD(NOW(), INTERVAL 30 MINUTE))'
        )->execute([(int)$user['id'], hash('sha256', $code), hash('sha256', $rawToken)]);

        $baseUrl = rtrim((string)Config::get('app_url', 'https://hostelfinder.makdeveloperspk.com'), '/');
        $resetUrl = $baseUrl . '/reset-password?token=' . $rawToken;

        $sent = Mailer::sendPasswordResetLink($targetEmail, (string)$user['name'], $resetUrl, $code, 'Hostel Finder');
        if (!$sent['ok']) {
            Response::error(
                'Unable to send reset email right now. Please try again shortly or contact support.',
                503
            );
        }

        $masked = Mailer::maskEmail($targetEmail);
        Response::json([
            'message'      => 'A password reset link and 6-digit code have been sent to ' . $masked . '. Click the link in your email to set a new password (or enter the code below).',
            'masked_email' => $masked,
            'channel'      => 'email',
        ]);
    }

    public static function resetPassword(PDO $pdo): never
    {
        Helpers::rateLimit($pdo, 'reset', 15, 600);
        $b = Request::body();
        $identifier = trim((string)($b['identifier'] ?? ''));
        $code = trim((string)($b['code'] ?? ''));
        $newPass = (string)($b['password'] ?? '');

        if ($identifier === '' || $code === '' || mb_strlen($newPass) < 6) {
            Response::error('Provide your mobile/email, 6-digit reset code, and new password (at least 6 characters).', 422);
        }

        $isEmail = str_contains($identifier, '@');
        $lookup = $isEmail ? strtolower($identifier) : Helpers::normalizePhone($identifier);
        $stmt = $pdo->prepare($isEmail
            ? 'SELECT id FROM users WHERE LOWER(email) = ? AND role != "admin" AND deleted_at IS NULL LIMIT 1'
            : 'SELECT id FROM users WHERE phone = ? AND role != "admin" AND deleted_at IS NULL LIMIT 1');
        $stmt->execute([$lookup]);
        $user = $stmt->fetch();

        if (!$user) {
            Response::error('Invalid or expired reset code.', 422);
        }

        $rs = $pdo->prepare(
            'SELECT id FROM password_resets WHERE user_id = ? AND code_hash = ? AND used_at IS NULL AND expires_at > NOW() ORDER BY id DESC LIMIT 1'
        );
        $rs->execute([(int)$user['id'], hash('sha256', $code)]);
        $reset = $rs->fetch();

        if (!$reset) {
            Response::error('Invalid or expired reset code.', 422);
        }

        $pdo->prepare('UPDATE users SET password_hash = ? WHERE id = ?')
            ->execute([password_hash($newPass, PASSWORD_BCRYPT), (int)$user['id']]);
        $pdo->prepare('UPDATE password_resets SET used_at = NOW() WHERE id = ?')
            ->execute([(int)$reset['id']]);
        Auth::revokeAllForUser($pdo, (int)$user['id']);

        Response::json(['message' => 'Password updated. Please log in with your new password.']);
    }
}
