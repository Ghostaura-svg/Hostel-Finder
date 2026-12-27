<?php
declare(strict_types=1);

/**
 * Branded, SEO-indexable, mobile-responsive Legal & Information pages for Hostel Finder:
 * /privacy-policy, /terms, /disclaimer, /refund-policy, /about, /contact
 * Automatically synchronized with the real-time local-time day–night theme system.
 * Zero admin links anywhere.
 */
final class LegalPages
{
    public const PATHS = [
        '/privacy-policy',
        '/terms',
        '/disclaimer',
        '/refund-policy',
        '/about',
        '/contact',
    ];

    public static function supports(string $path): bool
    {
        return in_array($path, self::PATHS, true);
    }

    public static function render(PDO $pdo, string $path): never
    {
        header('Content-Type: text/html; charset=utf-8');
        header('Cache-Control: public, max-age=3600');
        header('X-LiteSpeed-Cache-Control: no-cache');

        $cities = ['Islamabad', 'Lahore', 'Multan', 'Karachi', 'Faisalabad'];
        try {
            $fetched = $pdo->query('SELECT name FROM cities WHERE is_active = 1 ORDER BY sort_order ASC, name ASC')->fetchAll(PDO::FETCH_COLUMN);
            if (!empty($fetched)) $cities = $fetched;
        } catch (Throwable) {}
        $citiesStr = implode(', ', $cities);
        $updated = date('F j, Y');
        $year = date('Y');
        $baseOrigin = 'https://hostelfinder.makdeveloperspk.com';
        $canonical = $baseOrigin . $path;
        $contactEmail = 'contact@makdeveloperspk.com';
        $assetVer = '20261223h';

        $page = match ($path) {
            '/privacy-policy' => [
                'title' => 'Privacy Policy — Hostel Finder',
                'desc'  => 'How Hostel Finder collects, uses, and protects your personal information across our website and Android application.',
                'h1'    => 'Privacy Policy',
                'sub'   => 'Effective ' . $updated . ' · How we handle seeker and hostel owner data safely.',
                'body'  => <<<HTML
<h2>1. Information We Collect</h2>
<p>When you create a Hostel Seeker or Hostel Owner account on Hostel Finder, we collect only the details required to run the platform:</p>
<ul>
  <li><strong>Account information:</strong> Full name, email address, mobile number, city, CNIC (for hostel owner identity verification), and role (Seeker or Owner).</li>
  <li><strong>Seeker profile details:</strong> University/college, organization, or reason for stay when you apply for a room.</li>
  <li><strong>Hostel listings:</strong> Hostel name, city, area, monthly rent, single and shared room capacities, facilities, description, and uploaded photos.</li>
  <li><strong>Platform interactions:</strong> Shortlisted hostels, submitted applications, in-app messages, reviews, support requests, and anonymized contact-click counts (when a user taps Call, SMS, or Chat on a hostel listing).</li>
</ul>
<h2>2. How We Protect Your Privacy</h2>
<ul>
  <li><strong>Guest privacy gate:</strong> Public website visitors and guest app users cannot view owner phone numbers, CNIC numbers, or exact street addresses.</li>
  <li><strong>Password security:</strong> All passwords are stored using one-way <code>bcrypt</code> hashing. Password reset links and 6-digit verification codes are single-use, SHA-256 hashed, and expire after 30 minutes.</li>
  <li><strong>No third-party data selling:</strong> We never sell or rent your phone number, CNIC, email address, or personal details to third-party advertisers.</li>
</ul>
<h2>3. How We Use Contact &amp; Analytics Data</h2>
<p>When a seeker taps <strong>Call</strong>, <strong>SMS</strong>, or <strong>Chat</strong> on a hostel listing, we record an aggregated contact count on that listing so hostel owners and Hostel Finder can measure genuine platform inquiries. We also use your email address to send email OTP verification codes, security alerts, and password reset links.</p>
<h2>4. Cookies &amp; Local Storage</h2>
<p>Our public website uses minimal browser local storage solely to remember your shortlisted hostels while browsing. Our Android app stores your authentication session token and theme preference securely on your device until you log out.</p>
<h2>5. Your Rights &amp; Data Deletion</h2>
<p>You may update your name, email, mobile number, or password at any time inside the Hostel Finder app under <strong>Profile &rarr; Edit profile &amp; password</strong>. To request account or listing removal, email us at <a href="mailto:{$contactEmail}">{$contactEmail}</a>.</p>
HTML,
            ],
            '/terms' => [
                'title' => 'Terms & Conditions — Hostel Finder',
                'desc'  => 'Terms of use for hostel seekers and hostel owners using Hostel Finder in Pakistan.',
                'h1'    => 'Terms &amp; Conditions',
                'sub'   => 'Effective ' . $updated . ' · Clear, fair rules for seekers and hostel owners.',
                'body'  => <<<HTML
<h2>1. About the Platform</h2>
<p>Hostel Finder is an online hostel discovery and living-area directory connecting hostel seekers (students, working professionals, and travelers) with hostel owners across {$citiesStr} and other cities in Pakistan.</p>
<h2>2. Free Access &amp; Zero Placement Commission</h2>
<ul>
  <li><strong>For Hostel Seekers:</strong> Searching hostels, contacting hostel owners by call, SMS, or in-app chat, and submitting applications are <strong>100% free</strong>.</li>
  <li><strong>For Hostel Owners:</strong> Listing a hostel and receiving seeker applications or phone inquiries are <strong>free</strong>. Hostel Finder does <strong>not</strong> charge any per-placement commission or recruitment fee.</li>
  <li><strong>Optional Paid Upgrades:</strong> Hostel owners may optionally purchase a one-time <strong>Verified Badge</strong> review or a time-limited <strong>Featured Listing Promotion</strong> (7-day or 30-day top placement).</li>
</ul>
<h2>3. Accurate Listings &amp; Acceptable Conduct</h2>
<p>Hostel owners must complete account verification and publish genuine photos, truthful monthly rent, accurate single/shared room configurations, and current room/bed availability. Fake listings, misleading rent prices, duplicate spam listings, or abusive behavior will result in listing removal or account suspension.</p>
<h2>4. Direct Agreements Between Seekers and Owners</h2>
<p>All rental agreements, monthly rent payments, security deposits, and hostel rules are strictly between the seeker and the hostel owner. Hostel Finder is not a party to any rental contract and does not collect rent or deposits on behalf of owners.</p>
<h2>5. Changes to Terms</h2>
<p>We may update these terms as Hostel Finder expands. Continued use of the website or Android app indicates acceptance of the current terms. Questions may be directed to <a href="mailto:{$contactEmail}">{$contactEmail}</a>.</p>
HTML,
            ],
            '/disclaimer' => [
                'title' => 'Safety & Inspection Disclaimer — Hostel Finder',
                'desc'  => 'Important physical inspection and safety guidance for hostel seekers and owners on Hostel Finder.',
                'h1'    => 'Safety &amp; Inspection Disclaimer',
                'sub'   => 'Please read before paying rent or committing to a stay.',
                'body'  => <<<HTML
<h2>1. Always Inspect Physically Before Paying</h2>
<p>Hostel Finder strongly advises every seeker to <strong>physically visit and inspect</strong> any hostel, room, mess facility, and surrounding neighborhood before paying an advance, security deposit, or monthly rent.</p>
<h2>2. Scope of the Verified Badge</h2>
<p>A <strong>Verified</strong> badge indicates that the hostel owner submitted documentation and passed Hostel Finder's verification review at the time of approval. Because hostel conditions, management, and bed availability can change over time, seekers remain responsible for verifying current room conditions in person.</p>
<h2>3. No Financial Intermediation</h2>
<p>Hostel Finder does not collect monthly rent, advance deposits, or placement commissions from seekers. Never transfer rent to anyone claiming to collect rent on behalf of Hostel Finder.</p>
<h2>4. Reporting Suspicious Listings</h2>
<p>If you encounter incorrect rent, misleading photos, or suspicious behavior, use the <strong>Report this listing</strong> button inside the Hostel Finder app or email <a href="mailto:{$contactEmail}">{$contactEmail}</a> immediately.</p>
HTML,
            ],
            '/refund-policy' => [
                'title' => 'Verification & Promotion Payment Policy — Hostel Finder',
                'desc'  => 'Payment, verification badge, and featured listing promotion policy for Hostel Finder hostel owners.',
                'h1'    => 'Verification &amp; Promotion Policy',
                'sub'   => 'Transparent pricing for optional hostel owner upgrades — zero placement commission.',
                'body'  => <<<HTML
<h2>1. What Is Free vs. Paid</h2>
<ul>
  <li><strong>Free:</strong> Creating an account, listing hostels, receiving seeker applications, and receiving direct seeker calls or messages are free with <strong>no placement commission</strong>.</li>
  <li><strong>Optional Verification Badge:</strong> One-time verification review fee per hostel.</li>
  <li><strong>Optional Featured Promotion:</strong> One-time fee for 7-day or 30-day featured visibility at the top of city search results.</li>
</ul>
<h2>2. Refund Eligibility</h2>
<ul>
  <li>If a verification request is paid and later rejected before approval due to inability to complete a review, owners may request a review or refund within <strong>7 days</strong> by emailing <a href="mailto:{$contactEmail}">{$contactEmail}</a> with their payment reference.</li>
  <li>Once a Verified badge has been granted or a Featured promotion period has started running, the fee is non-refundable.</li>
  <li>Listings removed for violating our Terms are not eligible for refunds.</li>
</ul>
<h2>3. Billing Support</h2>
<p>For any verification or promotion billing inquiry, contact <a href="mailto:{$contactEmail}">{$contactEmail}</a> with your hostel name and payment reference number.</p>
HTML,
            ],
            '/about' => [
                'title' => 'About Hostel Finder — Student Stays Made Simple in Pakistan',
                'desc'  => 'Learn about Hostel Finder, Pakistan’s verified hostel finder and living-area directory for students, working professionals, and hostel owners.',
                'h1'    => 'About Hostel Finder',
                'sub'   => 'Making hostel hunting transparent, direct, and stress-free across Pakistan.',
                'body'  => <<<HTML
<h2>Our Mission</h2>
<p>Finding a safe, clean, and affordable hostel or living area near a university or workplace in Pakistan should not require days of walking street-to-street or relying on outdated classifieds. <strong>Hostel Finder</strong> brings verified boys and girls hostels, single rooms, shared rooms, and hostel owners together on one clear, direct platform.</p>
<h2>Built for Both Seekers and Hostel Owners</h2>
<ul>
  <li><strong>For Seekers:</strong> Filter by city, living area, gender category, room type, and monthly rent. Inspect real photos and facilities, apply in one tap, chat in-app, or call the hostel owner directly.</li>
  <li><strong>For Hostel Owners:</strong> List your hostel free with zero placement commissions. Manage single rooms (by room count) and shared rooms (by bed count) independently, track live views and seeker contact clicks, and optionally upgrade with a Verified badge or Featured placement.</li>
</ul>
<h2>Cities We Cover</h2>
<p>Hostel Finder is active across <strong>{$citiesStr}</strong> and continues expanding to new student and commercial hubs across Pakistan.</p>
HTML,
            ],
            default => [
                'title' => 'Contact & Support — Hostel Finder',
                'desc'  => 'Contact the Hostel Finder support team for hostel listing help, verification inquiries, or safety reports.',
                'h1'    => 'Contact Hostel Finder',
                'sub'   => 'Questions about a hostel listing, verification badge, promotion plan, or your account?',
                'body'  => <<<HTML
<h2>Direct Support Email</h2>
<p>Reach our team anytime at <a href="mailto:{$contactEmail}"><strong>{$contactEmail}</strong></a>. We typically respond within one business day.</p>
<h2>In-App Support &amp; Listing Reports</h2>
<ul>
  <li><strong>Report a hostel:</strong> Open the listing in the Hostel Finder Android app and tap <strong>Report this listing</strong>.</li>
  <li><strong>General help:</strong> Go to <strong>Profile &rarr; Help &amp; support</strong> inside the app to submit a tracked support ticket directly to our team.</li>
  <li><strong>Hostel verification &amp; promotions:</strong> Hostel owners can request a Verified badge or Featured listing directly from the Owner Dashboard inside the app.</li>
</ul>
<h2>Service Coverage</h2>
<p>Serving hostel seekers and hostel owners across {$citiesStr}, Pakistan.</p>
HTML,
            ],
        };

        $e = static fn(string $s): string => htmlspecialchars($s, ENT_QUOTES, 'UTF-8');
        $apkAvailable = Helpers::apkFilePath() !== null;
        $apkHref = $apkAvailable ? '/downloads/Hostel-Finder.apk' : '/#download-app';

        echo '<!doctype html><html lang="en"><head>';
        echo '<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">';
        echo LandingPage::prePaintThemeScript();
        echo '<meta name="robots" content="index, follow">';
        echo '<title>' . $e($page['title']) . '</title>';
        echo '<meta name="description" content="' . $e($page['desc']) . '">';
        echo '<link rel="canonical" href="' . $e($canonical) . '">';
        echo '<link rel="icon" href="/favicon.ico?v=' . $assetVer . '" sizes="any">';
        echo '<link rel="icon" type="image/svg+xml" href="/assets/favicon.svg?v=' . $assetVer . '">';
        echo '<link rel="icon" type="image/png" sizes="48x48" href="/assets/favicon-48x48.png?v=' . $assetVer . '">';
        echo '<link rel="icon" type="image/png" sizes="96x96" href="/assets/favicon-96x96.png?v=' . $assetVer . '">';
        echo '<link rel="icon" type="image/png" sizes="192x192" href="/assets/favicon-192x192.png?v=' . $assetVer . '">';
        echo '<link rel="apple-touch-icon" sizes="180x180" href="/assets/apple-touch-icon.png?v=' . $assetVer . '">';
        echo '<link rel="manifest" href="/site.webmanifest?v=' . $assetVer . '">';
        echo '<meta name="theme-color" content="#FFFAF4">';
        echo '<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>';
        echo '<link href="https://fonts.googleapis.com/css2?family=Outfit:wght@500;600;700;800&family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">';
        echo '<link rel="stylesheet" href="/assets/css/landing.css?v=' . $assetVer . '">';
        echo '<style>
.legal-hero{background:var(--background-secondary);border-bottom:1px solid var(--border-color);padding:38px 0 42px;text-align:left}
.legal-hero h1{font-size:clamp(30px,4.4vw,48px);font-weight:800;letter-spacing:-.03em;margin-bottom:8px;color:var(--text-primary)}
.legal-hero p{color:var(--text-secondary);font-size:15.5px;max-width:720px;margin:0}
.legal-wrap{width:100%;max-width:1680px;margin:0 auto;padding:38px clamp(20px,3.8vw,60px) 64px}
.legal-card{max-width:980px;background:var(--surface-color);border:1px solid var(--border-color);border-radius:var(--r-lg);padding:30px 28px;box-shadow:0 6px 22px var(--shadow-color)}
.legal-card h2{font-size:19.5px;font-weight:700;margin:24px 0 10px;color:var(--text-primary)}
.legal-card h2:first-child{margin-top:0}
.legal-card p{font-size:15px;color:var(--text-secondary);line-height:1.68;margin-bottom:12px}
.legal-card strong{color:var(--text-primary)}
.legal-card ul{margin:0 0 14px 20px;display:grid;gap:8px;font-size:14.5px;color:var(--text-secondary);line-height:1.65}
.legal-card a{color:var(--text-accent);font-weight:700;text-decoration:none}
.legal-card a:hover{text-decoration:underline}
.legal-card code{background:var(--subtle-color);color:var(--text-primary);padding:2px 6px;border-radius:6px;font-size:13px}
.legal-nav{display:flex;flex-wrap:wrap;gap:8px;margin-top:26px;padding-top:20px;border-top:1px solid var(--border-color)}
.legal-nav a{text-decoration:none;font-size:13px;font-weight:700;color:var(--text-primary);background:var(--background-primary);border:1px solid var(--border-color);padding:8px 14px;border-radius:999px}
.legal-nav a.on{background:var(--button-primary);color:var(--button-primary-text);border-color:var(--button-primary)}
@media(max-width:640px){.legal-card{padding:20px 16px}.legal-wrap{padding:24px 16px 48px}}
</style></head><body>';

        echo '<header class="site-header" style="background:var(--background-primary);border-bottom:1px solid var(--border-color)"><div class="wrap header-inner">';
        echo '<a class="hf-logo" href="/">' . LandingPage::brandLogoSvg() . '<span class="brand-stack"><span class="l1">Hostel</span><span class="l2">Finder</span></span></a>';
        echo '<nav class="hf-nav" aria-label="Primary navigation"><a href="/">Browse Hostels</a><a href="/about">About</a><a href="/privacy-policy">Privacy</a><a href="/terms">Terms</a><a href="/contact">Contact</a></nav>';
        echo '<div class="header-cta"><a class="btn btn-primary" href="' . $e($apkHref) . '"' . ($apkAvailable ? ' download="Hostel-Finder.apk"' : '') . '>Download APK</a></div>';
        echo '</div></header>';

        echo '<section class="legal-hero"><div class="wrap"><h1>' . $page['h1'] . '</h1><p>' . $e($page['sub']) . '</p></div></section>';

        echo '<main class="legal-wrap"><article class="legal-card">' . $page['body'];
        echo '<nav class="legal-nav" aria-label="Legal & Info pages">';
        foreach (['/about' => 'About Us', '/privacy-policy' => 'Privacy Policy', '/terms' => 'Terms & Conditions', '/disclaimer' => 'Safety Disclaimer', '/refund-policy' => 'Payment Policy', '/contact' => 'Contact Us'] as $href => $lbl) {
            echo '<a href="' . $href . '"' . ($href === $path ? ' class="on" aria-current="page"' : '') . '>' . $lbl . '</a>';
        }
        echo '</nav></article></main>';

        echo '<footer><div class="wrap footer-inner"><div class="footer-copy">&copy; ' . $year . ' Hostel Finder &middot; Verified Hostels &amp; Living Areas in Pakistan</div>';
        echo '<div class="footer-links"><a href="/">Home</a><a href="/about">About</a><a href="/privacy-policy">Privacy Policy</a><a href="/terms">Terms</a><a href="/disclaimer">Disclaimer</a><a href="/refund-policy">Payment Policy</a><a href="/contact">Contact</a></div></div></footer>';
        echo '<script src="/assets/js/time-theme-config.js?v=' . $assetVer . '"></script>';
        echo '<script src="/assets/js/time-theme.js?v=' . $assetVer . '"></script>';
        echo '</body></html>';
        exit;
    }
}
