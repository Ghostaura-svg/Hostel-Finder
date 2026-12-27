<?php
declare(strict_types=1);

/**
 * Zero-dependency Mailer supporting authenticated SMTP (SSL/STARTTLS)
 * with clean Hostinger sendmail fallback. Never suppresses delivery status.
 */
final class Mailer
{
    public static function maskEmail(string $email): string
    {
        $parts = explode('@', trim($email), 2);
        if (count($parts) !== 2) {
            return $email;
        }
        [$local, $domain] = $parts;
        $len = strlen($local);
        if ($len <= 2) {
            $masked = substr($local, 0, 1) . '***';
        } else {
            $masked = substr($local, 0, 2) . str_repeat('*', min(5, $len - 2)) . substr($local, -1);
        }
        return $masked . '@' . $domain;
    }

    /**
     * Send an email and return ['ok' => bool, 'transport' => string, 'error' => ?string].
     */
    public static function send(string $to, string $subject, string $textBody, ?string $htmlBody = null): array
    {
        $to = trim($to);
        if (!filter_var($to, FILTER_VALIDATE_EMAIL)) {
            return ['ok' => false, 'transport' => 'none', 'error' => 'Invalid recipient email address.'];
        }

        $mailCfg = Config::get('mail', []);
        $host = trim((string)($mailCfg['host'] ?? ''));
        $port = (int)($mailCfg['port'] ?? 465);
        $user = trim((string)($mailCfg['username'] ?? ''));
        $pass = (string)($mailCfg['password'] ?? '');
        $enc  = strtolower(trim((string)($mailCfg['encryption'] ?? ($port === 465 ? 'ssl' : 'tls'))));
        $fromEmail = trim((string)($mailCfg['from_email'] ?? ''));
        if ($fromEmail === '' || !filter_var($fromEmail, FILTER_VALIDATE_EMAIL)) {
            $fromEmail = ($user !== '' && filter_var($user, FILTER_VALIDATE_EMAIL))
                ? $user
                : 'noreply@makdeveloperspk.com';
        }
        $fromName = trim((string)($mailCfg['from_name'] ?? 'Hostel Finder'));

        $boundary = 'hh_' . bin2hex(random_bytes(12));
        $encodedSubject = '=?UTF-8?B?' . base64_encode($subject) . '?=';
        $fromHeader = sprintf('"%s" <%s>', str_replace('"', '', $fromName), $fromEmail);

        if ($htmlBody !== null && $htmlBody !== '') {
            $encodedText = chunk_split(base64_encode($textBody), 76, "\r\n");
            $encodedHtml = chunk_split(base64_encode($htmlBody), 76, "\r\n");
            $mimeHeaders = [
                'MIME-Version: 1.0',
                'Content-Type: multipart/alternative; boundary="' . $boundary . '"',
            ];
            $mimeBody = "--{$boundary}\r\n"
                . "Content-Type: text/plain; charset=UTF-8\r\n"
                . "Content-Transfer-Encoding: base64\r\n\r\n"
                . $encodedText . "\r\n"
                . "--{$boundary}\r\n"
                . "Content-Type: text/html; charset=UTF-8\r\n"
                . "Content-Transfer-Encoding: base64\r\n\r\n"
                . $encodedHtml . "\r\n"
                . "--{$boundary}--\r\n";
        } else {
            $mimeHeaders = [
                'MIME-Version: 1.0',
                'Content-Type: text/plain; charset=UTF-8',
                'Content-Transfer-Encoding: base64',
            ];
            $mimeBody = chunk_split(base64_encode($textBody), 76, "\r\n");
        }

        if ($host !== '' && $user !== '' && $pass !== '') {
            return self::sendSmtp(
                $host,
                $port,
                $enc,
                $user,
                $pass,
                $fromEmail,
                $fromHeader,
                $to,
                $encodedSubject,
                $mimeHeaders,
                $mimeBody
            );
        }

        // Fallback to Hostinger local sendmail (/usr/sbin/hsendmail -t)
        $headers = array_merge([
            'From: ' . $fromHeader,
            'Reply-To: ' . $fromEmail,
            'X-Mailer: HostelFinder-PHP',
        ], $mimeHeaders);

        $ok = mail($to, $encodedSubject, $mimeBody, implode("\r\n", $headers), '-f' . $fromEmail);
        return [
            'ok'        => $ok,
            'transport' => 'sendmail',
            'error'     => $ok ? null : 'Host mail transport rejected the message. Configure SMTP credentials in server .env.',
        ];
    }

