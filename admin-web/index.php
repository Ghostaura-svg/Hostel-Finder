<?php
declare(strict_types=1);

$cfg = [
    'api_base_url' => getenv('HH_API_BASE_URL') ?: 'https://hostelfinder.makdeveloperspk.com/v1',
    'domain_label' => getenv('HH_ADMIN_DOMAIN') ?: 'hfadmin.makdeveloperspk.com',
];
if (is_file(__DIR__ . '/config.php')) {
    $loaded = require __DIR__ . '/config.php';
    if (is_array($loaded)) {
        $cfg = array_merge($cfg, $loaded);
    }
}
$domainLabel = htmlspecialchars((string)$cfg['domain_label'], ENT_QUOTES, 'UTF-8');
$apiBaseJson = json_encode(rtrim((string)$cfg['api_base_url'], '/'), JSON_UNESCAPED_SLASHES);
$assetVer = '20261223o';

$brandLogoSvg = '<svg class="hf-brand-svg" viewBox="0 0 88 86" fill="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">'
    . '<path d="M44 4C22.46 4 5 21.46 5 43c0 10.6 4.23 20.22 11.1 27.26C21.2 66.2 29.5 64 38 64c4.5 0 9 .6 13.4 1.8V42.5L44 35.8l-7.4 6.7V60h-7.8V39.2L44 25.4l15.2 13.8V68c4.2 1.4 8.3 2.3 12.1 2.7C78.4 63.7 83 53.9 83 43 83 21.46 65.54 4 44 4Z" fill="var(--logo-primary)"/>'
    . '<path d="M39.5 46.8c0-2.1 1.7-3.8 3.8-3.8h1.4c2.1 0 3.8 1.7 3.8 3.8V62c-3-.3-6-.4-9-.3V46.8Z" fill="var(--logo-secondary)"/>'
    . '<path d="M10 75.5c13-8.5 27.2-8.2 40.5-1.2 11.8 6.2 21.6 5.2 28.5-1.2-9 9.6-21.3 12.3-35 5.4-12.5-6.3-23.2-6.7-34-3Z" fill="var(--logo-primary)"/>'
    . '</svg>';

$palettes = [
    ['auto',    'Auto Time', '#003B29', '#FF7900', '#FFFAF4'],
    ['day',     'Daytime',   '#003B29', '#FF7900', '#FFFAF4'],
    ['morning', 'Morning',   '#123D35', '#087F67', '#F6FCFA'],
    ['sunset',  'Sunset',    '#24172E', '#B83E10', '#FFECD9'],
    ['night',   'Night',     '#091426', '#FFB454', '#162A4B'],
];
$checkSvg = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="20 6 9 17 4 12"/></svg>';

$renderThemePicker = static function (string $idSuffix, string $triggerClass = '') use ($palettes, $checkSvg): string {
    $out = '<div class="theme-wrap" data-theme-wrap>';
    $out .= '<button type="button" class="theme-trigger ' . $triggerClass . '" id="themeTrigger' . $idSuffix . '" data-theme-trigger aria-haspopup="true" aria-expanded="false" aria-label="Change colour theme">';
    $out .= '<span class="theme-dot" aria-hidden="true"></span>';
    $out .= '<span class="theme-label" data-theme-label>Auto Time</span>';
    $out .= '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="6 9 12 15 18 9"/></svg>';
    $out .= '</button>';
    $out .= '<div class="theme-popover" id="themePopover' . $idSuffix . '" data-theme-popover role="radiogroup" aria-label="Choose colour theme" hidden>';
    $out .= '<div class="theme-popover-title">Appearance</div>';
    foreach ($palettes as [$key, $name, $sw1, $sw2, $sw3]) {
        $checked = $key === 'auto' ? 'true' : 'false';
        $out .= '<button type="button" class="theme-opt" role="radio" aria-checked="' . $checked . '" data-theme-opt="' . $key . '">';
        $out .= '<span class="swatches" aria-hidden="true"><i style="background:' . $sw1 . '"></i><i style="background:' . $sw2 . '"></i><i style="background:' . $sw3 . '"></i></span>';
        $out .= '<span>' . $name . '</span>';
        $out .= '<span class="theme-check">' . $checkSvg . '</span>';
        $out .= '</button>';
    }
    $out .= '</div></div>';
    return $out;
};
?>
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<script>(function(){var h=new Date().getHours()+new Date().getMinutes()/60;var r=document.documentElement;var p="day";if(h>=5&&h<8){p="morning";r.style.setProperty("--background-primary","#F6FCFA");r.style.setProperty("--text-primary","#123D35");r.style.setProperty("--text-accent","#F09A19");}else if(h>=16.5&&h<19){p="evening";r.style.setProperty("--background-primary",h>=18.65?"#221E3A":"#FFECD9");r.style.setProperty("--text-primary",h>=18.65?"#F7F3FF":"#24172E");r.style.setProperty("--text-accent",h>=18.65?"#FFB05A":"#B83E10");if(h>=18.65)r.setAttribute("data-env-tone","dark");}else if(h>=19||h<5){p="night";r.style.setProperty("--background-primary","#091426");r.style.setProperty("--surface-color","#10203B");r.style.setProperty("--text-primary","#F3F6FF");r.style.setProperty("--text-secondary","#B7C5DC");r.style.setProperty("--text-accent","#FFB454");r.setAttribute("data-env-tone","dark");}r.setAttribute("data-env-phase",p);})();</script>
<meta name="robots" content="noindex, nofollow, noarchive, nosnippet">
<meta name="googlebot" content="noindex, nofollow, noarchive, nosnippet">
<link rel="icon" href="favicon.ico?v=<?= $assetVer ?>" sizes="any">
<link rel="icon" type="image/svg+xml" href="assets/images/favicon.svg?v=<?= $assetVer ?>">
<link rel="icon" type="image/png" sizes="192x192" href="assets/images/favicon-192x192.png?v=<?= $assetVer ?>">
<meta name="theme-color" content="#FFFAF4">
<title>Hostel Finder — Admin Dashboard</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Outfit:wght@500;600;700;800&family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
<link rel="stylesheet" href="assets/css/admin.css?v=<?= $assetVer ?>">
</head>
<body>

