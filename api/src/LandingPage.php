<?php
declare(strict_types=1);

/**
 * Public SEO-friendly & Interactive Landing Page for https://hostelfinder.makdeveloperspk.com/
 *
 * Visual design: Hand-drawn colored-pencil architectural sketch aesthetic matching the
 * finalized Hostel Finder reference, powered by a real-time local-time day–night environment
 * (Morning 5:00–8:00, Day 8:00–16:30, Evening 16:30–19:00, Night 19:00–5:00).
 *
 * Strict rules:
 * - Indexable by Google Search (meta tags, canonical, Open Graph, JSON-LD, favicons, manifest).
 * - Web favicon uses the official orange squircle Hostel Finder pin icon; header logo uses the circular
 *   house-wave Hostel Finder SVG mark with dynamic theme colors.
 * - Preserves ALL existing functionality, navigation destinations, filters, preview modal,
 *   How It Works walkthrough, APK download, FAQ, and Legal pages.
 * - Zero admin links anywhere.
 */
final class LandingPage
{
    /** Reusable dynamic inline SVG Hostel Finder logo (matches Image 3 reference). */
    public static function brandLogoSvg(): string
    {
        return '<svg viewBox="0 0 88 86" fill="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">'
            . '<path d="M44 4C22.46 4 5 21.46 5 43c0 10.6 4.23 20.22 11.1 27.26C21.2 66.2 29.5 64 38 64c4.5 0 9 .6 13.4 1.8V42.5L44 35.8l-7.4 6.7V60h-7.8V39.2L44 25.4l15.2 13.8V68c4.2 1.4 8.3 2.3 12.1 2.7C78.4 63.7 83 53.9 83 43 83 21.46 65.54 4 44 4Z" fill="var(--logo-primary)"/>'
            . '<path d="M39.5 46.8c0-2.1 1.7-3.8 3.8-3.8h1.4c2.1 0 3.8 1.7 3.8 3.8V62c-3-.3-6-.4-9-.3V46.8Z" fill="var(--logo-secondary)"/>'
            . '<path d="M10 75.5c13-8.5 27.2-8.2 40.5-1.2 11.8 6.2 21.6 5.2 28.5-1.2-9 9.6-21.3 12.3-35 5.4-12.5-6.3-23.2-6.7-34-3Z" fill="var(--logo-primary)"/>'
            . '</svg>';
    }

    /** Pre-paint tiny inline script preventing flash of daytime colors during night/evening/morning. */
    public static function prePaintThemeScript(): string
    {
        return '<script>(function(){var h=new Date().getHours()+new Date().getMinutes()/60;'
            . 'var r=document.documentElement;var p="day";'
            . 'if(h>=5&&h<8){p="morning";r.style.setProperty("--background-primary","#F6FCFA");r.style.setProperty("--text-primary","#123D35");r.style.setProperty("--text-accent","#F09A19");}'
            . 'else if(h>=16.5&&h<19){p="evening";r.style.setProperty("--background-primary",h>=18.65?"#221E3A":"#FFECD9");r.style.setProperty("--text-primary",h>=18.65?"#F7F3FF":"#24172E");r.style.setProperty("--text-accent",h>=18.65?"#FFB05A":"#B83E10");if(h>=18.65)r.setAttribute("data-env-tone","dark");}'
            . 'else if(h>=19||h<5){p="night";r.style.setProperty("--background-primary","#091426");r.style.setProperty("--surface-color","#10203B");r.style.setProperty("--text-primary","#F3F6FF");r.style.setProperty("--text-secondary","#B7C5DC");r.style.setProperty("--text-accent","#FFB454");r.setAttribute("data-env-tone","dark");}'
            . 'r.setAttribute("data-env-phase",p);})();</script>';
    }

    public static function renderSitemap(PDO $pdo): never
    {
        header('Content-Type: application/xml; charset=utf-8');
        header('Cache-Control: public, max-age=3600');
        $cities = [];
        try {
            $cities = $pdo->query('SELECT name FROM cities WHERE is_active = 1 ORDER BY sort_order ASC, name ASC')->fetchAll(PDO::FETCH_COLUMN) ?: [];
        } catch (Throwable) {
            $cities = ['Islamabad', 'Lahore', 'Multan', 'Karachi', 'Faisalabad'];
        }
        $today = date('Y-m-d');
        echo '<?xml version="1.0" encoding="UTF-8"?>' . "\n";
        echo '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' . "\n";
        echo "  <url>\n    <loc>https://hostelfinder.makdeveloperspk.com/</loc>\n    <lastmod>{$today}</lastmod>\n    <changefreq>daily</changefreq>\n    <priority>1.0</priority>\n  </url>\n";
        foreach ($cities as $c) {
            $slug = strtolower(preg_replace('/[^a-z0-9]+/i', '-', trim((string)$c)) ?? '');
            if ($slug === '') continue;
            echo "  <url>\n    <loc>https://hostelfinder.makdeveloperspk.com/hostels-in-{$slug}</loc>\n    <lastmod>{$today}</lastmod>\n    <changefreq>daily</changefreq>\n    <priority>0.9</priority>\n  </url>\n";
        }
        foreach (['/about', '/privacy-policy', '/terms', '/disclaimer', '/refund-policy', '/contact'] as $lp) {
            echo "  <url>\n    <loc>https://hostelfinder.makdeveloperspk.com{$lp}</loc>\n    <lastmod>{$today}</lastmod>\n    <changefreq>monthly</changefreq>\n    <priority>0.6</priority>\n  </url>\n";
        }
        echo "</urlset>\n";
        exit;
    }