    public static function sendPasswordResetLink(
        string $to,
        string $name,
        string $resetUrl,
        string $code,
        string $scopeLabel = 'Hostel Finder'
    ): array {
        $safeName = htmlspecialchars($name !== '' ? $name : 'User', ENT_QUOTES, 'UTF-8');
        $safeUrl = htmlspecialchars($resetUrl, ENT_QUOTES, 'UTF-8');
        $safeCode = htmlspecialchars($code, ENT_QUOTES, 'UTF-8');
        $safeScope = htmlspecialchars($scopeLabel, ENT_QUOTES, 'UTF-8');
        $baseUrl = rtrim((string)Config::get('app_url', 'https://hostelfinder.makdeveloperspk.com'), '/');
        $logoUrl = htmlspecialchars($baseUrl . '/assets/app-icon.png', ENT_QUOTES, 'UTF-8');

        $subject = "{$scopeLabel} — Reset Your Password";
        $text = "Assalam-o-Alaikum {$name},\n\n"
            . "We received a request to reset your {$scopeLabel} password.\n\n"
            . "Click the link below to choose a new password (valid for 30 minutes):\n"
            . "{$resetUrl}\n\n"
            . "Or enter this 6-digit verification code in the app/login screen: {$code}\n\n"
            . "If you did not request a password reset, you can safely ignore this email.\n\n"
            . "— Hostel Finder Team";

        $html = '<!doctype html><html lang="en"><head>'
            . '<meta charset="utf-8">'
            . '<meta name="viewport" content="width=device-width,initial-scale=1.0">'
            . '<meta name="x-apple-disable-message-reformatting">'
            . '<title>' . $safeScope . ' — Reset Your Password</title>'
            . '<style>'
            . '@media only screen and (max-width:600px){'
            . '.hh-outer{padding:12px 10px!important}'
            . '.hh-card{border-radius:16px!important}'
            . '.hh-head{padding:18px 18px!important}'
            . '.hh-body{padding:20px 18px!important}'
            . '.hh-btn{display:block!important;width:100%!important;box-sizing:border-box!important;text-align:center!important;padding:14px 16px!important}'
            . '.hh-code{font-size:22px!important;letter-spacing:4px!important}'
            . '}'
            . '</style></head>'
            . '<body style="margin:0;padding:0;background:#F4F2EB;font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,Arial,Helvetica,sans-serif;color:#14181D;-webkit-text-size-adjust:100%">'
            . '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background:#F4F2EB;width:100%">'
            . '<tr><td align="center" class="hh-outer" style="padding:24px 14px">'
            . '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" class="hh-card" style="max-width:540px;width:100%;background:#ffffff;border-radius:18px;overflow:hidden;border:1px solid #E8EAEC">'
            // Header with real Hostel Finder Stay Pin logo icon
            . '<tr><td class="hh-head" style="background:#101C2C;padding:20px 24px">'
            . '<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%"><tr>'
            . '<td width="52" valign="middle" style="width:52px;padding-right:12px">'
            . '<img src="' . $logoUrl . '" alt="Hostel Finder" width="44" height="44" style="display:block;width:44px;height:44px;border-radius:12px;border:0">'
            . '</td>'
            . '<td valign="middle">'
            . '<div style="font-size:18px;font-weight:700;color:#F4F2EB;line-height:1.2;letter-spacing:-0.2px">' . $safeScope . '</div>'
            . '<div style="font-size:12px;color:#9FB4C4;margin-top:3px">Password Reset Verification</div>'
            . '</td>'
            . '</tr></table>'
            . '</td></tr>'
            // Body
            . '<tr><td class="hh-body" style="padding:24px 24px 26px">'
            . '<p style="margin:0 0 12px;font-size:15px;line-height:1.5;color:#14181D">Assalam-o-Alaikum <strong>' . $safeName . '</strong>,</p>'
            . '<p style="margin:0 0 20px;font-size:14px;color:#525C66;line-height:1.6">Tap the button below to open the secure password reset page and choose your new password. This link expires in <strong>30 minutes</strong>.</p>'
            . '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:0 0 20px"><tr><td align="center">'
            . '<a href="' . $safeUrl . '" class="hh-btn" style="display:inline-block;background:#3D9B91;color:#ffffff;text-decoration:none;font-size:15px;font-weight:700;padding:14px 30px;border-radius:999px">Reset Password</a>'
            . '</td></tr></table>'
            . '<p style="margin:0 0 16px;font-size:12.5px;color:#6E767F;line-height:1.55;word-break:break-word">If the button does not open, copy and paste this link into your browser:<br>'
            . '<a href="' . $safeUrl . '" style="color:#2C7D74;word-break:break-all">' . $safeUrl . '</a></p>'
            . '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:0 0 18px"><tr><td align="center" style="background:#E4F2EF;border:1px solid #BFE3DC;border-radius:14px;padding:14px 12px">'
            . '<div style="font-size:11.5px;color:#2C7D74;font-weight:600;margin-bottom:6px">Or enter this 6-digit code in the app / login screen:</div>'
            . '<div class="hh-code" style="font-size:26px;font-weight:800;letter-spacing:6px;color:#101C2C;font-family:monospace">' . $safeCode . '</div>'
            . '</td></tr></table>'
            . '<p style="margin:0;font-size:12px;color:#6E767F;line-height:1.55">If you did not request this reset, you can safely ignore this email — your password will stay unchanged.</p>'
            . '</td></tr>'
            // Footer
            . '<tr><td style="background:#F6F7F8;padding:14px 24px;border-top:1px solid #E8EAEC;text-align:center;font-size:11.5px;color:#6E767F">'
            . '&copy; ' . date('Y') . ' Hostel Finder &middot; Verified Hostels &amp; Living Areas in Pakistan'
            . '</td></tr>'
            . '</table>'
            . '</td></tr></table></body></html>';

        return self::send($to, $subject, $text, $html);
    }

