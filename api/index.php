<?php
declare(strict_types=1);

/**
 * Hostel Finder — Front Controller (Hostinger PHP 8+ & MySQL REST API)
 * Base URL: https://hostelfinder.makdeveloperspk.com/v1
 */

require_once __DIR__ . '/config/env.php';
require_once __DIR__ . '/config/database.php';
require_once __DIR__ . '/src/Response.php';
require_once __DIR__ . '/src/Request.php';
require_once __DIR__ . '/src/Helpers.php';
require_once __DIR__ . '/src/Auth.php';
require_once __DIR__ . '/src/Mailer.php';
require_once __DIR__ . '/src/ImageUpload.php';
require_once __DIR__ . '/src/LandingPage.php';
require_once __DIR__ . '/src/LegalPages.php';
require_once __DIR__ . '/src/ResetPasswordPage.php';
require_once __DIR__ . '/src/Controllers/AuthController.php';
require_once __DIR__ . '/src/Controllers/PublicHostelController.php';
require_once __DIR__ . '/src/Controllers/SeekerController.php';
require_once __DIR__ . '/src/Controllers/OwnerController.php';
require_once __DIR__ . '/src/Controllers/MessageController.php';
require_once __DIR__ . '/src/Controllers/AdminController.php';

// CORS Headers
$origin = $_SERVER['HTTP_ORIGIN'] ?? '*';
$allowed = Config::get('cors_origins', ['*']);
if (in_array('*', $allowed, true)) {
    header('Access-Control-Allow-Origin: ' . ($origin !== '' ? $origin : '*'));
} elseif (in_array($origin, $allowed, true)) {
    header('Access-Control-Allow-Origin: ' . $origin);
}
header('Access-Control-Allow-Credentials: true');
header('Access-Control-Allow-Headers: Authorization, Content-Type, Accept, X-Requested-With');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');