    public static function render(PDO $pdo, ?string $citySlug = null): never
    {
        header('Content-Type: text/html; charset=utf-8');
        header('Cache-Control: no-cache, must-revalidate');
        header('X-LiteSpeed-Cache-Control: no-cache');

        $cities = [];
        $hostels = [];
        $selectedCity = 'all';

        try {
            $cities = $pdo->query('SELECT name FROM cities WHERE is_active = 1 ORDER BY sort_order ASC, name ASC')->fetchAll(PDO::FETCH_COLUMN) ?: [];
            if (empty($cities)) {
                $cities = ['Islamabad', 'Lahore', 'Multan', 'Karachi', 'Faisalabad'];
            }
            if ($citySlug !== null && $citySlug !== '') {
                $normSlug = strtolower(trim($citySlug));
                $matched = null;
                foreach ($cities as $c) {
                    $slug = strtolower(preg_replace('/[^a-z0-9]+/i', '-', trim((string)$c)) ?? '');
                    if ($slug === $normSlug) {
                        $matched = (string)$c;
                        break;
                    }
                }
                if ($matched === null) {
                    header('Location: /', true, 301);
                    exit;
                }
                $selectedCity = $matched;
            }

            $whereCity = $selectedCity !== 'all' ? ' AND LOWER(c.name) = LOWER(?)' : '';
            $stmt = $pdo->prepare(
                "SELECT h.id, h.name, h.area, h.distance_label, h.price_per_month, h.room_type,
                        h.gender, h.available_beds, h.is_verified,
                        (h.promoted_until IS NOT NULL AND h.promoted_until > NOW()) AS is_promoted,
                        c.name AS city_name,
                        COALESCE(rv.avg_rating, 4.5) AS avg_rating,
                        COALESCE(rv.review_count, 0) AS review_count
                 FROM hostels h
                 INNER JOIN cities c ON c.id = h.city_id
                 INNER JOIN users u ON u.id = h.owner_id
                 LEFT JOIN (
                    SELECT hostel_id, ROUND(AVG(rating), 1) AS avg_rating, COUNT(*) AS review_count
                    FROM reviews WHERE is_hidden = 0 AND status != 'hidden' GROUP BY hostel_id
                 ) rv ON rv.hostel_id = h.id
                 WHERE h.status = 'approved' AND h.deleted_at IS NULL AND c.is_active = 1 AND u.is_suspended = 0 AND u.deleted_at IS NULL{$whereCity}
                 ORDER BY is_promoted DESC, h.is_verified DESC, avg_rating DESC, h.id ASC
                 LIMIT 50"
            );
            $stmt->execute($selectedCity !== 'all' ? [$selectedCity] : []);
            $rows = $stmt->fetchAll();

            $ids = array_map(fn($r) => (int)$r['id'], $rows);
            $imgs = PublicHostelController::fetchImagesMap($pdo, $ids);
            $facs = PublicHostelController::fetchFacilitiesMap($pdo, $ids);

            foreach ($rows as $r) {
                $id = (int)$r['id'];
                $photos = $imgs[$id] ?? [Helpers::imageUrl(null)];
                $hostels[] = [
                    'id'              => $id,
                    'name'            => (string)$r['name'],
                    'area'            => (string)$r['area'],
                    'city'            => (string)$r['city_name'],
                    'distance'        => (string)($r['distance_label'] ?? ''),
                    'price_per_month' => (int)$r['price_per_month'],
                    'room_type'       => Helpers::roomTypeLabel((string)$r['room_type']),
                    'room_type_code'  => (string)$r['room_type'],
                    'gender'          => (string)$r['gender'],
                    'type'            => Helpers::genderLabel((string)$r['gender']),
                    'available_beds'  => (int)$r['available_beds'],
                    'is_verified'     => (bool)$r['is_verified'],
                    'is_promoted'     => (bool)$r['is_promoted'],
                    'rating'          => (float)$r['avg_rating'],
                    'reviews_count'   => (int)$r['review_count'],
                    'facilities'      => $facs[$id] ?? [],
                    'photos'          => $photos,
                    'cover_photo'     => $photos[0],
                ];
            }
        } catch (Throwable) {
            $cities = ['Islamabad', 'Lahore', 'Multan', 'Karachi', 'Faisalabad'];
        }

        if (empty($cities)) {
            $cities = ['Islamabad', 'Lahore', 'Multan', 'Karachi', 'Faisalabad'];
        }

        $apkRelative = 'downloads/Hostel-Finder.apk';
        $apkDiskPath = Helpers::apkFilePath();
        $apkAvailable = $apkDiskPath !== null;
        $apkSizeMb = $apkAvailable ? number_format(filesize($apkDiskPath) / (1024 * 1024), 1) . ' MB' : '';
        $apkUpdated = $apkAvailable ? date('M j, Y', (int)filemtime($apkDiskPath)) : '';

        $e = fn(string $s): string => htmlspecialchars($s, ENT_QUOTES, 'UTF-8');
        $baseOrigin = 'https://hostelfinder.makdeveloperspk.com';
        $citySlugOut = $selectedCity !== 'all'
            ? strtolower(preg_replace('/[^a-z0-9]+/i', '-', $selectedCity) ?? '')
            : '';
        $canonical = $citySlugOut !== ''
            ? $baseOrigin . '/hostels-in-' . $citySlugOut
            : $baseOrigin . '/';
        $citiesStr = implode(', ', $cities);
        $assetVer = '20261223o';

        $pageTitle = $selectedCity !== 'all'
            ? "Hostel Finder — Right Hostel & Student Living Place in {$selectedCity}"
            : 'Hostel Finder — Find the Right Hostel & Student Living Place in Pakistan';
        $pageDesc = $selectedCity !== 'all'
            ? "Hostel Finder (formerly Hostel Hunt) helps you find the right hostel, student living room, and verified living place in {$selectedCity}. Connect directly with trusted boys & girls hostel owners in {$selectedCity}."
            : "Hostel Finder (formerly Hostel Hunt) helps you find the right hostel, student living room, and verified living place across {$citiesStr}. Browse boys & girls hostels and connect directly with trusted hostel owners in Pakistan.";
        $pageKeywords = $selectedCity !== 'all'
            ? "Hostel Finder, Hostel Hunt, right hostel, living place, living room, student living room, hostel owner, hostels in {$selectedCity}, boys hostel {$selectedCity}, girls hostel {$selectedCity}, living area in {$selectedCity}"
            : "Hostel Finder, Hostel Hunt, right hostel, living place, living room, student living room, hostel owner, hostel finder pakistan, boys hostel, girls hostel, shared rooms, hostels in {$citiesStr}";

        $faqs = [
            ['Is Hostel Finder free for students and seekers?', 'Yes. Searching hostels and living places, shortlisting stays, viewing full hostel details in the app, and submitting booking applications is completely free for seekers with zero commission.'],
            ['Is Hostel Finder the same as Hostel Hunt?', 'Yes — Hostel Hunt is now Hostel Finder. Whether you are searching for Hostel Finder, Hostel Hunt, a student living room, a safe living place, or the right hostel near your university or workplace, all verified listings and hostel owner accounts live here.'],
            ['How can a hostel owner list their hostel on Hostel Finder?', 'Hostel owners can download the Hostel Finder Android app, register with CNIC and email verification, upload their CNIC and a hostel document, and publish single rooms and shared rooms with independent availability, rent, and facilities.'],
            ['Why do I need the Android app to apply and contact hostel owners?', 'To keep listings verified and protect both seekers and hostel owners from spam, full room details, direct call or SMS, and applications run inside the Hostel Finder app.'],
            ['Which cities and living areas are supported right now?', 'Hostel Finder currently covers ' . $citiesStr . ' with verified boys hostels, girls hostels, single rooms, double rooms, shared rooms, and dormitory student living rooms.'],
        ];

        $itemList = [];
        foreach (array_slice($hostels, 0, 12) as $idx => $hItem) {
            $itemList[] = [
                '@type' => 'ListItem',
                'position' => $idx + 1,
                'item' => [
                    '@type' => 'Hostel',
                    'name' => $hItem['name'],
                    'image' => $hItem['cover_photo'],
                    'address' => [
                        '@type' => 'PostalAddress',
                        'addressLocality' => $hItem['area'] . ', ' . $hItem['city'],
                        'addressCountry' => 'PK',
                    ],
                    'priceRange' => 'Rs ' . number_format((int)$hItem['price_per_month']) . '/month',
                ],
            ];
        }

        $jsonLd = [
            '@context' => 'https://schema.org',
            '@graph' => [
                [
                    '@type' => 'Organization',
                    'name' => 'Hostel Finder',
                    'url' => $baseOrigin . '/',
                    'logo' => [
                        '@type' => 'ImageObject',
                        'url' => $baseOrigin . '/assets/favicon-512x512.png',
                        'width' => 512,
                        'height' => 512,
                    ],
                    'image' => $baseOrigin . '/assets/favicon-512x512.png',
                    'areaServed' => 'Pakistan',
                ],
                [
                    '@type' => 'WebSite',
                    'name' => 'Hostel Finder',
                    'alternateName' => ['HostelFinder', 'Hostel Finder Pakistan', 'Hostel Hunt'],
                    'url' => $baseOrigin . '/',
                    'description' => $pageDesc,
                    'areaServed' => $cities,
                    'potentialAction' => [
                        '@type' => 'SearchAction',
                        'target' => $baseOrigin . '/?q={search_term_string}',
                        'query-input' => 'required name=search_term_string',
                    ],
                ],
                [
                    '@type' => 'MobileApplication',
                    'name' => 'Hostel Finder',
                    'operatingSystem' => 'Android',
                    'applicationCategory' => 'LifestyleApplication',
                    'softwareVersion' => '1.0.0',
                    'downloadUrl' => $baseOrigin . '/' . $apkRelative,
                    'offers' => ['@type' => 'Offer', 'price' => '0', 'priceCurrency' => 'PKR'],
                ],
                [
                    '@type' => 'FAQPage',
                    'mainEntity' => array_map(fn($f) => [
                        '@type' => 'Question',
                        'name' => $f[0],
                        'acceptedAnswer' => ['@type' => 'Answer', 'text' => $f[1]],
                    ], $faqs),
                ],
                [
                    '@type' => 'ItemList',
                    'name' => $selectedCity !== 'all' ? "Verified Hostels in {$selectedCity}" : 'Verified Hostels & Living Places in Pakistan',
                    'numberOfItems' => count($itemList),
                    'itemListElement' => $itemList,
                ],
            ],
        ];

        $bootJson = json_encode([
            'hostels'      => $hostels,
            'cities'       => $cities,
            'initialCity'  => $selectedCity,
            'apkAvailable' => $apkAvailable,
            'apkUrl'       => '/' . $apkRelative,
            'apkSizeLabel' => $apkSizeMb,
        ], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT);

        $apkHref = $apkAvailable ? '/' . $apkRelative : '#download-app';
        $apkAttr = $apkAvailable ? ' download="Hostel-Finder.apk" data-apk-download="1"' : ' data-apk-download="0"';
        $dlSvg = '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>';

        echo '<!doctype html><html lang="en"><head>';
        echo '<meta charset="utf-8">';
        echo '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">';
        echo self::prePaintThemeScript();
        echo '<meta name="robots" content="index, follow, max-image-preview:large, max-snippet:-1">';
        echo '<title>' . $e($pageTitle) . '</title>';
        echo '<meta name="description" content="' . $e($pageDesc) . '">';
        echo '<meta name="keywords" content="' . $e($pageKeywords) . '">';
        echo '<meta name="application-name" content="Hostel Finder">';
        echo '<link rel="canonical" href="' . $e($canonical) . '">';
        echo '<link rel="icon" href="/favicon.ico?v=' . $assetVer . '" sizes="any">';
        echo '<link rel="icon" type="image/svg+xml" href="/assets/favicon.svg?v=' . $assetVer . '">';
        echo '<link rel="icon" type="image/png" sizes="48x48" href="/assets/favicon-48x48.png?v=' . $assetVer . '">';
        echo '<link rel="icon" type="image/png" sizes="96x96" href="/assets/favicon-96x96.png?v=' . $assetVer . '">';
        echo '<link rel="icon" type="image/png" sizes="192x192" href="/assets/favicon-192x192.png?v=' . $assetVer . '">';
        echo '<link rel="apple-touch-icon" sizes="180x180" href="/assets/apple-touch-icon.png?v=' . $assetVer . '">';
        echo '<link rel="manifest" href="/site.webmanifest?v=' . $assetVer . '">';
        echo '<meta name="theme-color" content="#FFFAF4">';
        echo '<meta property="og:type" content="website">';
        echo '<meta property="og:site_name" content="Hostel Finder">';
        echo '<meta property="og:title" content="' . $e($pageTitle) . '">';
        echo '<meta property="og:description" content="' . $e($pageDesc) . '">';
        echo '<meta property="og:url" content="' . $e($canonical) . '">';
        echo '<meta property="og:image" content="' . $baseOrigin . '/assets/favicon-512x512.png">';
        echo '<meta name="twitter:card" content="summary_large_image">';
        echo '<meta name="twitter:title" content="' . $e($pageTitle) . '">';
        echo '<meta name="twitter:description" content="' . $e($pageDesc) . '">';
        echo '<meta name="twitter:image" content="' . $baseOrigin . '/assets/favicon-512x512.png">';
        echo '<script type="application/ld+json">' . json_encode($jsonLd, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . '</script>';
        echo '<link rel="preconnect" href="https://fonts.googleapis.com">';
        echo '<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>';
        echo '<link href="https://fonts.googleapis.com/css2?family=Outfit:wght@500;600;700;800&family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">';
        echo '<link rel="stylesheet" href="/assets/css/landing.css?v=' . $assetVer . '">';
        echo '</head><body>';

        echo '<a class="skip-link" href="#hostels">Skip to hostels</a>';

        // ================= FULL-VIEWPORT HERO WITH SEAMLESS BLENDED HEADER =================
        echo '<section class="hero-stage" id="top">';
        echo '<div class="hero-arc-clip" aria-hidden="true"><div class="hero-arc-bg"></div></div>';

        // Header — retains ONLY existing Hostel Finder navigation destinations
        echo '<header class="site-header"><div class="wrap header-inner">';
        echo '<a class="hf-logo" href="/" aria-label="Hostel Finder home">' . self::brandLogoSvg() . '<span class="brand-stack"><span class="l1">Hostel</span><span class="l2">Finder</span></span></a>';

        echo '<nav class="hf-nav" aria-label="Primary navigation">';
        echo '<a href="#hostels" class="is-active">Browse Hostels</a>';
        echo '<a href="#how-it-works">How It Works</a>';
        echo '<a href="#download-app">Android App</a>';
        echo '<a href="#faq">FAQ</a>';
        echo '</nav>';

        echo '<div class="header-cta">';
        echo '<a class="btn btn-primary" href="' . $e($apkHref) . '"' . $apkAttr . '>' . $dlSvg . '<span>Download<span class="dl-apk-suffix"> APK</span></span></a>';
        echo '<button type="button" class="menu-btn" id="mobileMenuBtn" aria-label="Toggle menu" aria-expanded="false" aria-controls="mobileNav">';
        echo '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><line x1="4" y1="7" x2="20" y2="7"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="4" y1="17" x2="20" y2="17"/></svg>';
        echo '</button>';
        echo '</div></div></header>';

        echo '<nav class="mobile-nav" id="mobileNav" aria-label="Mobile navigation">';
        echo '<a href="#hostels">Browse Hostels</a>';
        echo '<a href="#how-it-works">How It Works</a>';
        echo '<a href="#download-app">Android App</a>';
        echo '<a href="#faq">FAQ</a>';
        echo '<a href="/about">About Us</a>';
        echo '<a href="/contact">Contact Us</a>';
        echo '</nav>';

        // Two-Column Hero (Clean Reference Layout — zero search bar / zero badges / zero stats)
        echo '<div class="wrap hero-grid">';
        echo '<div class="hero-copy">';
        echo '<div class="hero-heading-wrap">';
        echo '<svg class="hero-sparks" viewBox="0 0 56 56" fill="none" aria-hidden="true">';
        echo '<line x1="12" y1="26" x2="22" y2="6" stroke="currentColor" stroke-width="5.5" stroke-linecap="round"/>';
        echo '<line x1="25" y1="34" x2="46" y2="16" stroke="currentColor" stroke-width="5.5" stroke-linecap="round"/>';
        echo '<line x1="28" y1="45" x2="50" y2="42" stroke="currentColor" stroke-width="5.5" stroke-linecap="round"/>';
        echo '</svg>';
        if ($selectedCity !== 'all') {
            echo '<h1 class="h1-city">Find Your<br><span class="accent-word">Perfect</span> Stay<br>in ' . $e($selectedCity) . '</h1>';
        } else {
            echo '<h1>Find Your<br><span class="accent-word">Perfect</span> Hostel</h1>';
        }
        echo '</div>';
        echo '<p class="hero-tagline">Student stays made simple.</p>';
        echo '</div>';

        // Right Column — Theme-Adaptive Circular Live Watch + Hand-Drawn Architectural Illustration
        echo '<div class="hero-visual">';
        echo self::liveClockWidgetHtml();
        echo '<div class="scene-wrap" id="hostelSceneWrap" role="img" aria-label="Hand-drawn animated hostel building with sun, moon, clouds, trees, and birds synchronized with local time">';
        echo self::hostelSceneSvg();
        echo '</div></div>';
        echo '</div>';

        // Elevated 3D Glassy Pill Search Bar tucked neatly beneath the hero row (custom CSS/JS dropdowns, zero page reload)
        $searchSvg = '<svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><line x1="20" y1="20" x2="16.2" y2="16.2"/></svg>';
        $chevSvg = '<svg class="hf-dd-chev" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="6 9 12 15 18 9"/></svg>';
        $checkSvg = '<svg class="hf-dd-check" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="20 6 9 17 4 12"/></svg>';
        $cityDisplayLabel = $selectedCity !== 'all' ? $selectedCity : 'All Cities';
        echo '<div class="wrap hero-search-wrap">';
        echo '<form class="hero-search-pill" id="heroSearchForm" role="search" aria-label="Quick hostel search">';
        echo '<label class="hs-field hs-query" for="heroSearchInput">' . $searchSvg . '<input type="search" id="heroSearchInput" placeholder="Hostel name or area..." autocomplete="off"></label>';
        echo '<span class="hs-divider" aria-hidden="true"></span>';

        // Custom CSS/JS Dropdown: City
        echo '<div class="hf-dd" data-dd="city" data-dd-value="' . $e($selectedCity) . '">';
        echo '<button type="button" class="hf-dd-trigger" id="ddCityBtn" aria-haspopup="listbox" aria-expanded="false" aria-label="Select city"><span class="hf-dd-label">' . $e($cityDisplayLabel) . '</span>' . $chevSvg . '</button>';
        echo '<div class="hf-dd-menu" role="listbox" aria-labelledby="ddCityBtn" hidden>';
        echo '<button type="button" class="hf-dd-option' . ($selectedCity === 'all' ? ' is-selected' : '') . '" role="option" aria-selected="' . ($selectedCity === 'all' ? 'true' : 'false') . '" data-dd-opt="all"><span>All Cities</span>' . $checkSvg . '</button>';
        foreach ($cities as $c) {
            $cv = (string)$c;
            $isSel = $selectedCity === $cv;
            echo '<button type="button" class="hf-dd-option' . ($isSel ? ' is-selected' : '') . '" role="option" aria-selected="' . ($isSel ? 'true' : 'false') . '" data-dd-opt="' . $e($cv) . '"><span>' . $e($cv) . '</span>' . $checkSvg . '</button>';
        }
        echo '</div></div>';
        echo '<span class="hs-divider" aria-hidden="true"></span>';

        // Custom CSS/JS Dropdown: Hostel Type
        echo '<div class="hf-dd" data-dd="category" data-dd-value="all">';
        echo '<button type="button" class="hf-dd-trigger" id="ddTypeBtn" aria-haspopup="listbox" aria-expanded="false" aria-label="Select hostel type"><span class="hf-dd-label">All Types</span>' . $chevSvg . '</button>';
        echo '<div class="hf-dd-menu" role="listbox" aria-labelledby="ddTypeBtn" hidden>';
        foreach ([['all', 'All Types'], ['boys', 'Boys Hostels'], ['girls', 'Girls Hostels'], ['verified', 'Verified Only']] as [$tv, $tl]) {
            $isSel = $tv === 'all';
            echo '<button type="button" class="hf-dd-option' . ($isSel ? ' is-selected' : '') . '" role="option" aria-selected="' . ($isSel ? 'true' : 'false') . '" data-dd-opt="' . $e($tv) . '"><span>' . $e($tl) . '</span>' . $checkSvg . '</button>';
        }
        echo '</div></div>';
        echo '<span class="hs-divider" aria-hidden="true"></span>';

        // Custom CSS/JS Dropdown: Room Type (Single, Double, Shared, Dormitory)
        echo '<div class="hf-dd" data-dd="roomType" data-dd-value="all">';
        echo '<button type="button" class="hf-dd-trigger" id="ddRoomBtn" aria-haspopup="listbox" aria-expanded="false" aria-label="Select room type"><span class="hf-dd-label">All Rooms</span>' . $chevSvg . '</button>';
        echo '<div class="hf-dd-menu" role="listbox" aria-labelledby="ddRoomBtn" hidden>';
        foreach ([['all', 'All Rooms'], ['Single', 'Single'], ['Double', 'Double'], ['Shared', 'Shared'], ['Dormitory', 'Dormitory']] as [$rv, $rl]) {
            $isSel = $rv === 'all';
            echo '<button type="button" class="hf-dd-option' . ($isSel ? ' is-selected' : '') . '" role="option" aria-selected="' . ($isSel ? 'true' : 'false') . '" data-dd-opt="' . $e($rv) . '"><span>' . $e($rl) . '</span>' . $checkSvg . '</button>';
        }
        echo '</div></div>';

        echo '<button type="submit" class="hs-submit-btn">Search</button>';
        echo '</form></div></section>';

        // ================= CLEAN LIVE HOSTELS GALLERY (no complex filter bar, no prices/beds/preview) =================
        echo '<main id="mainContent"><section class="sec" id="hostels"><div class="wrap">';
        echo '<div class="sec-head"><div><h2>Explore live hostels</h2><p class="sub">Search by hostel name, area, type, or room category above. Tap any hostel to download the app and sign in for full details.</p></div>';
        echo '<span class="result-badge" id="resultCount">' . count($hostels) . ' hostels found</span></div>';

        echo '<div class="loading-bar" id="loadingBar" role="status" aria-live="polite"><span class="spinner" aria-hidden="true"></span>Updating hostels...</div>';

        echo '<div class="grid" id="hostelsGrid">';
        foreach ($hostels as $h) {
            echo '<article class="card" data-hostel-id="' . (int)$h['id'] . '" data-open-modal="' . (int)$h['id'] . '"><div class="photo"><img src="' . $e($h['cover_photo']) . '" alt="' . $e($h['name']) . '" loading="lazy">';
            echo '<div class="badges-top-left">';
            if ($h['is_verified']) echo '<span class="tag-v">Verified</span>';
            if ($h['is_promoted']) echo '<span class="tag-p">Featured</span>';
            echo '</div>';
            echo '<div class="badges-bottom"><span class="tag-t">' . $e($h['type']) . '</span></div></div>';
            echo '<div class="body"><div class="top"><h3>' . $e($h['name']) . '</h3><span class="rate"><span class="star">&#9733;</span> ' . number_format((float)$h['rating'], 1) . '</span></div>';
            echo '<div class="loc">' . $e($h['area']) . ', ' . $e($h['city']) . '</div></div></article>';
        }
        echo '</div></div></section>';

        // Interactive How It Works (Seekers & Owners)
        echo '<section class="sec sec-alt" id="how-it-works"><div class="wrap">';
        echo '<div class="sec-head"><div><h2>How Hostel Finder works</h2><p class="sub">Step through the journey for students finding a stay or owners managing single and shared rooms.</p></div>';
        echo '<div class="role-tabs" role="tablist" aria-label="Choose walkthrough role">';
        echo '<button type="button" class="role-tab active" role="tab" aria-selected="true" data-role-tab="seeker">For Hostel Seekers</button>';
        echo '<button type="button" class="role-tab" role="tab" aria-selected="false" data-role-tab="owner">For Hostel Owners</button>';
        echo '</div></div>';
        echo '<div class="process-stage">';
        echo '<div class="process-nodes" id="processNodes">';
        echo '<button type="button" class="process-node active" data-proc-idx="0" aria-current="step"><div class="node-head"><span class="step-num">1</span><span class="node-tag">Step 1 · Discover</span></div><h3>Filter by city, room type &amp; rent</h3><p>Compare verified boys and girls hostels, single rooms, and shared beds across ' . $e($citiesStr) . '.</p></button>';
        echo '<button type="button" class="process-node" data-proc-idx="1" aria-current="false"><div class="node-head"><span class="step-num">2</span><span class="node-tag">Step 2 · Inspect</span></div><h3>Check rooms, facilities &amp; reviews</h3><p>Inspect real room photos, separate single-room and shared-bed availability, monthly rent, and resident ratings inside the app.</p></button>';
        echo '<button type="button" class="process-node" data-proc-idx="2" aria-current="false"><div class="node-head"><span class="step-num">3</span><span class="node-tag">Step 3 · Connect</span></div><h3>Apply or call the owner directly</h3><p>Submit your booking request in one tap, or call and send SMS to the hostel owner directly — 100% free with zero seeker commission.</p></button>';
        echo '</div>';
        echo '<div class="process-bar-row"><p class="process-caption" id="processCaption" aria-live="polite">Step 1 of 3 — Set your city, budget, and single or shared room preference.</p>';
        echo '<div class="process-controls"><button type="button" class="ctrl-btn" id="procPrev" disabled>Previous</button><button type="button" class="ctrl-btn primary" id="procNext">Next step</button></div></div></div>';
        echo '</div></section>';

        // Android APK Download Section
        echo '<section class="sec" id="download-app"><div class="wrap"><div class="apk-banner">';
        echo '<div class="apk-copy">';
        echo '<div class="apk-brand-row"><img src="/assets/favicon-96x96.png?v=' . $assetVer . '" alt="Hostel Finder icon"><span>Android App &middot; v1.0.0' . ($apkUpdated !== '' ? ' &middot; ' . $e($apkUpdated) : '') . ($apkSizeMb !== '' ? ' &middot; ' . $e($apkSizeMb) : '') . '</span></div>';
        echo '<h2>Get the Hostel Finder Android App</h2>';
        echo '<p>Inspect complete room photos, single and shared availability, facilities, and reviews, apply in one tap, call hostel owners directly, or list your hostel with zero commission.</p>';
        echo '<div class="apk-actions">';
        echo '<a class="btn btn-primary btn-lg" href="' . $e($apkHref) . '"' . $apkAttr . '>' . $dlSvg . 'Download APK' . ($apkSizeMb !== '' ? ' (' . $e($apkSizeMb) . ')' : '') . '</a>';
        echo '<a class="btn btn-ghost btn-lg" href="#hostels">Back to Hostels</a>';
        echo '</div></div>';
        echo '<div class="apk-steps-box"><h3>How to install on Android</h3><ol class="apk-steps-list">';
        echo '<li><b>1</b><span>Tap <strong>Download APK</strong> to save <strong>Hostel-Finder.apk</strong> to your phone.</span></li>';
        echo '<li><b>2</b><span>Open the downloaded file and allow <strong>Install unknown apps</strong> for your browser once.</span></li>';
        echo '<li><b>3</b><span>Tap <strong>Install</strong>, open Hostel Finder, and join as a Hostel Seeker or Hostel Owner.</span></li>';
        echo '</ol></div></div></div></section>';

        // FAQ
        echo '<section class="sec sec-alt" id="faq"><div class="wrap">';
        echo '<div class="sec-head"><div><h2>Frequently asked questions</h2><p class="sub">Everything you need to know about browsing, applying, and installing the app.</p></div></div>';
        echo '<div class="faq-list">';
        foreach ($faqs as $idx => $faq) {
            $openClass = $idx === 0 ? ' open' : '';
            $expanded = $idx === 0 ? 'true' : 'false';
            echo '<div class="faq-item' . $openClass . '"><button type="button" class="faq-q" data-faq-btn aria-expanded="' . $expanded . '"><span>' . $e($faq[0]) . '</span><span class="faq-plus" aria-hidden="true">+</span></button><div class="faq-a">' . $e($faq[1]) . '</div></div>';
        }
        echo '</div></div></section></main>';

        // Preview Modal
        echo '<div class="modal-backdrop" id="hostelModal" role="dialog" aria-modal="true" aria-labelledby="modalTitle"><div class="modal">';
        echo '<button type="button" class="modal-close" id="modalCloseBtn" aria-label="Close preview">&times;</button>';
        echo '<div class="modal-photo"><img id="modalMainPhoto" src="/assets/favicon-512x512.png" alt="Hostel preview"></div>';
        echo '<div class="modal-thumbs" id="modalThumbs"></div>';
        echo '<div class="modal-body"><div class="top"><h3 id="modalTitle">Hostel Details</h3></div>';
        echo '<div class="modal-meta" id="modalMeta"></div>';
        echo '<div class="modal-gate"><strong>Download the app &amp; sign in to view full details</strong>';
        echo '<p>Download the Hostel Finder Android APK and sign in as a Hostel Seeker or Hostel Owner to check room prices, availability, facilities, reviews, and contact the owner directly.</p>';
        echo '<a class="btn btn-primary btn-lg" href="' . $e($apkHref) . '"' . $apkAttr . '>' . $dlSvg . 'Download Android APK' . ($apkSizeMb !== '' ? ' (' . $e($apkSizeMb) . ')' : '') . '</a></div></div></div></div>';

        echo '<div class="toast" id="hhToast" role="status" aria-live="polite"></div>';

        echo '<footer><div class="wrap footer-inner">';
        echo '<div class="footer-copy">&copy; ' . date('Y') . ' Hostel Finder (formerly Hostel Hunt) &middot; Right Hostel, Student Living Room &amp; Living Place in Pakistan</div>';
        echo '<div class="footer-links"><a href="/">All Cities</a>';
        foreach ($cities as $c) {
            $slug = strtolower(preg_replace('/[^a-z0-9]+/i', '-', trim((string)$c)) ?? '');
            if ($slug !== '') echo '<a href="/hostels-in-' . $e($slug) . '">Hostels in ' . $e((string)$c) . '</a>';
        }
        echo '<a href="' . $e($apkHref) . '"' . $apkAttr . '>Download APK</a></div>';
        echo '<div class="footer-links footer-legal"><a href="/about">About Us</a><a href="/privacy-policy">Privacy Policy</a><a href="/terms">Terms &amp; Conditions</a><a href="/disclaimer">Safety Disclaimer</a><a href="/refund-policy">Payment Policy</a><a href="/contact">Contact Us</a></div>';
        echo '</div></footer>';

        echo '<script>window.HH_PUBLIC_DATA=' . $bootJson . ';</script>';
        echo '<script src="/assets/js/time-theme-config.js?v=' . $assetVer . '"></script>';
        echo '<script src="/assets/js/time-theme.js?v=' . $assetVer . '"></script>';
        echo '<script src="/assets/js/hostel-scene.js?v=' . $assetVer . '" defer></script>';
        echo '<script src="/assets/js/live-clock.js?v=' . $assetVer . '" defer></script>';
        echo '<script src="/assets/js/landing.js?v=' . $assetVer . '" defer></script>';
        echo '</body></html>';
        exit;
    }

    /**
     * Sleek circular theme-adaptive watch perched cleanly above/beside the architecture.
     * Defaults to LIVE device time ("Current"); switching to "Change" unlocks needle dragging
     * & AM/PM toggle purely for the active session (browser reload always resets to Current).
     */
    private static function liveClockWidgetHtml(): string
    {
        $ticks = '';
        for ($i = 0; $i < 12; $i++) {
            if ($i % 3 === 0) continue; // numerals stand cleanly at 12, 3, 6, 9
            $ang = $i * 30;
            $ticks .= '<line x1="80" y1="13" x2="80" y2="20" stroke="var(--text-primary)" stroke-width="1.6" stroke-linecap="round" opacity="0.52" transform="rotate(' . $ang . ' 80 80)"/>';
        }

        return <<<HTML
<aside class="clock-dock" id="hfClockCard" aria-label="Live local time watch and day-night theme preview">
  <div class="clock-dial-wrap">
    <svg id="hfClockDial" class="clock-dial" viewBox="0 0 160 160" role="slider" aria-label="Watch time needle preview" aria-disabled="true" tabindex="-1">
      <defs>
        <radialGradient id="clkFaceGrad" cx="38%" cy="32%" r="72%">
          <stop offset="0%" stop-color="var(--surface-color)"/>
          <stop offset="72%" stop-color="var(--background-primary)"/>
          <stop offset="100%" stop-color="var(--sky-color)" stop-opacity="0.72"/>
        </radialGradient>
      </defs>
      <circle class="clk-bezel" cx="80" cy="80" r="76"/>
      <circle class="clk-face" cx="80" cy="80" r="69" fill="url(#clkFaceGrad)"/>
      <circle class="clk-ring" cx="80" cy="80" r="66"/>
      <circle class="clk-preview-halo" cx="80" cy="80" r="78"/>
      {$ticks}
      <text class="clk-num" x="80" y="29">12</text>
      <text class="clk-num" x="133" y="84">3</text>
      <text class="clk-num" x="80" y="139">6</text>
      <text class="clk-num" x="27" y="84">9</text>
      <g id="clkHourHand" transform="rotate(0 80 80)">
        <line class="clk-hand-hit" x1="80" y1="84" x2="80" y2="44"/>
        <line class="clk-hand-hour" x1="80" y1="86" x2="80" y2="50"/>
      </g>
      <g id="clkMinuteHand" transform="rotate(0 80 80)">
        <line class="clk-hand-hit" x1="80" y1="84" x2="80" y2="30"/>
        <line class="clk-hand-min" x1="80" y1="88" x2="80" y2="37"/>
      </g>
      <g id="clkSecondHand" transform="rotate(0 80 80)">
        <line class="clk-hand-sec" x1="80" y1="92" x2="80" y2="34"/>
      </g>
      <rect class="clk-period-box" x="62" y="99" width="36" height="17" rx="8.5"/>
      <text class="clk-period-txt" id="clkDialPeriod" x="80" y="111">AM</text>
      <circle class="clk-pin" cx="80" cy="80" r="4.6"/>
      <circle class="clk-pin-core" cx="80" cy="80" r="2.1"/>
    </svg>
  </div>
  <div class="clock-controls-bar">
    <div class="clock-readout-row">
      <span class="clk-live-dot" aria-hidden="true"></span>
      <span class="clk-digital" id="clkDigital">--:--</span>
      <span class="clk-ampm-pill" role="group" aria-label="AM or PM">
        <button type="button" id="btnClkAm" class="ampm-btn" disabled aria-pressed="true">AM</button>
        <button type="button" id="btnClkPm" class="ampm-btn" disabled aria-pressed="false">PM</button>
      </span>
    </div>
    <div class="clock-actions" role="group" aria-label="Watch mode">
      <button type="button" id="btnClkCurrent" class="clk-btn is-active" aria-pressed="true">Current</button>
      <button type="button" id="btnClkSet" class="clk-btn" aria-pressed="false">Change</button>
    </div>
    <span class="clk-hint-line" id="clkHint">Live time</span>
  </div>
</aside>
HTML;
    }

    /**
     * Modular hand-drawn colored-pencil architectural Hostel SVG scene (760x540).
     * Separately addressable layers:
     *  - #sceneStars (twinkling night stars)
     *  - #layerCelestial (#sceneSun w/ glow, #sceneMoon crescent)
     *  - #layerClouds (3 drifting hand-drawn clouds)
     *  - #layerBuilding (3-storey perspective hostel w/ recessed windows & #win-1..#win-12 lighting)
     *  - #layerGround (minimal pencil ground strokes & bushes)
     *  - #layerTrees (left & right pencil-shaded trees w/ swaying foliage groups)
     *  - #layerBirds (4 articulated hand-drawn birds w/ wings, open/closed eyes & sleeping Zzz)
     */
    private static function hostelSceneSvg(): string
    {
        $birdSvg = static function (string $id, string $x, string $y): string {
            return '<g class="bird-actor" id="' . $id . '" transform="translate(' . $x . ' ' . $y . ')" style="cursor:pointer">'
                // Body
                . '<ellipse cx="0" cy="0" rx="8.5" ry="5.6" class="svg-wall svg-stroke" stroke-width="1.6"/>'
                // Tail feathers
                . '<path d="M-7 0 L-14 -3.5 L-13 2.5 Z" class="svg-tree-shade svg-stroke" stroke-width="1.3" stroke-linejoin="round"/>'
                // Wing left (upper/back) & wing right (front)
                . '<g class="wing-l"><path d="M-2 -2 C-6 -10, -1 -13, 4 -7" fill="none" class="svg-stroke" stroke-width="1.7" stroke-linecap="round"/></g>'
                . '<g class="wing-r"><path d="M-4 0 C-2 -4, 4 -3, 6 2" class="svg-win-frame svg-stroke" stroke-width="1.3" stroke-linejoin="round"/></g>'
                // Head & beak
                . '<circle cx="6.5" cy="-3.5" r="4.2" class="svg-wall svg-stroke" stroke-width="1.5"/>'
                . '<polygon points="10.2,-4 14.5,-2.6 10.2,-1.5" fill="var(--text-accent)" class="svg-stroke" stroke-width="1"/>'
                // Eyes (open vs sleeping curve)
                . '<circle class="eye-open" cx="7.7" cy="-4.1" r="1" fill="var(--stroke-color)"/>'
                . '<path class="eye-closed svg-stroke" d="M6.4 -4 Q7.7 -2.9 9 -4" fill="none" stroke-width="1.2" stroke-linecap="round" style="opacity:0"/>'
                // Little feet
                . '<path d="M-1 5 L-1 8.5 M3 5 L3 8.5" class="svg-stroke" stroke-width="1.2" stroke-linecap="round"/>'
                // Nighttime sleeping Zzz symbols
                . '<g class="bird-zzz" style="opacity:0">'
                . '<text class="z1" x="11" y="-12" font-size="9.5">z</text>'
                . '<text class="z2" x="16" y="-22" font-size="11.5">z</text>'
                . '<text class="z3" x="22" y="-33" font-size="14">Z</text>'
                . '</g></g>';
        };

        return <<<SVG
<svg id="hostelSceneSvg" class="scene-svg" viewBox="0 0 760 540" fill="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
  <defs>
    <!-- Subtle colored-pencil grain filter (lightweight, static) -->
    <filter id="pencilSoft" x="-5%" y="-5%" width="110%" height="110%">
      <feTurbulence type="fractalNoise" baseFrequency="0.65" numOctaves="2" seed="7" result="noise"/>
      <feDisplacementMap in="SourceGraphic" in2="noise" scale="1.2" xChannelSelector="R" yChannelSelector="G"/>
    </filter>
    <!-- Subtle window glow for evening/night -->
    <radialGradient id="winHalo" cx="50%" cy="50%" r="60%">
      <stop offset="0%" stop-color="var(--window-light)" stop-opacity="0.95"/>
      <stop offset="100%" stop-color="var(--window-light)" stop-opacity="0"/>
    </radialGradient>
    <!-- Subtle sun/moon soft halo -->
    <radialGradient id="celestialHalo" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="var(--sun-color)" stop-opacity="0.52"/>
      <stop offset="56%" stop-color="var(--sun-color)" stop-opacity="0.22"/>
      <stop offset="100%" stop-color="var(--sun-color)" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="sunHighlight" cx="42%" cy="38%" r="55%">
      <stop offset="0%" stop-color="#FFFDF2" stop-opacity="0.34"/>
      <stop offset="70%" stop-color="#FFFDF2" stop-opacity="0.06"/>
      <stop offset="100%" stop-color="#FFFDF2" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="moonHalo" cx="50%" cy="50%" r="50%">
      <stop offset="0%" stop-color="var(--moon-color)" stop-opacity="0.32"/>
      <stop offset="52%" stop-color="var(--moon-color)" stop-opacity="0.11"/>
      <stop offset="100%" stop-color="var(--moon-color)" stop-opacity="0"/>
    </radialGradient>
  </defs>

  <!-- Nighttime Stars (hand-drawn sparse pinpoints) -->
  <g id="sceneStars" style="opacity:0;transition:opacity 800ms ease">
    <path class="star-pt" d="M128 76 l2 6 6 2 -6 2 -2 6 -2 -6 -6 -2 6 -2 Z" fill="#FFF3D0"/>
    <circle class="star-pt" cx="210" cy="54" r="2.2" fill="#FFF3D0"/>
    <path class="star-pt" d="M312 62 l1.6 4.8 4.8 1.6 -4.8 1.6 -1.6 4.8 -1.6 -4.8 -4.8 -1.6 4.8 -1.6 Z" fill="#FFFFFF"/>
    <circle class="star-pt" cx="525" cy="48" r="2.5" fill="#FFF3D0"/>
    <path class="star-pt" d="M622 92 l2 6 6 2 -6 2 -2 6 -2 -6 -6 -2 6 -2 Z" fill="#FFF3D0"/>
    <circle class="star-pt" cx="690" cy="148" r="2" fill="#FFFFFF"/>
    <circle class="star-pt" cx="152" cy="176" r="1.8" fill="#FFFFFF"/>
    <circle class="star-pt" cx="385" cy="40" r="1.7" fill="#FFF3D0"/>
    <circle class="star-pt" cx="585" cy="128" r="1.6" fill="#FFFFFF"/>
  </g>

  <!-- Celestial Layer (Sun + Moon positioned dynamically on arc) -->
  <g id="layerCelestial">
    <g id="sceneSun" transform="translate(430 185)" style="transition:opacity 600ms ease">
      <circle id="sceneSunGlow" class="sun-glow-circle" cx="0" cy="0" r="144" fill="url(#celestialHalo)"/>
      <circle class="svg-sun" cx="0" cy="0" r="96" filter="url(#pencilSoft)"/>
      <circle cx="0" cy="0" r="94" fill="url(#sunHighlight)"/>
    </g>
    <g id="sceneMoon" transform="translate(455 145)" style="opacity:0;transition:opacity 600ms ease">
      <circle cx="0" cy="0" r="118" fill="url(#moonHalo)"/>
      <path class="svg-moon" d="M14 -52 A54 54 0 1 0 54 22 A42 42 0 1 1 14 -52 Z" filter="url(#pencilSoft)"/>
      <circle cx="-24" cy="-6" r="5" fill="#E8D8AE" opacity="0.45"/>
      <circle cx="-14" cy="22" r="3.5" fill="#E8D8AE" opacity="0.4"/>
    </g>
  </g>

  <!-- Drifting Hand-Drawn Clouds -->
  <g id="layerClouds" filter="url(#pencilSoft)">
    <g class="cloud-item">
      <path class="svg-cloud svg-stroke" stroke-width="1.8" stroke-linejoin="round"
        d="M276 206 c-8 0 -13 -5 -13 -11 c0 -6 5 -11 11 -11 c3 -9 12 -15 22 -15 c11 0 21 7 24 17 c6 0 12 4 12 10 c0 6 -5 10 -12 10 Z"/>
    </g>
    <g class="cloud-item">
      <path class="svg-cloud svg-stroke" stroke-width="1.7" stroke-linejoin="round"
        d="M578 134 c-7 0 -12 -4 -12 -10 c0 -5 4 -9 10 -10 c3 -8 10 -13 19 -13 c10 0 18 6 21 15 c5 0 10 4 10 9 c0 5 -4 9 -10 9 Z"/>
    </g>
    <g class="cloud-item">
      <path class="svg-cloud svg-stroke" stroke-width="1.5" stroke-linejoin="round" opacity="0.88"
        d="M174 166 c-6 0 -10 -3 -10 -8 c0 -4 4 -8 9 -8 c2 -6 8 -10 15 -10 c8 0 14 5 16 12 c4 0 8 3 8 7 c0 4 -4 7 -8 7 Z"/>
    </g>
  </g>

  <!-- Ground & Minimal Pencil Sketch Lines -->
  <g id="layerGround">
    <ellipse class="svg-ground" cx="420" cy="462" rx="310" ry="18" opacity="0.65"/>
    <path class="svg-stroke" stroke-width="1.9" stroke-linecap="round" d="M116 456 Q270 452 440 458 T698 455"/>
    <path class="svg-stroke" stroke-width="1.3" stroke-linecap="round" opacity="0.7" d="M150 472 H310 M380 476 H520 M556 470 H672"/>
  </g>

  <!-- Modern Three-Storey Hand-Drawn Architectural Hostel Building -->
  <g id="layerBuilding" stroke-linejoin="round" stroke-linecap="round">
    <!-- Left main facade wall -->
    <polygon class="svg-wall svg-stroke" stroke-width="2.2" points="282,442 282,272 544,182 544,458"/>
    <!-- Right side perspective wall -->
    <polygon class="svg-side svg-stroke" stroke-width="2.2" points="544,182 652,202 652,448 544,458"/>
    <!-- Warm sunlit edge highlight along roofline -->
    <polygon class="svg-edge" points="280,274 544,182 552,188 288,280"/>
    <!-- Thick architectural roof parapet & overhang -->
    <path class="svg-wall svg-stroke" stroke-width="2.6" d="M276,272 L548,176 L658,198 L658,210 L548,192 L276,282 Z"/>
    <!-- Soft inner floor divider sketch lines -->
    <line class="svg-stroke" stroke-width="1.2" opacity="0.55" x1="286" y1="334" x2="540" y2="278"/>
    <line class="svg-stroke" stroke-width="1.2" opacity="0.55" x1="286" y1="388" x2="540" y2="366"/>
    <!-- Pillar vertical accent line -->
    <line class="svg-stroke" stroke-width="1.6" x1="544" y1="184" x2="544" y2="458"/>
    <line class="svg-stroke" stroke-width="1.4" opacity="0.7" x1="472" y1="208" x2="472" y2="452"/>

    <!-- Top Floor Windows (Left facade) -->
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="302,286 334,276 334,316 302,324"/>
      <polygon class="svg-win-glass" points="309,289 331,282 331,314 309,320"/>
      <polygon class="win-lit" id="win-1" points="309,289 331,282 331,314 309,320"/>
      <line class="svg-stroke" stroke-width="1.1" x1="320" y1="285" x2="320" y2="317"/>
      <line class="svg-stroke" stroke-width="1.1" x1="309" y1="304" x2="331" y2="298"/>
    </g>
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="354,268 392,256 392,300 354,310"/>
      <polygon class="svg-win-glass" points="362,271 389,263 389,297 362,305"/>
      <polygon class="win-lit" id="win-2" points="362,271 389,263 389,297 362,305"/>
      <line class="svg-stroke" stroke-width="1.1" x1="375" y1="267" x2="375" y2="301"/>
      <line class="svg-stroke" stroke-width="1.1" x1="362" y1="287" x2="389" y2="279"/>
    </g>
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="414,248 458,233 458,284 414,296"/>
      <polygon class="svg-win-glass" points="423,251 454,241 454,280 423,290"/>
      <polygon class="win-lit" id="win-3" points="423,251 454,241 454,280 423,290"/>
      <line class="svg-stroke" stroke-width="1.1" x1="438" y1="246" x2="438" y2="285"/>
      <line class="svg-stroke" stroke-width="1.1" x1="423" y1="269" x2="454" y2="259"/>
    </g>
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.7" points="484,224 530,208 530,264 484,276"/>
      <polygon class="svg-win-glass" points="494,228 526,217 526,260 494,271"/>
      <polygon class="win-lit" id="win-4" points="494,228 526,217 526,260 494,271"/>
      <line class="svg-stroke" stroke-width="1.1" x1="510" y1="222" x2="510" y2="265"/>
      <line class="svg-stroke" stroke-width="1.1" x1="494" y1="248" x2="526" y2="238"/>
    </g>

    <!-- Middle Floor Windows (Left facade) -->
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="302,340 334,333 334,370 302,375"/>
      <polygon class="svg-win-glass" points="309,342 331,338 331,367 309,371"/>
      <polygon class="win-lit" id="win-5" points="309,342 331,338 331,367 309,371"/>
      <line class="svg-stroke" stroke-width="1.1" x1="320" y1="340" x2="320" y2="369"/>
    </g>
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="354,328 392,319 392,360 354,367"/>
      <polygon class="svg-win-glass" points="362,331 389,325 389,357 362,362"/>
      <polygon class="win-lit" id="win-6" points="362,331 389,325 389,357 362,362"/>
      <line class="svg-stroke" stroke-width="1.1" x1="375" y1="328" x2="375" y2="359"/>
    </g>
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="414,313 458,303 458,350 414,358"/>
      <polygon class="svg-win-glass" points="423,316 454,309 454,347 423,353"/>
      <polygon class="win-lit" id="win-7" points="423,316 454,309 454,347 423,353"/>
      <line class="svg-stroke" stroke-width="1.1" x1="438" y1="312" x2="438" y2="350"/>
    </g>
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.7" points="484,296 530,285 530,338 484,346"/>
      <polygon class="svg-win-glass" points="494,299 526,291 526,334 494,341"/>
      <polygon class="win-lit" id="win-8" points="494,299 526,291 526,334 494,341"/>
      <line class="svg-stroke" stroke-width="1.1" x1="510" y1="295" x2="510" y2="337"/>
    </g>

    <!-- Ground Floor Windows + Main Hostel Entrance -->
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="302,394 334,390 334,432 302,434"/>
      <polygon class="svg-win-glass" points="309,396 331,393 331,430 309,432"/>
      <polygon class="win-lit" id="win-9" points="309,396 331,393 331,430 309,432"/>
    </g>
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="354,388 392,383 392,430 354,432"/>
      <polygon class="svg-win-glass" points="362,390 389,387 389,428 362,430"/>
      <polygon class="win-lit" id="win-10" points="362,390 389,387 389,428 362,430"/>
    </g>
    <!-- Wide Glazed Lobby Entrance -->
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.9" points="484,368 530,362 530,454 484,450"/>
      <polygon class="svg-win-glass" points="493,371 526,367 526,450 493,447"/>
      <polygon class="win-lit" id="win-11" points="493,371 526,367 526,450 493,447"/>
      <line class="svg-stroke" stroke-width="1.4" x1="510" y1="369" x2="510" y2="449"/>
      <line class="svg-stroke" stroke-width="1.1" x1="493" y1="408" x2="526" y2="405"/>
    </g>

    <!-- Right Side Wall Windows -->
    <g>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="578,242 608,248 608,290 578,286"/>
      <polygon class="svg-win-glass" points="582,247 604,251 604,286 582,283"/>
      <polygon class="win-lit" id="win-12" points="582,247 604,251 604,286 582,283"/>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="578,312 608,316 608,358 578,356"/>
      <polygon class="svg-win-glass" points="582,316 604,319 604,354 582,352"/>
      <polygon class="svg-win-frame svg-stroke" stroke-width="1.6" points="578,378 608,380 608,426 578,428"/>
      <polygon class="svg-win-glass" points="582,382 604,383 604,422 582,424"/>
    </g>

    <!-- Doorway Canopy Step -->
    <path class="svg-stroke" stroke-width="1.8" d="M276 442 L544 458 L656 448"/>
  </g>

  <!-- Bushes & Layered Hand-Drawn Trees -->
  <g id="layerTrees" stroke-linecap="round" stroke-linejoin="round">
    <!-- Small Ground Bushes -->
    <path class="svg-tree svg-stroke" stroke-width="1.6" d="M128 455 c0 -11 11 -18 22 -14 c4 -10 18 -13 26 -5 c8 -5 20 1 20 19 Z"/>
    <path class="svg-tree svg-stroke" stroke-width="1.6" d="M242 454 c0 -14 14 -22 28 -16 c7 -12 25 -14 34 -4 c8 -3 18 5 18 20 Z"/>
    <path class="svg-tree svg-stroke" stroke-width="1.6" d="M558 455 c0 -15 15 -22 28 -14 c6 -16 26 -18 36 -5 c9 -4 22 4 22 19 Z"/>

    <!-- Left Leafy Pencil Tree -->
    <g>
      <path class="svg-trunk svg-stroke" stroke-width="1.9" d="M203 456 L206 346 L213 346 L216 456 Z"/>
      <g class="tree-foliage" data-pivot-x="209" data-pivot-y="360">
        <path class="svg-tree" filter="url(#pencilSoft)"
          d="M158 318 c-14 -20 -6 -58 24 -70 c8 -28 48 -32 62 -4 c26 8 34 44 18 70 c-10 22 -30 34 -52 34 c-24 0 -42 -12 -52 -30 Z"/>
        <path class="svg-tree-shade" opacity="0.45"
          d="M210 224 c18 2 30 14 34 28 c18 10 24 42 10 64 c-8 16 -24 28 -44 30 Z"/>
        <path class="svg-stroke" stroke-width="1.5" fill="none"
          d="M209 348 L209 278 M209 322 L182 296 M209 310 L236 286 M209 294 L196 270"/>
      </g>
    </g>

    <!-- Right Taller Pencil Tree -->
    <g>
      <path class="svg-trunk svg-stroke" stroke-width="2" d="M645 456 L649 328 L658 328 L663 456 Z"/>
      <g class="tree-foliage" data-pivot-x="653" data-pivot-y="344">
        <path class="svg-tree" filter="url(#pencilSoft)"
          d="M594 316 c-16 -28 -6 -76 28 -90 c12 -32 58 -36 74 -4 c30 10 38 56 18 88 c-14 24 -36 36 -60 36 c-26 0 -48 -10 -60 -30 Z"/>
        <path class="svg-tree-shade" opacity="0.42"
          d="M654 202 c24 4 36 18 42 36 c22 12 28 50 12 74 c-12 20 -30 30 -54 32 Z"/>
        <path class="svg-stroke" stroke-width="1.6" fill="none"
          d="M653 336 L653 256 M653 308 L624 280 M653 296 L686 268 M653 276 L638 252"/>
      </g>
    </g>
  </g>

  <!-- 4 Articulated Hand-Drawn Animated Birds (perched accurately on branch tips) -->
  <g id="layerBirds">
    {$birdSvg('bird-1', '186', '244')}
    {$birdSvg('bird-2', '224', '228')}
    {$birdSvg('bird-3', '632', '242')}
    {$birdSvg('bird-4', '676', '256')}
  </g>
</svg>
SVG;
    }
}
