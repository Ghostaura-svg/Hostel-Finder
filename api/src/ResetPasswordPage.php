<?php
declare(strict_types=1);

/**
 * Branded Web Password Reset Page (/reset-password?token=...)
 * Works for ALL accounts: Admin, Seeker, and Hostel Owner.
 * Styled in DocuSafe UI/UX Design Language with synchronized 5-palette pre-paint theme support
 * and animated SVG success checkmark trace.
 * Strictly noindex, single-use SHA-256 hashed tokens, revokes all old sessions on reset.
 */
final class ResetPasswordPage
{
    public static function handle(PDO $pdo): never
    {
        header('Content-Type: text/html; charset=utf-8');
        header('X-Robots-Tag: noindex, nofollow, noarchive, nosnippet');
        header('Cache-Control: no-store, no-cache, must-revalidate');

        $method = Request::method();
        $rawToken = $method === 'POST'
            ? trim((string)($_POST['token'] ?? ''))
            : trim((string)($_GET['token'] ?? ''));

        $error = null;
        $successRole = null;
        $resetRow = self::lookupToken($pdo, $rawToken);

        if ($method === 'POST') {
            if (!$resetRow) {
                $error = 'This password reset link is invalid, already used, or has expired. Please request a new reset link.';
            } else {
                $newPass = (string)($_POST['password'] ?? '');
                $confirmPass = (string)($_POST['confirm_password'] ?? '');

                if (mb_strlen($newPass) < 6) {
                    $error = 'Password must be at least 6 characters long.';
                } elseif ($newPass !== $confirmPass) {
                    $error = 'New password and confirm password do not match.';
                } else {
                    $uid = (int)$resetRow['user_id'];
                    $pdo->prepare('UPDATE users SET password_hash = ? WHERE id = ?')
                        ->execute([password_hash($newPass, PASSWORD_BCRYPT), $uid]);
                    $pdo->prepare('UPDATE password_resets SET used_at = NOW() WHERE user_id = ? AND used_at IS NULL')
                        ->execute([$uid]);
                    Auth::revokeAllForUser($pdo, $uid);

                    if ($resetRow['role'] === 'admin') {
                        Helpers::audit($pdo, $uid, 'lock', 'admin_password_reset', 'user', $uid, $resetRow['name'] . ' reset the admin password via email link');
                    }

                    $successRole = (string)$resetRow['role'];
                    $resetRow = null;
                }
            }
        }

        self::renderHtml($rawToken, $resetRow, $error, $successRole);
    }

    private static function lookupToken(PDO $pdo, string $rawToken): ?array
    {
        if (!preg_match('/^[a-f0-9]{64}$/i', $rawToken)) {
            return null;
        }
        Helpers::ensurePasswordResetTokenColumn($pdo);
        $stmt = $pdo->prepare(
            'SELECT pr.id, pr.user_id, u.name, u.email, u.role
             FROM password_resets pr
             INNER JOIN users u ON u.id = pr.user_id
             WHERE pr.token_hash = ? AND pr.used_at IS NULL AND pr.expires_at > NOW() AND u.deleted_at IS NULL
             ORDER BY pr.id DESC LIMIT 1'
        );
        $stmt->execute([hash('sha256', strtolower($rawToken))]);
        $row = $stmt->fetch();
        return $row ?: null;
    }