<section id="adminLogin" class="auth-shell">
  <div class="hf-sky-arc" aria-hidden="true"></div>
  <div class="auth-topbar">
    <p class="domain"><i></i><?= $domainLabel ?></p>
    <div class="auth-topbar-right">
      <span class="live-time-pill" data-live-time>--:--</span>
      <?= $renderThemePicker('Login', 'theme-trigger-light') ?>
    </div>
  </div>

  <div class="auth-stage" id="authStage" data-mode="login">
    <!-- Pane 1: Admin Sign-in (Left) -->
    <div class="auth-pane auth-pane-login" id="loginPane">
      <div class="login-logo">
        <?= $brandLogoSvg ?>
        <span class="brand-stack"><span class="l1">Hostel</span><span class="l2">Finder</span></span>
        <small class="role-tag">Admin</small>
      </div>
      <h1>Admin sign-in</h1>
      <p class="sub">Sign in to manage listings, owner verification, payments, and reports.</p>
      <div class="login-error" id="loginError" role="alert" hidden></div>
      <div class="login-info" id="loginInfo" role="status" hidden></div>
      <form class="login-form" id="loginForm" novalidate>
        <div class="field">
          <label for="loginEmail">Email address</label>
          <input id="loginEmail" type="email" autocomplete="username" placeholder="Enter your admin email address">
          <p class="field-err" id="emailErr" hidden></p>
        </div>
        <div class="field">
          <label for="loginPassword">Password</label>
          <div class="pw-wrap">
            <input id="loginPassword" type="password" autocomplete="current-password" placeholder="Enter your password">
            <button type="button" class="pw-toggle" id="pwToggle" aria-label="Show password" aria-pressed="false">Show</button>
          </div>
          <p class="field-err" id="passwordErr" hidden></p>
        </div>
        <div class="login-row">
          <label class="remember"><input type="checkbox" id="rememberMe" checked> Remember me</label>
          <button type="button" class="forgot" id="forgotBtn">Forgot password?</button>
        </div>
        <button type="submit" class="btn btn-primary login-submit" id="loginSubmit">Sign in</button>
      </form>
    </div>

    <!-- Pane 2: Reset Admin Password (Right) -->
    <div class="auth-pane auth-pane-reset" id="resetPane" inert>
      <div class="login-logo">
        <?= $brandLogoSvg ?>
        <span class="brand-stack"><span class="l1">Hostel</span><span class="l2">Finder</span></span>
        <small class="role-tag">Recovery</small>
      </div>
      <h1>Reset admin password</h1>
      <p class="sub">Enter your admin email to receive a reset link and 6-digit verification code.</p>
      <div class="login-error" id="resetError" role="alert" hidden></div>
      <div class="login-info" id="resetInfo" role="status" hidden></div>
      <form class="login-form" id="forgotForm" novalidate>
        <div class="field">
          <label for="forgotEmail">Admin email address</label>
          <input id="forgotEmail" type="email" autocomplete="email" placeholder="Enter your admin email address">
        </div>
        <div id="resetCodeFields" hidden>
          <div class="field">
            <label for="resetCode">6-digit verification code</label>
            <input id="resetCode" type="text" inputmode="numeric" maxlength="6" placeholder="Enter 6-digit code from email">
          </div>
          <div class="field" style="margin-top:12px">
            <label for="resetNewPass">New password</label>
            <div class="pw-wrap">
              <input id="resetNewPass" type="password" autocomplete="new-password" placeholder="At least 6 characters">
              <button type="button" class="pw-toggle" id="resetPwToggle" aria-label="Show password" aria-pressed="false">Show</button>
            </div>
          </div>
        </div>
        <button type="submit" class="btn btn-primary login-submit" id="forgotSubmit">Send reset link</button>
        <div class="login-row">
          <button type="button" class="forgot" id="backToLoginBtn">&larr; Back to sign in</button>
          <button type="button" class="forgot" id="resendCodeBtn" hidden>Resend link</button>
        </div>
      </form>
    </div>

    <!-- Sliding Editorial Curtain Panel -->
    <div class="auth-curtain" id="authCurtain" aria-live="polite">
      <div class="curtain-band" aria-hidden="true"></div>
      <div class="curtain-inner" id="curtainInner">
        <span class="curtain-badge" id="curtainBadge">Hostel Finder Control</span>
        <h2 id="curtainTitle">Need to recover access?</h2>
        <p id="curtainCopy">Request a secure email reset link or 6-digit verification code to update your admin password without losing session history.</p>
        <button type="button" class="btn btn-ghost-curtain" id="curtainSwitchBtn">Reset password</button>
      </div>
    </div>
  </div>