    public static function sendEmailVerificationOtp(string $to, string $name, string $code, int $expiresMinutes = 10): array
    {
        $safeName = htmlspecialchars($name !== '' ? $name : 'Hostel Owner', ENT_QUOTES, 'UTF-8');
        $safeCode = htmlspecialchars($code, ENT_QUOTES, 'UTF-8');
        $baseUrl = rtrim((string)Config::get('app_url', 'https://hostelfinder.makdeveloperspk.com'), '/');
        $logoUrl = htmlspecialchars($baseUrl . '/assets/app-icon.png', ENT_QUOTES, 'UTF-8');

        $subject = 'Hostel Finder — Verify Your Email';
        $text = "Assalam-o-Alaikum {$name},\n\n"
            . "Use the verification code below to confirm your email address and complete your Hostel Finder account registration:\n\n"
            . "{$code}\n\n"
            . "This code expires in {$expiresMinutes} minutes.\n"
            . "If you did not create a Hostel Finder account, you can safely ignore this email.\n\n"
            . "— Hostel Finder Team";

        $html = '<!doctype html><html lang="en"><head>'
            . '<meta charset="utf-8">'
            . '<meta name="viewport" content="width=device-width,initial-scale=1.0">'
            . '<meta name="x-apple-disable-message-reformatting">'
            . '<title>Hostel Finder — Verify Your Email</title>'
            . '<style>'
            . '@media only screen and (max-width:600px){'
            . '.hh-outer{padding:12px 10px!important}'
            . '.hh-card{border-radius:16px!important}'
            . '.hh-head{padding:18px 18px!important}'
            . '.hh-body{padding:20px 18px!important}'
            . '.hh-code{font-size:24px!important;letter-spacing:5px!important}'
            . '}'
            . '</style></head>'
            . '<body style="margin:0;padding:0;background:#F4F2EB;font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,Arial,Helvetica,sans-serif;color:#14181D;-webkit-text-size-adjust:100%">'
            . '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background:#F4F2EB;width:100%">'
            . '<tr><td align="center" class="hh-outer" style="padding:24px 14px">'
            . '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" class="hh-card" style="max-width:520px;width:100%;background:#ffffff;border-radius:18px;overflow:hidden;border:1px solid #E8EAEC">'
            . '<tr><td class="hh-head" style="background:#101C2C;padding:20px 24px">'
            . '<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%"><tr>'
            . '<td width="52" valign="middle" style="width:52px;padding-right:12px">'
            . '<img src="' . $logoUrl . '" alt="Hostel Finder" width="44" height="44" style="display:block;width:44px;height:44px;border-radius:12px;border:0">'
            . '</td>'
            . '<td valign="middle">'
            . '<div style="font-size:18px;font-weight:700;color:#F4F2EB;line-height:1.2">Hostel Finder</div>'
            . '<div style="font-size:12px;color:#9FB4C4;margin-top:3px">Email Verification Code</div>'
            . '</td>'
            . '</tr></table>'
            . '</td></tr>'
            . '<tr><td class="hh-body" style="padding:24px 24px 26px">'
            . '<p style="margin:0 0 12px;font-size:15px;line-height:1.5;color:#14181D">Assalam-o-Alaikum <strong>' . $safeName . '</strong>,</p>'
            . '<p style="margin:0 0 20px;font-size:14px;color:#525C66;line-height:1.6">Enter this 6-digit verification code in the Hostel Finder app to verify your email address and finish creating your Hostel Owner account.</p>'
            . '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:0 0 18px"><tr><td align="center" style="background:#E4F2EF;border:1px solid #BFE3DC;border-radius:14px;padding:18px 14px">'
            . '<div style="font-size:11.5px;color:#2C7D74;font-weight:600;margin-bottom:6px">Your verification code (valid for ' . $expiresMinutes . ' minutes)</div>'
            . '<div class="hh-code" style="font-size:30px;font-weight:800;letter-spacing:8px;color:#101C2C;font-family:monospace">' . $safeCode . '</div>'
            . '</td></tr></table>'
            . '<p style="margin:0;font-size:12.5px;color:#6E767F;line-height:1.55">If you did not request this code, you can safely ignore this email.</p>'
            . '</td></tr>'
            . '<tr><td style="background:#F6F7F8;padding:14px 24px;border-top:1px solid #E8EAEC;text-align:center;font-size:11.5px;color:#6E767F">'
            . '&copy; ' . date('Y') . ' Hostel Finder &middot; Verified Hostels &amp; Living Areas in Pakistan'
            . '</td></tr>'
            . '</table>'
            . '</td></tr></table></body></html>';

        return self::send($to, $subject, $text, $html);
    }