    private static function renderHtml(string $rawToken, ?array $resetRow, ?string $error, ?string $successRole): never
    {
        $e = static fn(string $s): string => htmlspecialchars($s, ENT_QUOTES, 'UTF-8');
        $maskedEmail = ($resetRow && !empty($resetRow['email'])) ? Mailer::maskEmail((string)$resetRow['email']) : '';
        $roleLabel = match ($resetRow['role'] ?? '') {
            'admin' => 'Admin account',
            'owner' => 'Hostel owner account',
            default => 'Hostel seeker account',
        };

        echo '<!doctype html><html lang="en"><head>';
        echo '<meta charset="utf-8">';
        echo '<meta name="viewport" content="width=device-width, initial-scale=1">';
        echo '<script>(function(){try{var t=localStorage.getItem("hh_theme");if(t&&t!=="default"&&["forest","ocean","mint","amber"].indexOf(t)!==-1){document.documentElement.setAttribute("data-theme",t);}}catch(e){}})();</script>';
        echo '<meta name="robots" content="noindex, nofollow, noarchive, nosnippet">';
        echo '<link rel="icon" href="/favicon.ico?v=20261223c" sizes="any">';
        echo '<link rel="icon" type="image/svg+xml" href="/assets/favicon.svg?v=20261223c">';
        echo '<link rel="icon" type="image/png" sizes="48x48" href="/assets/favicon-48x48.png?v=20261223c">';
        echo '<link rel="icon" type="image/png" sizes="96x96" href="/assets/favicon-96x96.png?v=20261223c">';
        echo '<link rel="icon" type="image/png" sizes="192x192" href="/assets/favicon-192x192.png?v=20261223c">';
        echo '<link rel="apple-touch-icon" sizes="180x180" href="/assets/apple-touch-icon.png?v=20261223c">';
        echo '<title>Reset Password — Hostel Finder</title>';
        echo '<link rel="preconnect" href="https://fonts.googleapis.com">';
        echo '<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>';
        echo '<link href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700;800&family=Space+Grotesk:wght@600;700&display=swap" rel="stylesheet">';
        echo '<style>
:root{--ink:#07090D;--hl:#205DE2;--page:#FFFFFF;--subtle:#F4F6FA;--muted:#525B6B;--line:#E2E7F0;--btn-grad:linear-gradient(115deg,#0D1B3E 0%,#205DE2 100%);--btn-ink:#FFFFFF;--hero-a:#07090D;--hero-b:#0E1B3A;--ok:#15803D;--red-bg:#FEF2F2;--red-bd:#FECACA;--red-tx:#B91C1C}
html[data-theme="forest"]{--ink:#0B1F17;--hl:#16A34A;--page:#F1FAF6;--btn-grad:linear-gradient(115deg,#0B1F17 0%,#15803D 100%);--hero-a:#07140F;--hero-b:#0F2E22}
html[data-theme="ocean"]{--ink:#0A1F3D;--hl:#2563EB;--page:#F5F8FF;--btn-grad:linear-gradient(115deg,#0A1F3D 0%,#2563EB 100%);--hero-a:#061326;--hero-b:#0E2A54}
html[data-theme="mint"]{--ink:#07332E;--hl:#0D9488;--page:#EFFCF8;--btn-grad:linear-gradient(115deg,#07332E 0%,#0D9488 100%);--hero-a:#05221E;--hero-b:#0B3F39}
html[data-theme="amber"]{--ink:#0F172A;--hl:#F59E0B;--page:#FFF9E6;--btn-grad:linear-gradient(115deg,#FFCA55 0%,#F59E0B 100%);--btn-ink:#0F172A;--hero-a:#2B1706;--hero-b:#5C2F08}
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:"Manrope",system-ui,sans-serif;min-height:100vh;background:radial-gradient(760px 460px at 85% 0%,color-mix(in srgb,var(--hl) 32%,transparent),transparent 62%),linear-gradient(155deg,var(--hero-a),var(--hero-b));display:flex;align-items:center;justify-content:center;padding:24px;color:var(--ink);-webkit-font-smoothing:antialiased}
.card{width:100%;max-width:440px;background:#fff;border-radius:20px;padding:30px 28px;box-shadow:0 24px 60px rgba(0,0,0,.32)}
.brand{display:flex;align-items:center;gap:12px;margin-bottom:22px}
.brand img{width:42px;height:42px;border-radius:12px}
.brand b{font-family:"Space Grotesk","Manrope",sans-serif;font-size:17px;font-weight:700;display:block;letter-spacing:-.02em;color:var(--ink)}
.brand span{font-size:12px;color:var(--muted);font-weight:600}
h1{font-family:"Space Grotesk","Manrope",sans-serif;font-size:24px;font-weight:700;letter-spacing:-.025em;margin-bottom:6px;color:var(--ink)}
.sub{font-size:14px;color:var(--muted);line-height:1.58;margin-bottom:20px}
.alert{padding:12px 14px;border-radius:12px;font-size:13.5px;font-weight:600;line-height:1.5;margin-bottom:16px}
.alert.err{background:var(--red-bg);border:1px solid var(--red-bd);color:var(--red-tx)}
.field{margin-bottom:16px}
.field label{display:block;font-size:13px;font-weight:700;margin-bottom:6px;color:var(--ink)}
.pw-wrap{position:relative}
.field input{width:100%;height:46px;border:1.5px solid var(--line);border-radius:12px;padding:0 66px 0 14px;font-size:15px;font-family:inherit;background:var(--subtle);color:var(--ink);outline:0;transition:border-color 150ms ease,background 150ms ease}
.field input:focus{border-color:var(--hl);background:#fff}
.pw-toggle{position:absolute;right:8px;top:50%;transform:translateY(-50%);border:0;background:transparent;color:var(--hl);font-weight:700;font-size:12.5px;padding:6px 10px;min-height:36px;cursor:pointer}
html[data-theme="amber"] .pw-toggle{color:#874305}
.btn{width:100%;min-height:48px;border:0;border-radius:999px;background:var(--btn-grad);color:var(--btn-ink);font-family:inherit;font-size:15px;font-weight:700;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;text-decoration:none;box-shadow:0 2px 6px rgba(7,9,13,.14),0 10px 22px color-mix(in srgb,var(--hl) 26%,transparent);transition:transform 150ms cubic-bezier(.2,.75,.25,1)}
.btn:hover{transform:translateY(-1.5px)}
.btn:active{transform:scale(.98)}
.btn.dark{background:var(--ink);color:#fff;box-shadow:none}
.hint{font-size:12.5px;color:var(--muted);margin-top:6px;min-height:18px}
.ok-svg{width:64px;height:64px;display:block;margin:0 auto 14px}
.ok-svg circle{stroke:var(--ok);stroke-width:2.6;fill:none;stroke-dasharray:166;stroke-dashoffset:166;animation:traceCircle 420ms cubic-bezier(.2,.75,.25,1) forwards}
.ok-svg path{stroke:var(--ok);stroke-width:3;fill:none;stroke-linecap:round;stroke-linejoin:round;stroke-dasharray:48;stroke-dashoffset:48;animation:traceTick 260ms 320ms cubic-bezier(.2,.75,.25,1) forwards}
@keyframes traceCircle{to{stroke-dashoffset:0}}
@keyframes traceTick{to{stroke-dashoffset:0}}
@media(max-width:480px){body{padding:14px}.card{padding:22px 18px;border-radius:16px}h1{font-size:21px}}
@media(prefers-reduced-motion:reduce){.ok-svg circle,.ok-svg path{animation:none;stroke-dashoffset:0}}
</style></head><body>';

        echo '<div class="card">';
        echo '<div class="brand"><img src="/assets/app-icon.png" alt="Hostel Finder"><div><b>Hostel Finder</b><span>Secure Password Reset</span></div></div>';

        if ($successRole !== null) {
            echo '<svg class="ok-svg" viewBox="0 0 56 56" aria-hidden="true"><circle cx="28" cy="28" r="24"/><path d="M17 29l7.5 7.5L39 21"/></svg>';
            echo '<h1 style="text-align:center">Password updated</h1>';
            echo '<p class="sub" style="text-align:center">';
            if ($successRole === 'admin') {
                echo 'Your admin password has been changed and previous sessions were signed out. You can now sign in with your new password.';
            } else {
                echo 'Your Hostel Finder password has been changed. Open the Hostel Finder mobile app and sign in with your new password.';
            }
            echo '</p>';
            if ($successRole === 'admin') {
                $adminOrigin = rtrim((string)Config::get('admin_origin', 'https://hfadmin.makdeveloperspk.com'), '/');
                echo '<a class="btn" href="' . $e($adminOrigin) . '/">Go to Admin Sign-in</a>';
            } else {
                echo '<a class="btn dark" href="/">Back to Hostel Finder</a>';
            }
        } elseif ($resetRow !== null) {
            echo '<h1>Set a new password</h1>';
            echo '<p class="sub">' . $e($roleLabel) . ' &middot; <strong>' . $e($maskedEmail) . '</strong></p>';
            if ($error !== null) {
                echo '<div class="alert err" role="alert">' . $e($error) . '</div>';
            }
            echo '<form method="post" action="/reset-password" id="resetForm" novalidate>';
            echo '<input type="hidden" name="token" value="' . $e($rawToken) . '">';
            echo '<div class="field"><label for="pw1">New password</label><div class="pw-wrap"><input id="pw1" name="password" type="password" autocomplete="new-password" minlength="6" required placeholder="At least 6 characters"><button type="button" class="pw-toggle" data-toggle="pw1">Show</button></div></div>';
            echo '<div class="field"><label for="pw2">Confirm new password</label><div class="pw-wrap"><input id="pw2" name="confirm_password" type="password" autocomplete="new-password" minlength="6" required placeholder="Re-enter your new password"><button type="button" class="pw-toggle" data-toggle="pw2">Show</button></div><p class="hint" id="matchHint" aria-live="polite"></p></div>';
            echo '<button type="submit" class="btn" id="submitBtn">Save new password</button>';
            echo '</form>';
        } else {
            echo '<h1>Reset link expired</h1>';
            echo '<div class="alert err" role="alert">' . $e($error ?: 'This password reset link is invalid, already used, or has expired.') . '</div>';
            echo '<p class="sub">Go back to the Hostel Finder login screen and select <strong>Forgot password?</strong> to receive a fresh reset link.</p>';
            echo '<a class="btn dark" href="/">Back to Hostel Finder</a>';
        }

        echo '</div>';
        echo '<script>
document.querySelectorAll("[data-toggle]").forEach(function(btn){
  btn.addEventListener("click",function(){
    var inp=document.getElementById(btn.getAttribute("data-toggle"));
    if(!inp)return;
    var show=inp.type==="password";
    inp.type=show?"text":"password";
    btn.textContent=show?"Hide":"Show";
  });
});
var f=document.getElementById("resetForm");
if(f){
  var p1=document.getElementById("pw1"),p2=document.getElementById("pw2"),h=document.getElementById("matchHint"),sub=document.getElementById("submitBtn");
  function chk(){
    if(!p2.value){h.textContent="";return;}
    if(p1.value!==p2.value){h.style.color="#B91C1C";h.textContent="Passwords do not match.";}
    else if(p1.value.length<6){h.style.color="#B91C1C";h.textContent="Password must be at least 6 characters.";}
    else{h.style.color="#15803D";h.textContent="Passwords match.";}
  }
  p1.addEventListener("input",chk);p2.addEventListener("input",chk);
  f.addEventListener("submit",function(e){
    if(p1.value.length<6||p1.value!==p2.value){e.preventDefault();chk();return;}
    if(sub){sub.disabled=true;sub.textContent="Saving…";}
  });
}
</script>';
        echo '</body></html>';
        exit;
    }
}
