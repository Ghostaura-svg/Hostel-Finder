-- =============================================================================
-- Hostel Hunt — MySQL Database Schema (Hostinger MySQL 8 / MariaDB Compatible)
-- =============================================================================
-- Charset: utf8mb4_unicode_ci | Engine: InnoDB
-- All monetary amounts stored in PKR as unsigned/signed integers (no decimals).
-- =============================================================================

SET NAMES utf8mb4;
SET time_zone = '+05:00';
SET FOREIGN_KEY_CHECKS = 0;

-- -----------------------------------------------------------------------------
-- 1. users (seekers, owners, admins)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
  id                BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  role              ENUM('seeker','owner','admin') NOT NULL,
  name              VARCHAR(120) NOT NULL,
  email             VARCHAR(190) NULL,
  phone             VARCHAR(30) NULL,
  cnic              VARCHAR(20) NULL,
  password_hash     VARCHAR(255) NOT NULL,
  seeker_type       ENUM('student','working','other') NULL,
  university        VARCHAR(160) NULL,
  course            VARCHAR(160) NULL,
  organization      VARCHAR(160) NULL,
  designation       VARCHAR(160) NULL,
  stay_reason       VARCHAR(255) NULL,
  city_name         VARCHAR(80) NULL,
  primary_hostel    VARCHAR(160) NULL,
  notifications_on  TINYINT(1) NOT NULL DEFAULT 1,
  is_verified       TINYINT(1) NOT NULL DEFAULT 0,
  owner_verification_status ENUM('not_verified','pending','verified','rejected') NOT NULL DEFAULT 'not_verified',
  owner_verification_note VARCHAR(255) NULL,
  owner_verified_at DATETIME NULL,
  is_suspended      TINYINT(1) NOT NULL DEFAULT 0,
  email_verified_at DATETIME NULL,
  created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at        DATETIME NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email),
  UNIQUE KEY uq_users_phone (phone),
  UNIQUE KEY uq_users_cnic (cnic),
  KEY idx_users_role_status (role, is_suspended, deleted_at),
  KEY idx_users_seeker_type (seeker_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 2. auth_tokens (revocable Bearer tokens for mobile & API sessions)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS auth_tokens (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id      BIGINT UNSIGNED NOT NULL,
  token_hash   CHAR(64) NOT NULL,
  device_label VARCHAR(120) NULL,
  expires_at   DATETIME NOT NULL,
  revoked_at   DATETIME NULL,
  last_used_at DATETIME NULL,
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_auth_tokens_hash (token_hash),
  KEY idx_auth_tokens_user (user_id, revoked_at, expires_at),
  CONSTRAINT fk_auth_tokens_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 3. password_resets
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS password_resets (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    BIGINT UNSIGNED NOT NULL,
  code_hash  CHAR(64) NOT NULL,
  token_hash CHAR(64) NULL,
  expires_at DATETIME NOT NULL,
  used_at    DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_password_resets_user (user_id, expires_at),
  KEY idx_password_resets_token (token_hash),
  CONSTRAINT fk_password_resets_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 4. rate_limits (login / signup / apply / report abuse protection)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS rate_limits (
  bucket_key   VARCHAR(190) NOT NULL,
  hits         INT UNSIGNED NOT NULL DEFAULT 1,
  window_start DATETIME NOT NULL,
  PRIMARY KEY (bucket_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 5. cities
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cities (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name       VARCHAR(80) NOT NULL,
  is_active  TINYINT(1) NOT NULL DEFAULT 1,
  sort_order INT NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_cities_name (name),
  KEY idx_cities_active_sort (is_active, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 6. hostels (listings)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS hostels (
  id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  owner_id         BIGINT UNSIGNED NOT NULL,
  city_id          BIGINT UNSIGNED NOT NULL,
  name             VARCHAR(160) NOT NULL,
  area             VARCHAR(140) NOT NULL,
  address          VARCHAR(255) NOT NULL DEFAULT '',
  distance_label   VARCHAR(100) NOT NULL DEFAULT '1.2 km from city centre',
  description      TEXT NOT NULL,
  price_per_month  INT UNSIGNED NOT NULL,
  room_type        ENUM('single','double','triple','dorm') NOT NULL DEFAULT 'double',
  gender           ENUM('boys','girls') NOT NULL DEFAULT 'boys',
  total_beds       INT UNSIGNED NOT NULL DEFAULT 20,
  available_beds   INT UNSIGNED NOT NULL DEFAULT 5,
  status           ENUM('pending','approved','paused','rejected') NOT NULL DEFAULT 'pending',
  rejection_reason VARCHAR(255) NULL,
  is_verified      TINYINT(1) NOT NULL DEFAULT 0,
  promoted_until   DATETIME NULL,
  views_count      INT UNSIGNED NOT NULL DEFAULT 0,
  call_clicks      INT UNSIGNED NOT NULL DEFAULT 0,
  contact_clicks   INT UNSIGNED NOT NULL DEFAULT 0,
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at       DATETIME NULL,
  PRIMARY KEY (id),
  KEY idx_hostels_status_city (status, city_id),
  KEY idx_hostels_price (price_per_month),
  KEY idx_hostels_gender_status (gender, status),
  KEY idx_hostels_owner (owner_id, status),
  KEY idx_hostels_promoted (promoted_until),
  CONSTRAINT fk_hostels_owner FOREIGN KEY (owner_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT fk_hostels_city  FOREIGN KEY (city_id)  REFERENCES cities (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 7. hostel_images
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS hostel_images (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  hostel_id  BIGINT UNSIGNED NOT NULL,
  path       VARCHAR(255) NOT NULL,
  sort_order INT NOT NULL DEFAULT 0,
  is_cover   TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_hostel_images_hostel (hostel_id, sort_order),
  CONSTRAINT fk_hostel_images_hostel FOREIGN KEY (hostel_id) REFERENCES hostels (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 8. facilities & hostel_facilities
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS facilities (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name       VARCHAR(80) NOT NULL,
  icon       VARCHAR(50) NOT NULL DEFAULT 'wifi',
  sort_order INT NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_facilities_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS hostel_facilities (
  hostel_id   BIGINT UNSIGNED NOT NULL,
  facility_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (hostel_id, facility_id),
  CONSTRAINT fk_hf_hostel   FOREIGN KEY (hostel_id)   REFERENCES hostels (id)    ON DELETE CASCADE,
  CONSTRAINT fk_hf_facility FOREIGN KEY (facility_id) REFERENCES facilities (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 9. applications
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS applications (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  reference     VARCHAR(32) NOT NULL,
  seeker_id     BIGINT UNSIGNED NOT NULL,
  hostel_id     BIGINT UNSIGNED NOT NULL,
  accommodation_type ENUM('single','shared') NULL,
  applicant_name VARCHAR(120) NOT NULL,
  applicant_phone VARCHAR(30) NOT NULL,
  seeker_type   ENUM('student','working','other') NOT NULL,
  university    VARCHAR(160) NULL,
  course        VARCHAR(160) NULL,
  organization  VARCHAR(160) NULL,
  designation   VARCHAR(160) NULL,
  stay_reason   VARCHAR(255) NULL,
  move_in_month VARCHAR(32) NOT NULL,
  message       TEXT NULL,
  status        ENUM('pending','accepted','placed','rejected','withdrawn') NOT NULL DEFAULT 'pending',
  decided_at    DATETIME NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_applications_ref (reference),
  KEY idx_applications_seeker (seeker_id, status),
  KEY idx_applications_hostel (hostel_id, status),
  CONSTRAINT fk_applications_seeker FOREIGN KEY (seeker_id) REFERENCES users (id)   ON DELETE CASCADE,
  CONSTRAINT fk_applications_hostel FOREIGN KEY (hostel_id) REFERENCES hostels (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 10. saved_hostels
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS saved_hostels (
  seeker_id  BIGINT UNSIGNED NOT NULL,
  hostel_id  BIGINT UNSIGNED NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (seeker_id, hostel_id),
  CONSTRAINT fk_saved_seeker FOREIGN KEY (seeker_id) REFERENCES users (id)   ON DELETE CASCADE,
  CONSTRAINT fk_saved_hostel FOREIGN KEY (hostel_id) REFERENCES hostels (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 11. reviews
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS reviews (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  seeker_id   BIGINT UNSIGNED NOT NULL,
  hostel_id   BIGINT UNSIGNED NOT NULL,
  rating      TINYINT UNSIGNED NOT NULL,
  comment     TEXT NOT NULL,
  stay_meta   VARCHAR(100) NULL DEFAULT 'Resident',
  status      ENUM('published','reported','hidden') NOT NULL DEFAULT 'published',
  is_hidden   TINYINT(1) NOT NULL DEFAULT 0,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_reviews_seeker_hostel (seeker_id, hostel_id),
  KEY idx_reviews_hostel_vis (hostel_id, is_hidden, status),
  CONSTRAINT fk_reviews_seeker FOREIGN KEY (seeker_id) REFERENCES users (id)   ON DELETE CASCADE,
  CONSTRAINT fk_reviews_hostel FOREIGN KEY (hostel_id) REFERENCES hostels (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 12. reports
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS reports (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  reporter_id  BIGINT UNSIGNED NULL,
  hostel_id    BIGINT UNSIGNED NOT NULL,
  reason       ENUM('fake_listing','wrong_information','other') NOT NULL DEFAULT 'wrong_information',
  reason_label VARCHAR(80) NOT NULL DEFAULT 'Wrong information',
  detail       TEXT NOT NULL,
  status       ENUM('open','resolved','dismissed','listing_removed') NOT NULL DEFAULT 'open',
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_reports_status (status, created_at),
  KEY idx_reports_hostel (hostel_id),
  CONSTRAINT fk_reports_reporter FOREIGN KEY (reporter_id) REFERENCES users (id)   ON DELETE SET NULL,
  CONSTRAINT fk_reports_hostel   FOREIGN KEY (hostel_id)   REFERENCES hostels (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 13. payments
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS payments (
  id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  reference      VARCHAR(32) NOT NULL,
  payer_id       BIGINT UNSIGNED NOT NULL,
  type           ENUM('commission','verification','promotion') NOT NULL,
  hostel_id      BIGINT UNSIGNED NULL,
  application_id BIGINT UNSIGNED NULL,
  detail         VARCHAR(255) NOT NULL DEFAULT '',
  amount         INT UNSIGNED NOT NULL,
  status         ENUM('due','paid','waived') NOT NULL DEFAULT 'due',
  due_date       DATE NULL,
  paid_at        DATETIME NULL,
  method         VARCHAR(60) NULL,
  note           VARCHAR(255) NULL,
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_payments_ref (reference),
  KEY idx_payments_payer (payer_id, status),
  KEY idx_payments_type_status (type, status),
  KEY idx_payments_app (application_id),
  CONSTRAINT fk_payments_payer  FOREIGN KEY (payer_id)       REFERENCES users (id)        ON DELETE CASCADE,
  CONSTRAINT fk_payments_hostel FOREIGN KEY (hostel_id)      REFERENCES hostels (id)      ON DELETE SET NULL,
  CONSTRAINT fk_payments_app    FOREIGN KEY (application_id) REFERENCES applications (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 14. verification_requests
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS verification_requests (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  hostel_id   BIGINT UNSIGNED NOT NULL,
  owner_id    BIGINT UNSIGNED NOT NULL,
  payment_id  BIGINT UNSIGNED NULL,
  docs_note   VARCHAR(255) NOT NULL DEFAULT 'CNIC + ownership proof',
  status      ENUM('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  reviewed_by BIGINT UNSIGNED NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_verif_status (status, created_at),
  CONSTRAINT fk_verif_hostel   FOREIGN KEY (hostel_id)   REFERENCES hostels (id)  ON DELETE CASCADE,
  CONSTRAINT fk_verif_owner    FOREIGN KEY (owner_id)    REFERENCES users (id)    ON DELETE CASCADE,
  CONSTRAINT fk_verif_payment  FOREIGN KEY (payment_id)  REFERENCES payments (id) ON DELETE SET NULL,
  CONSTRAINT fk_verif_reviewer FOREIGN KEY (reviewed_by) REFERENCES users (id)    ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 15. promotions
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS promotions (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  hostel_id  BIGINT UNSIGNED NOT NULL,
  payment_id BIGINT UNSIGNED NULL,
  plan_label VARCHAR(100) NOT NULL DEFAULT 'Featured — 7 days',
  starts_at  DATETIME NOT NULL,
  ends_at    DATETIME NOT NULL,
  status     ENUM('active','paused','expired','cancelled') NOT NULL DEFAULT 'active',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_promotions_hostel_status (hostel_id, status, ends_at),
  CONSTRAINT fk_promotions_hostel  FOREIGN KEY (hostel_id)  REFERENCES hostels (id)  ON DELETE CASCADE,
  CONSTRAINT fk_promotions_payment FOREIGN KEY (payment_id) REFERENCES payments (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 16. notifications
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notifications (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    BIGINT UNSIGNED NOT NULL,
  type       VARCHAR(60) NOT NULL,
  title      VARCHAR(160) NOT NULL,
  body       TEXT NOT NULL,
  data       JSON NULL,
  read_at    DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_notifications_user (user_id, read_at, created_at),
  CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 17. settings
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS settings (
  `key`      VARCHAR(80) NOT NULL,
  `value`    TEXT NOT NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 18. audit_logs
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS audit_logs (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  admin_id    BIGINT UNSIGNED NULL,
  icon        VARCHAR(32) NOT NULL DEFAULT 'file',
  action      VARCHAR(80) NOT NULL,
  entity_type VARCHAR(60) NOT NULL,
  entity_id   BIGINT UNSIGNED NULL,
  summary     VARCHAR(255) NOT NULL,
  detail      JSON NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_audit_created (created_at),
  CONSTRAINT fk_audit_admin FOREIGN KEY (admin_id) REFERENCES users (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 19. messages (real-time synced Seeker <-> Owner in-app messaging)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS messages (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  hostel_id  BIGINT UNSIGNED NOT NULL,
  seeker_id  BIGINT UNSIGNED NOT NULL,
  owner_id   BIGINT UNSIGNED NOT NULL,
  sender_id  BIGINT UNSIGNED NOT NULL,
  body       TEXT NOT NULL,
  read_at    DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_messages_thread (hostel_id, seeker_id, owner_id, created_at),
  KEY idx_messages_seeker (seeker_id, created_at),
  KEY idx_messages_owner (owner_id, created_at),
  CONSTRAINT fk_messages_hostel FOREIGN KEY (hostel_id) REFERENCES hostels (id) ON DELETE CASCADE,
  CONSTRAINT fk_messages_seeker FOREIGN KEY (seeker_id) REFERENCES users (id)   ON DELETE CASCADE,
  CONSTRAINT fk_messages_owner  FOREIGN KEY (owner_id)  REFERENCES users (id)   ON DELETE CASCADE,
  CONSTRAINT fk_messages_sender FOREIGN KEY (sender_id) REFERENCES users (id)   ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 20. support_tickets (Help & Support submissions synced with Admin Dashboard)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS support_tickets (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    BIGINT UNSIGNED NOT NULL,
  subject    VARCHAR(160) NOT NULL,
  message    TEXT NOT NULL,
  status     ENUM('open','resolved') NOT NULL DEFAULT 'open',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_support_status (status, created_at),
  CONSTRAINT fk_support_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 21. hostel_contact_events (tracks every seeker Call / SMS / Chat click)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS hostel_contact_events (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  hostel_id  BIGINT UNSIGNED NOT NULL,
  user_id    BIGINT UNSIGNED NULL,
  channel    ENUM('call','sms','chat') NOT NULL DEFAULT 'call',
  source     ENUM('app','web') NOT NULL DEFAULT 'app',
  ip_address VARCHAR(45) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_contact_hostel_date (hostel_id, created_at),
  KEY idx_contact_channel (channel, created_at),
  CONSTRAINT fk_contact_hostel FOREIGN KEY (hostel_id) REFERENCES hostels (id) ON DELETE CASCADE,
  CONSTRAINT fk_contact_user   FOREIGN KEY (user_id)   REFERENCES users (id)   ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 22. email_otps (secure registration email OTP verification)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS email_otps (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  email        VARCHAR(190) NOT NULL,
  purpose      ENUM('owner_register','email_verify') NOT NULL DEFAULT 'owner_register',
  code_hash    CHAR(64) NOT NULL,
  payload_json MEDIUMTEXT NULL,
  attempts     TINYINT UNSIGNED NOT NULL DEFAULT 0,
  resend_count TINYINT UNSIGNED NOT NULL DEFAULT 0,
  last_sent_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at   DATETIME NOT NULL,
  used_at      DATETIME NULL,
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_email_otps_lookup (email, purpose, used_at, expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 23. hostel_room_configs (independent single & shared accommodation per hostel)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS hostel_room_configs (
  id                 BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  hostel_id          BIGINT UNSIGNED NOT NULL,
  accommodation_type ENUM('single','shared') NOT NULL,
  total_rooms        INT UNSIGNED NOT NULL DEFAULT 0,
  available_rooms    INT UNSIGNED NOT NULL DEFAULT 0,
  total_beds         INT UNSIGNED NOT NULL DEFAULT 0,
  available_beds     INT UNSIGNED NOT NULL DEFAULT 0,
  beds_per_room      INT UNSIGNED NULL,
  monthly_rent       INT UNSIGNED NOT NULL,
  facilities_json    JSON NULL,
  created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_hostel_accom_type (hostel_id, accommodation_type),
  KEY idx_hrc_type_rent (accommodation_type, monthly_rent),
  CONSTRAINT fk_hrc_hostel FOREIGN KEY (hostel_id) REFERENCES hostels (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;