if (Request::method() === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// Start PHP session only for /v1/admin/* endpoints
$path = Request::path();
$method = Request::method();

if (str_starts_with($path, '/v1/admin')) {
    $isHttps = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off')
        || (($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https');
    session_name('HH_ADMIN_SESS');
    session_set_cookie_params([
        'lifetime' => 0,
        'path'     => '/',
        'secure'   => $isHttps,
        'httponly' => true,
        'samesite' => 'Lax',
    ]);
    session_start();
}

// Direct APK download (/downloads/Hostel-Finder.apk, /apk, /download)
// Stored outside public_html (../releases/Hostel-Finder.apk) so git clean / rsync --delete never wipes it.
if (($method === 'GET' || $method === 'HEAD') && ($path === '/downloads/Hostel-Finder.apk' || $path === '/apk' || $path === '/download')) {
    $apkFile = Helpers::apkFilePath();
    if ($apkFile !== null) {
        Helpers::streamApkDownload($apkFile);
    }
    header('Location: /#download-app', true, 302);
    exit;
}

try {
    $pdo = Database::pdo();

    // Public SEO landing page for browser visits to / and /hostels-in-{city}
    if ($method === 'GET' && $path === '/') {
        $accept = $_SERVER['HTTP_ACCEPT'] ?? '';
        if (str_contains($accept, 'text/html') || str_contains($accept, '*/*') || $accept === '') {
            LandingPage::render($pdo);
        }
        Response::json(['status' => 'ok', 'service' => 'Hostel Finder API']);
    }
    if ($method === 'GET' && preg_match('#^/hostels-in-([a-z0-9-]+)$#i', $path, $m)) {
        LandingPage::render($pdo, $m[1]);
    }
    if ($method === 'GET' && $path === '/sitemap.xml') {
        LandingPage::renderSitemap($pdo);
    }
    if ($method === 'GET' && LegalPages::supports($path)) {
        LegalPages::render($pdo, $path);
    }

    // Password reset web page via emailed link (works for Admin, Seeker, and Owner)
    if (($method === 'GET' || $method === 'POST') && $path === '/reset-password') {
        ResetPasswordPage::handle($pdo);
    }

    // Health check
    if ($method === 'GET' && $path === '/v1/health') {
        Response::json(['status' => 'ok', 'service' => 'Hostel Finder API']);
    }

    // =========================================================================
    // AUTH (public & mobile session)
    // =========================================================================
    if ($method === 'POST' && $path === '/v1/auth/register')             AuthController::register($pdo);
    if ($method === 'POST' && $path === '/v1/auth/owner/register-init')  AuthController::ownerRegisterInit($pdo);
    if ($method === 'POST' && $path === '/v1/auth/owner/register-verify')AuthController::ownerRegisterVerify($pdo);
    if ($method === 'POST' && $path === '/v1/auth/owner/register-resend')AuthController::ownerRegisterResend($pdo);
    if ($method === 'POST' && $path === '/v1/auth/login')                AuthController::login($pdo);
    if ($method === 'POST' && $path === '/v1/auth/logout')          AuthController::logout($pdo);
    if ($method === 'POST' && $path === '/v1/auth/forgot-password') AuthController::forgotPassword($pdo);
    if ($method === 'POST' && $path === '/v1/auth/reset-password')  AuthController::resetPassword($pdo);
    if ($method === 'GET'  && $path === '/v1/auth/me')              AuthController::me($pdo);
    if ($method === 'PUT'  && $path === '/v1/auth/preferences')     AuthController::updatePreferences($pdo);
    if ($method === 'PUT'  && $path === '/v1/auth/profile')         AuthController::updateProfile($pdo);
    if ($method === 'POST' && $path === '/v1/auth/change-password') AuthController::changePassword($pdo);

    // =========================================================================
    // PUBLIC / GUEST (List only — no hostel detail, no owner contact)
    // =========================================================================
    if ($method === 'GET' && $path === '/v1/cities')          PublicHostelController::cities($pdo);
    if ($method === 'GET' && $path === '/v1/settings/public') PublicHostelController::publicSettings($pdo);
    if ($method === 'GET' && $path === '/v1/hostels')         PublicHostelController::index($pdo);

    // =========================================================================
    // SEEKER (Strictly gated — guests receive 401)
    // =========================================================================
    if ($method === 'GET' && preg_match('#^/v1/hostels/(\d+)$#', $path, $m)) {
        SeekerController::hostelDetail($pdo, (int)$m[1]);
    }
    if ($method === 'POST' && preg_match('#^/v1/hostels/(\d+)/save$#', $path, $m)) {
        SeekerController::saveHostel($pdo, (int)$m[1]);
    }
    if ($method === 'DELETE' && preg_match('#^/v1/hostels/(\d+)/save$#', $path, $m)) {
        SeekerController::unsaveHostel($pdo, (int)$m[1]);
    }
    if ($method === 'GET' && $path === '/v1/me/saved') {
        SeekerController::mySaved($pdo);
    }
    if ($method === 'POST' && preg_match('#^/v1/hostels/(\d+)/applications$#', $path, $m)) {
        SeekerController::apply($pdo, (int)$m[1]);
    }
    if ($method === 'GET' && $path === '/v1/me/applications') {
        SeekerController::myApplications($pdo);
    }
    if ($method === 'POST' && preg_match('#^/v1/hostels/(\d+)/reviews$#', $path, $m)) {
        SeekerController::addReview($pdo, (int)$m[1]);
    }
    if ($method === 'POST' && preg_match('#^/v1/hostels/(\d+)/reports$#', $path, $m)) {
        SeekerController::reportHostel($pdo, (int)$m[1]);
    }
    if ($method === 'POST' && preg_match('#^/v1/hostels/(\d+)/contact$#', $path, $m)) {
        SeekerController::trackContact($pdo, (int)$m[1]);
    }
    if ($method === 'GET' && $path === '/v1/me/notifications') {
        SeekerController::myNotifications($pdo);
    }
    if ($method === 'POST' && $path === '/v1/me/notifications/read') {
        SeekerController::markNotificationsRead($pdo);
    }
    if ($method === 'POST' && $path === '/v1/me/support') {
        SeekerController::submitSupport($pdo);
    }

    // =========================================================================
    // IN-APP MESSAGING (Seeker <-> Owner synced in MySQL)
    // =========================================================================
    if ($method === 'GET'  && $path === '/v1/messages/threads') MessageController::threads($pdo);
    if ($method === 'GET'  && $path === '/v1/messages/thread')  MessageController::thread($pdo);
    if ($method === 'POST' && $path === '/v1/messages')         MessageController::send($pdo);

    // =========================================================================
    // OWNER
    // =========================================================================
    if ($method === 'GET'  && $path === '/v1/owner/dashboard')            OwnerController::dashboard($pdo);
    if ($method === 'POST' && $path === '/v1/owner/account-verification') OwnerController::requestAccountVerification($pdo);
    if ($method === 'GET'  && $path === '/v1/owner/hostels')              OwnerController::myHostels($pdo);
    if ($method === 'POST' && $path === '/v1/owner/hostels')      OwnerController::createHostel($pdo);
    if ($method === 'PUT'  && preg_match('#^/v1/owner/hostels/(\d+)$#', $path, $m)) {
        OwnerController::updateHostel($pdo, (int)$m[1]);
    }
    if ($method === 'DELETE' && preg_match('#^/v1/owner/hostels/(\d+)$#', $path, $m)) {
        OwnerController::deleteHostel($pdo, (int)$m[1]);
    }
    if ($method === 'POST' && preg_match('#^/v1/owner/hostels/(\d+)/pause$#', $path, $m)) {
        OwnerController::togglePause($pdo, (int)$m[1], true);
    }
    if ($method === 'POST' && preg_match('#^/v1/owner/hostels/(\d+)/resume$#', $path, $m)) {
        OwnerController::togglePause($pdo, (int)$m[1], false);
    }
    if ($method === 'POST' && preg_match('#^/v1/owner/hostels/(\d+)/images$#', $path, $m)) {
        OwnerController::uploadImage($pdo, (int)$m[1]);
    }
    if ($method === 'POST' && preg_match('#^/v1/owner/hostels/(\d+)/document$#', $path, $m)) {
        OwnerController::uploadHostelDocument($pdo, (int)$m[1]);
    }
    if ($method === 'GET' && preg_match('#^/v1/owner/documents/cnic/(front|back)$#', $path, $m)) {
        OwnerController::viewOwnCnicDocument($pdo, $m[1]);
    }
    if ($method === 'GET' && preg_match('#^/v1/owner/documents/hostel/(\d+)$#', $path, $m)) {
        OwnerController::viewOwnHostelDocument($pdo, (int)$m[1]);
    }
    if ($method === 'GET' && $path === '/v1/owner/applications') {
        OwnerController::applications($pdo);
    }
    if ($method === 'POST' && preg_match('#^/v1/owner/applications/(\d+)/accept$#', $path, $m)) {
        OwnerController::decideApplication($pdo, (int)$m[1], true);
    }
    if ($method === 'POST' && preg_match('#^/v1/owner/applications/(\d+)/reject$#', $path, $m)) {
        OwnerController::decideApplication($pdo, (int)$m[1], false);
    }
    if ($method === 'POST' && preg_match('#^/v1/owner/hostels/(\d+)/verification-request$#', $path, $m)) {
        OwnerController::requestVerification($pdo, (int)$m[1]);
    }
    if ($method === 'POST' && preg_match('#^/v1/owner/hostels/(\d+)/promote$#', $path, $m)) {
        OwnerController::promoteHostel($pdo, (int)$m[1]);
    }

    // =========================================================================
    // ADMIN (Standalone web dashboard on hfadmin.makdeveloperspk.com ONLY)
    // =========================================================================
    if ($method === 'POST' && $path === '/v1/admin/login')           AdminController::login($pdo);
    if ($method === 'POST' && $path === '/v1/admin/forgot-password') AdminController::forgotPassword($pdo);
    if ($method === 'POST' && $path === '/v1/admin/reset-password')  AdminController::resetPassword($pdo);
    if ($method === 'POST' && $path === '/v1/admin/logout')          AdminController::logout($pdo);
    if ($method === 'GET'  && $path === '/v1/admin/me')              AdminController::me($pdo);
    if ($method === 'PUT'  && $path === '/v1/admin/profile')         AdminController::updateProfile($pdo);
    if ($method === 'GET'  && $path === '/v1/admin/overview')        AdminController::overview($pdo);

    if ($method === 'POST' && preg_match('#^/v1/admin/hostels/(\d+)/(approve|reject|pause|activate|verify|remove)$#', $path, $m)) {
        AdminController::hostelAction($pdo, (int)$m[1], $m[2]);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/hostels/(\d+)/document/(approve|reject)$#', $path, $m)) {
        AdminController::hostelDocumentAction($pdo, (int)$m[1], $m[2]);
    }
    if ($method === 'GET' && preg_match('#^/v1/admin/documents/owner/(\d+)/(front|back)$#', $path, $m)) {
        AdminController::viewOwnerCnicDocument($pdo, (int)$m[1], $m[2]);
    }
    if ($method === 'GET' && preg_match('#^/v1/admin/documents/hostel/(\d+)$#', $path, $m)) {
        AdminController::viewHostelDocument($pdo, (int)$m[1]);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/users/(\d+)/(suspend|activate|verify-owner|reject-owner)$#', $path, $m)) {
        AdminController::userAction($pdo, (int)$m[1], $m[2]);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/applications/(\d+)/mark-commission-paid$#', $path, $m)) {
        AdminController::markCommissionPaid($pdo, (int)$m[1]);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/payments/([^/]+)/mark-paid$#', $path, $m)) {
        AdminController::markPaymentPaid($pdo, $m[1]);
    }
    if ($method === 'GET' && $path === '/v1/admin/payments/export.csv') {
        AdminController::exportPaymentsCsv($pdo);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/verification-requests/(\d+)/(approve|reject)$#', $path, $m)) {
        AdminController::verificationAction($pdo, (int)$m[1], $m[2]);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/promotions/(\d+)/(pause|resume)$#', $path, $m)) {
        AdminController::promotionAction($pdo, (int)$m[1], $m[2]);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/reports/(\d+)/(resolve|dismiss|remove-listing)$#', $path, $m)) {
        AdminController::reportAction($pdo, (int)$m[1], $m[2]);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/support/(\d+)/resolve$#', $path, $m)) {
        AdminController::resolveSupport($pdo, (int)$m[1]);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/reviews/(\d+)/(approve|hide)$#', $path, $m)) {
        AdminController::reviewAction($pdo, (int)$m[1], $m[2]);
    }
    if ($method === 'POST' && $path === '/v1/admin/cities') {
        AdminController::addCity($pdo);
    }
    if ($method === 'POST' && preg_match('#^/v1/admin/cities/(\d+)/toggle$#', $path, $m)) {
        AdminController::toggleCity($pdo, (int)$m[1]);
    }
    if (($method === 'PUT' || $method === 'POST') && $path === '/v1/admin/settings') {
        AdminController::updateSettings($pdo);
    }

    Response::error('Endpoint not found.', 404);
} catch (PDOException $e) {
    $debug = Config::get('app_env') !== 'production';
    Response::error($debug ? ('Database error: ' . $e->getMessage()) : 'A server error occurred. Please try again.', 500);
} catch (Throwable $e) {
    $debug = Config::get('app_env') !== 'production';
    Response::error($debug ? ('Server error: ' . $e->getMessage()) : 'A server error occurred. Please try again.', 500);
}
