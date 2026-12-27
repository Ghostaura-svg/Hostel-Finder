# Hostel Hunt — Hostinger Deployment Guide

This repository contains the complete **Hostel Hunt** product tailored for **Hostinger shared hosting (PHP 8.1+ & MySQL)** and **Flutter (Android / iOS)**:

- `database/` — MySQL schema ([schema.sql](database/schema.sql)) and initial seed data ([seed.sql](database/seed.sql))
- `api/` — Standalone PHP 8+ & MySQL REST API (`https://hostelfinder.makdeveloperspk.com/v1`)
- `admin-web/` — Standalone HTML, CSS, JavaScript, and PHP Admin Dashboard (`https://hfadmin.makdeveloperspk.com`)
- `mobile/` — Flutter mobile app (Seeker, Owner, and Guest modes; zero admin routes)

---

## 1. Create Two Subdomains on Hostinger (hPanel)

1. Open **hPanel → Websites → Manage** (`makdeveloperspk.com`) → **Domains → Subdomains**.
2. Create subdomain **`hostelfinder`** → `hostelfinder.makdeveloperspk.com` (for `api/`).
3. Create subdomain **`hfadmin`** → `hfadmin.makdeveloperspk.com` (for `admin-web/`).
4. Ensure **SSL (HTTPS)** is active on both subdomains under **Security → SSL**.

---

## 2. Create MySQL Database & Import Tables

1. Open **hPanel → Databases → Management** and create a new MySQL database, user, and strong password.
2. Open **phpMyAdmin** for the new database:
   - Import `database/schema.sql` first.
   - Import `database/seed.sql` second.
   - **Important for production:** Replace the seeded admin password hash before public launch.

---

## 3. Deploy the PHP REST API (`hostelfinder.makdeveloperspk.com`)

1. Open **File Manager** → navigate to the document root of `hostelfinder.makdeveloperspk.com`.
2. Delete any default placeholder file, then upload & extract all contents of `api/` (including `.htaccess` and `uploads/.htaccess`).
3. Copy `config/config.example.php` to `config/config.php` and fill in your Hostinger MySQL credentials:
   ```php
   <?php
   return [
       'app_env'        => 'production',
       'app_url'        => 'https://hostelfinder.makdeveloperspk.com',
       'admin_origin'   => 'https://hfadmin.makdeveloperspk.com',
       'cors_origins'   => ['https://hfadmin.makdeveloperspk.com'],
       'token_ttl_days' => 30,
       'db' => [
           'host'     => '127.0.0.1',
           'port'     => 3306,
           'database' => 'uXXXXXXXXX_hostelhunt',
           'username' => 'uXXXXXXXXX_hhuser',
           'password' => 'YOUR_STRONG_PASSWORD',
           'charset'  => 'utf8mb4',
       ],
   ];
   ```
4. Test `https://hostelfinder.makdeveloperspk.com/v1/health` (expected: `{"status":"ok","service":"Hostel Hunt API"}`).
5. *(Optional)* Add an hourly Hostinger cron job running `cron/expire_promotions.php`.

---

## 4. Deploy the Admin Web Dashboard (`hfadmin.makdeveloperspk.com`)

1. Open **File Manager** → navigate to the document root of `hfadmin.makdeveloperspk.com`.
2. Delete any default placeholder file, then upload & extract all contents of `admin-web/` (including `.htaccess`).
3. Copy `config.example.php` to `config.php`:
   ```php
   <?php
   return [
       'api_base_url' => 'https://hostelfinder.makdeveloperspk.com/v1',
       'domain_label' => 'hfadmin.makdeveloperspk.com',
   ];
   ```
4. Open `https://hfadmin.makdeveloperspk.com` and log in.

---

## 5. Build & Release the Flutter Mobile App (`mobile/`)

The default API URL in `mobile/lib/services/api_config.dart` is already set to `https://hostelfinder.makdeveloperspk.com/v1`:

```bash
cd mobile
flutter pub get

# Android APK
flutter build apk --release

# Android Play Store App Bundle (AAB)
flutter build appbundle --release
```