    public static function sendPasswordResetCode(string $to, string $name, string $code, string $scopeLabel = 'Hostel Finder'): array
    {
        $baseUrl = rtrim((string)Config::get('app_url', 'https://hostelfinder.makdeveloperspk.com'), '/');
        return self::sendPasswordResetLink($to, $name, $baseUrl . '/', $code, $scopeLabel);
    }

    private static function sendSmtp(
        string $host,
        int $port,
        string $enc,
        string $user,
        string $pass,
        string $fromEmail,
        string $fromHeader,
        string $to,
        string $encodedSubject,
        array $mimeHeaders,
        string $mimeBody
    ): array {
        $remote = ($enc === 'ssl' ? 'ssl://' : 'tcp://') . $host . ':' . $port;
        $ctx = stream_context_create([
            'ssl' => [
                'verify_peer'       => true,
                'verify_peer_name'  => true,
                'allow_self_signed' => false,
            ],
        ]);
        $fp = @stream_socket_client($remote, $errno, $errstr, 12, STREAM_CLIENT_CONNECT, $ctx);
        if (!$fp) {
            return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP connection failed: {$errstr} ({$errno})"];
        }
        stream_set_timeout($fp, 12);

        $read = static function () use ($fp): string {
            $out = '';
            while (($line = fgets($fp, 1024)) !== false) {
                $out .= $line;
                if (strlen($line) < 4 || $line[3] === ' ') {
                    break;
                }
            }
            return $out;
        };
        $cmd = static function (string $command, array $expectedCodes) use ($fp, $read): array {
            fwrite($fp, $command . "\r\n");
            $resp = $read();
            $code = (int)substr($resp, 0, 3);
            if (!in_array($code, $expectedCodes, true)) {
                return [false, trim($resp)];
            }
            return [true, trim($resp)];
        };

        try {
            $greeting = $read();
            if ((int)substr($greeting, 0, 3) !== 220) {
                return ['ok' => false, 'transport' => 'smtp', 'error' => 'SMTP greeting error: ' . trim($greeting)];
            }

            $ehloHost = parse_url((string)Config::get('app_url', 'https://hostelfinder.makdeveloperspk.com'), PHP_URL_HOST) ?: 'hostelfinder.makdeveloperspk.com';
            [$ok, $resp] = $cmd("EHLO {$ehloHost}", [250]);
            if (!$ok) {
                return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP EHLO failed: {$resp}"];
            }

            if ($enc === 'tls') {
                [$ok, $resp] = $cmd('STARTTLS', [220]);
                if (!$ok) {
                    return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP STARTTLS failed: {$resp}"];
                }
                if (!@stream_socket_enable_crypto($fp, true, STREAM_CRYPTO_METHOD_TLS_CLIENT)) {
                    return ['ok' => false, 'transport' => 'smtp', 'error' => 'SMTP TLS negotiation failed.'];
                }
                [$ok, $resp] = $cmd("EHLO {$ehloHost}", [250]);
                if (!$ok) {
                    return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP post-TLS EHLO failed: {$resp}"];
                }
            }

            [$ok, $resp] = $cmd('AUTH LOGIN', [334]);
            if (!$ok) {
                return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP AUTH failed: {$resp}"];
            }
            [$ok, $resp] = $cmd(base64_encode($user), [334]);
            if (!$ok) {
                return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP username rejected: {$resp}"];
            }
            [$ok, $resp] = $cmd(base64_encode($pass), [235]);
            if (!$ok) {
                return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP password rejected: {$resp}"];
            }

            [$ok, $resp] = $cmd("MAIL FROM:<{$fromEmail}>", [250]);
            if (!$ok) {
                return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP MAIL FROM failed: {$resp}"];
            }
            [$ok, $resp] = $cmd("RCPT TO:<{$to}>", [250, 251]);
            if (!$ok) {
                return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP RCPT TO failed: {$resp}"];
            }
            [$ok, $resp] = $cmd('DATA', [354]);
            if (!$ok) {
                return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP DATA failed: {$resp}"];
            }

            $allHeaders = array_merge([
                'Date: ' . date('r'),
                'From: ' . $fromHeader,
                'To: <' . $to . '>',
                'Reply-To: ' . $fromEmail,
                'Subject: ' . $encodedSubject,
                'Message-ID: <' . bin2hex(random_bytes(10)) . '@' . $ehloHost . '>',
            ], $mimeHeaders);

            // Dot-stuff lines beginning with '.' per RFC 5321
            $safeBody = preg_replace('/^\./m', '..', str_replace("\r\n", "\n", $mimeBody));
            $payload = implode("\r\n", $allHeaders) . "\r\n\r\n" . str_replace("\n", "\r\n", (string)$safeBody) . "\r\n.";

            [$ok, $resp] = $cmd($payload, [250]);
            if (!$ok) {
                return ['ok' => false, 'transport' => 'smtp', 'error' => "SMTP send failed: {$resp}"];
            }

            $cmd('QUIT', [221, 250]);
            return ['ok' => true, 'transport' => 'smtp', 'error' => null];
        } finally {
            fclose($fp);
        }
    }
}