</section>

<section id="adminView" hidden>
  <!-- Blended Editorial Header matching Hostel Finder web -->
  <header class="app-header">
    <div class="hf-header-wash-clip" aria-hidden="true"><div class="hf-header-wash"></div></div>
    <div class="header-inner">
      <div class="hdr-brand">
        <?= $brandLogoSvg ?>
        <div class="brand-lockup">
          <span class="brand-stack"><span class="l1">Hostel</span><span class="l2">Finder</span></span>
          <small>Admin Workspace</small>
        </div>
      </div>

      <div class="hdr-actions">
        <span class="live-time-pill" data-live-time>--:--</span>
        <?= $renderThemePicker('App', 'theme-trigger-light') ?>
        <div class="notif-wrap">
          <button type="button" class="icon-btn" id="notifBtn" aria-label="Notifications"></button>
          <div class="notif-panel" id="notifPanel" hidden></div>
        </div>
        <button type="button" class="avatar-btn" id="topAdminAvatar" data-action="admin-page" data-page="settings" title="Admin account settings" aria-label="Admin account settings">
          <span class="avatar-circle" id="topAdminInitials">AD</span>
          <span class="avatar-name" id="topAdminName">Admin</span>
        </button>
        <button type="button" class="btn-signout" data-action="exit-admin">
          <span data-ic="logout"></span>
          <span>Log out</span>
        </button>
      </div>
    </div>
  </header>

  <!-- Frosted Glassy Pill Navigation matching Hostel Finder web -->
  <div class="pill-nav-shell">
    <nav class="pill-nav" id="adminPillNav" aria-label="Admin sections">
      <span class="pill-indicator" id="adminPillIndicator" aria-hidden="true"></span>
      <div class="pill-items" id="sbNav"></div>
    </nav>
  </div>

  <!-- Full-Width Left-Aligned Workspace -->
  <div class="workspace-wrap">
    <div class="workspace-head">
      <div class="top-title">
        <h1 id="pageTitle">Overview</h1>
        <div class="sub" id="pageSub"></div>
      </div>

      <!-- Elevated 3D Glassy Pill Search Capsule -->
      <div class="floating-search-bar" role="search">
        <span class="fs-icon" data-ic="search"></span>
        <label class="sr-only" for="globalSearch">Search hostels, seekers, owners, or payments</label>
        <input id="globalSearch" type="search" placeholder="Search hostels, seekers, owners, cities…">
        <button type="button" class="fs-clear" id="searchClearBtn" aria-label="Clear search" hidden>&times;</button>
        <span class="fs-sep" aria-hidden="true"></span>
        <select id="dateRange" aria-label="Date range">
          <option>This month</option>
          <option>Last 30 days</option>
          <option>Last 3 months</option>
          <option>This year</option>
          <option>All time</option>
        </select>
      </div>
    </div>

    <!-- Specific Confirmation Receipt Banner -->
    <div class="receipt-banner" id="receiptBanner" role="status" aria-live="polite" hidden></div>

    <main class="page" id="adminPage"></main>
  </div>
</section>

<div id="modalRoot"></div>
<div id="toast" role="status" aria-live="polite"></div>

<script>
window.HH_ADMIN_CONFIG = {
  apiBase: <?= $apiBaseJson ?>
};
</script>
<script src="assets/js/time-theme-config.js?v=<?= $assetVer ?>"></script>
<script src="assets/js/time-theme.js?v=<?= $assetVer ?>"></script>
<script src="assets/js/admin.js?v=<?= $assetVer ?>"></script>
</body>
</html>
