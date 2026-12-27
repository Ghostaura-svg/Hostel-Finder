-- =============================================================================
-- Hostel Hunt — Seed Data (Development / Staging Bootstrap for Hostinger MySQL)
-- =============================================================================
-- IMPORTANT: Replace dev/staging passwords before public production launch!
-- Password hashes below are PHP password_verify() compatible bcrypt ($2y$10$).
-- =============================================================================

SET NAMES utf8mb4;
SET time_zone = '+05:00';

-- -----------------------------------------------------------------------------
-- Cities (5 launch cities)
-- -----------------------------------------------------------------------------
INSERT INTO cities (id, name, is_active, sort_order) VALUES
  (1, 'Islamabad',  1, 1),
  (2, 'Lahore',     1, 2),
  (3, 'Multan',     1, 3),
  (4, 'Karachi',    1, 4),
  (5, 'Faisalabad', 1, 5)
ON DUPLICATE KEY UPDATE is_active = VALUES(is_active), sort_order = VALUES(sort_order);

-- -----------------------------------------------------------------------------
-- Facilities (exact 10 facilities matching the mobile app icon grid)
-- -----------------------------------------------------------------------------
INSERT INTO facilities (id, name, icon, sort_order) VALUES
  (1,  'Wi-Fi',         'wifi',          1),
  (2,  'Meals',         'meals',         2),
  (3,  'Laundry',       'laundry',       3),
  (4,  'CCTV',          'cctv',          4),
  (5,  'Study Room',    'study_room',    5),
  (6,  'Generator',     'generator',     6),
  (7,  'AC Rooms',      'ac_rooms',      7),
  (8,  'Attached Bath', 'attached_bath', 8),
  (9,  'Parking',       'parking',       9),
  (10, 'Warden',        'warden',       10)
ON DUPLICATE KEY UPDATE icon = VALUES(icon), sort_order = VALUES(sort_order);

-- -----------------------------------------------------------------------------
-- Platform settings (configurable from Admin Dashboard — never hard-coded)
-- -----------------------------------------------------------------------------
INSERT INTO settings (`key`, `value`) VALUES
  ('commission_fee',        '3000'),
  ('verification_price',    '2500'),
  ('promotion_price',       '1500'),
  ('promotion_days',        '7'),
  ('promotion_price_30d',   '4500'),
  ('promotion_days_30d',    '30'),
  ('auto_approve_listings', '0'),
  ('maintenance_mode',      '0'),
  ('banner_message',        '')
ON DUPLICATE KEY UPDATE `value` = VALUES(`value`);

-- -----------------------------------------------------------------------------
-- Users
-- Admin:  admin@hostelhunt.pk
-- Owner:  owner@hostelhunt.pk
-- Seeker: student@hostelhunt.pk
-- -----------------------------------------------------------------------------
INSERT INTO users (id, role, name, email, phone, password_hash, seeker_type, university, course, organization, designation, stay_reason, city_name, primary_hostel, is_verified, is_suspended, email_verified_at, created_at) VALUES
  (1,  'admin',  'Mehroz Ali Khan',     'admin@hostelhunt.pk',     '03000000001', '$2y$10$iUZQfAqKTfMp0VzXruBYe.wo/TpgKceifYyTV2q8ugiczc71BMrTm', NULL,      NULL, NULL, NULL, NULL, NULL, 'Islamabad', NULL, 1, 0, NOW(), '2026-08-01 09:00:00'),

  -- Owners
  (2,  'owner',  'Ch. Muhammad Aslam',  'owner@hostelhunt.pk',     '03007654321', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Islamabad', 'Margalla Student Lodge', 1, 0, NOW(), '2026-08-10 10:00:00'),
  (3,  'owner',  'Mrs. Shazia Tariq',   'shazia@hostelhunt.pk',    '03015550102', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Islamabad', 'Capital Residency',      1, 0, NOW(), '2026-08-14 10:00:00'),
  (4,  'owner',  'Malik Naveed Ahmad',  'naveed@hostelhunt.pk',    '03215550103', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Lahore',    'Canal View Residency',   1, 0, NOW(), '2026-09-02 10:00:00'),
  (5,  'owner',  'Mrs. Farah Iqbal',    'farah@hostelhunt.pk',     '03225550104', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Lahore',    'Liberty Student House',  0, 0, NOW(), '2026-09-10 10:00:00'),
  (6,  'owner',  'Rana Khalid Mehmood', 'khalid@hostelhunt.pk',    '03335550105', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Multan',    'Chenab Boys Hostel',     1, 0, NOW(), '2026-09-15 10:00:00'),
  (7,  'owner',  'Ch. Allah Ditta',     'allahditta@hostelhunt.pk','03345550106', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Multan',    'Cantt Lodge Multan',     1, 0, NOW(), '2026-10-01 10:00:00'),
  (8,  'owner',  'Mrs. Ayesha Siddiqui','ayesha@hostelhunt.pk',    '03455550107', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Karachi',   'Clifton Student Suites', 1, 0, NOW(), '2026-10-05 10:00:00'),
  (9,  'owner',  'Syed Imran Ali',      'imran@hostelhunt.pk',     '03465550108', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Karachi',   'Gulshan Campus Hostel',  0, 0, NOW(), '2026-10-12 10:00:00'),
  (10, 'owner',  'Haji Muhammad Ramzan','ramzan@hostelhunt.pk',    '03015550109', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Faisalabad','Lyallpur Lodge',         1, 0, NOW(), '2026-10-20 10:00:00'),
  (11, 'owner',  'Mrs. Nasreen Akhtar', 'nasreen@hostelhunt.pk',   '03025550110', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', NULL,      NULL, NULL, NULL, NULL, NULL, 'Faisalabad','Madina Town Residency',  1, 0, NOW(), '2026-11-01 10:00:00'),

  -- Seekers (students, working people, other seekers)
  (12, 'seeker', 'Ahmed Raza',          'student@hostelhunt.pk',   '03001234567', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'student', 'COMSATS University Islamabad', 'BS Software Engineering, 3rd semester', NULL, NULL, NULL, 'Islamabad', NULL, 0, 0, NOW(), '2026-09-12 11:00:00'),
  (13, 'seeker', 'Bilal Hussain',       'bilal.h@example.com',     '03025550136', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'student', 'International Islamic University', 'BBA, 1st semester', NULL, NULL, NULL, 'Islamabad', NULL, 0, 0, NOW(), '2026-10-03 11:00:00'),
  (14, 'seeker', 'Hamza Sheikh',        'hamza.s@example.com',     '03345550191', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'working', NULL, NULL, 'Shifa International Hospital', 'Medical technician', NULL, 'Islamabad', NULL, 0, 0, NOW(), '2026-11-04 11:00:00'),
  (15, 'seeker', 'Imran Ali',           'imran.a@example.com',     '03035550121', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'other',   NULL, NULL, NULL, NULL, 'In Islamabad for a 2-month computer training course', 'Islamabad', NULL, 0, 0, NOW(), '2026-12-01 11:00:00'),
  (16, 'seeker', 'Usman Ghani',         'usman.g@example.com',     '03115550174', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'student', 'NUML Islamabad', 'MS English, 2nd semester', NULL, NULL, NULL, 'Islamabad', NULL, 0, 0, NOW(), '2026-10-18 11:00:00'),
  (17, 'seeker', 'Maryam Fatima',       'maryam.f@example.com',    '03225550187', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'student', 'University of the Punjab', 'BS Computer Science', NULL, NULL, NULL, 'Lahore', NULL, 0, 0, NOW(), '2026-10-22 11:00:00'),
  (18, 'seeker', 'Sana Iqbal',          'sana.i@example.com',      '03235550149', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'working', NULL, NULL, 'City Hospital, Lahore', 'Nursing staff', NULL, 'Lahore', NULL, 0, 0, NOW(), '2026-11-10 11:00:00'),
  (19, 'seeker', 'Fatima Zahra',        'fatima.z@example.com',    '03125550167', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'other',   NULL, NULL, NULL, NULL, 'Preparing for CSS exam — needs a quiet room', 'Faisalabad', NULL, 0, 0, NOW(), '2026-11-15 11:00:00'),
  (20, 'seeker', 'Ali Hamza',           'ali.hamza@example.com',   '03015550142', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'student', 'COMSATS University Islamabad', 'BS Data Science', NULL, NULL, NULL, 'Islamabad', NULL, 0, 0, NOW(), '2026-09-05 11:00:00'),
  (21, 'seeker', 'Usama Khalid',        'usama.k@example.com',     '03005550128', '$2y$10$6oWrvfEMEFKc9mtfx9qJAeLtVOnVt.K3Jpez5H0u1VTyskCwnOJ.2', 'student', 'GC University Faisalabad', 'BS Economics', NULL, NULL, NULL, 'Faisalabad', NULL, 0, 1, NOW(), '2026-11-20 11:00:00')
ON DUPLICATE KEY UPDATE name = VALUES(name);

-- -----------------------------------------------------------------------------
-- Hostels (10 live listings matching app + 2 extra owner listings: pending & paused)
-- -----------------------------------------------------------------------------
INSERT INTO hostels (id, owner_id, city_id, name, area, address, distance_label, description, price_per_month, room_type, gender, total_beds, available_beds, status, is_verified, promoted_until, views_count, created_at) VALUES
  (1,  2,  1, 'Margalla Student Lodge', 'G-11 Markaz',      'Street 14, G-11 Markaz, Islamabad',          '1.2 km from city centre', 'A quiet, well-managed lodge in the heart of G-11, a short walk from the markaz and metro station. Rooms are cleaned daily, home-style meals are served three times a day, and a dedicated study room stays open till midnight.', 18000, 'double', 'boys',  40, 4,  'approved', 1, DATE_ADD(NOW(), INTERVAL 5 DAY), 842, '2026-12-02 09:00:00'),
  (2,  3,  1, 'Capital Residency',      'F-10',             'Street 8, F-10/3, Islamabad',                '2.0 km from city centre', 'Single rooms with attached baths in a secure, warden-supervised building in F-10. Popular with residents who want privacy, reliable Wi-Fi and a calm environment close to F-10 Markaz.', 22000, 'single', 'girls', 30, 2,  'approved', 1, DATE_ADD(NOW(), INTERVAL 11 DAY), 610, '2026-11-28 09:00:00'),
  (3,  4,  2, 'Canal View Residency',   'Johar Town',       'Block G, Canal Road, Johar Town, Lahore',    '0.8 km from city centre', 'Right on Canal Road in Johar Town, this hostel is well placed for nearby universities and workplaces. Spacious shared rooms, a big common hall with TV, and mess food that residents rate well.', 16000, 'double', 'boys',  48, 6,  'approved', 1, NULL, 920, '2026-11-20 09:00:00'),
  (4,  5,  2, 'Liberty Student House',  'Gulberg III',      'Main Boulevard, Gulberg III, Lahore',        '1.5 km from city centre', 'A small, homely girls hostel near Liberty Market with two- and three-bed rooms. The warden lives on site, entry is biometric, and the rooftop is a favourite evening spot.', 20000, 'double', 'girls', 28, 3,  'approved', 0, NULL, 540, '2026-11-15 09:00:00'),
  (5,  6,  3, 'Chenab Boys Hostel',     'Bosan Road',       'Near BZU Gate, Bosan Road, Multan',          '1.0 km from city centre', 'Affordable dormitory-style living on Bosan Road, with easy transport nearby. Clean beds, lockers for every resident, and a mess that serves fresh roti with every meal.', 12000, 'dorm',   'boys',  60, 9,  'approved', 1, NULL, 720, '2026-11-10 09:00:00'),
  (6,  7,  3, 'Cantt Lodge Multan',     'Multan Cantt',     'Sher Shah Road, Multan Cantt',               '2.4 km from city centre', 'A disciplined, secure hostel in the Cantt area with a large courtyard and study hall. Ideal for residents who prefer a quiet routine and early lights-out.', 14000, 'double', 'boys',  36, 5,  'approved', 1, NULL, 480, '2026-11-05 09:00:00'),
  (7,  8,  4, 'Clifton Student Suites', 'Clifton Block 5',  'Block 5, Clifton, Karachi',                  '1.8 km from city centre', 'Premium single suites near the Clifton seafront with AC, attached baths and a café-style common room. Security and housekeeping are round the clock.', 24000, 'single', 'girls', 24, 2,  'approved', 1, NULL, 980, '2026-11-02 09:00:00'),
  (8,  9,  4, 'Gulshan Campus Hostel',  'Gulshan-e-Iqbal',  'Block 13-D, Gulshan-e-Iqbal, Karachi',       '0.6 km from city centre', 'On a main road in Gulshan-e-Iqbal, with transport and markets nearby. Shared rooms, a busy mess, and a games room with table tennis.', 17000, 'double', 'boys',  44, 7,  'approved', 0, NULL, 640, '2026-10-27 09:00:00'),
  (9,  10, 5, 'Lyallpur Lodge',         'D Ground',         'People Colony 1, D Ground, Faisalabad',      '1.1 km from city centre', 'A friendly, budget-friendly lodge at D Ground with three-bed rooms and a well-kept study room. The owner lives nearby and resolves issues the same day.', 11000, 'double', 'boys',  36, 6,  'approved', 1, NULL, 560, '2026-10-21 09:00:00'),
  (10, 11, 5, 'Madina Town Residency',  'Madina Town',      'Susan Road, Madina Town, Faisalabad',        '1.6 km from city centre', 'A safe, warden-run girls hostel in Madina Town with dormitory rooms, home-cooked meals and strict visitor rules for safety.', 13000, 'dorm',   'girls', 32, 8,  'approved', 1, NULL, 490, '2026-10-18 09:00:00'),
  (11, 2,  1, 'Margalla Annexe',        'G-11/2',           'Street 4, G-11/2, Islamabad',                '1.4 km from city centre', 'Newly renovated annexe with three-bed rooms, a common hall and home-style meals, five minutes from the main lodge.', 15000, 'double', 'boys',  24, 12, 'pending',  0, NULL, 0,   '2026-12-18 09:00:00'),
  (12, 2,  1, 'Student Nest G-13',      'G-13/1',           'Street 21, G-13/1, Islamabad',               '2.1 km from city centre', 'Budget dormitory beds near the G-13 markaz with lockers, mess facility and a study corner on every floor.', 13000, 'dorm',   'boys',  30, 0,  'paused',   0, NULL, 406, '2026-11-08 09:00:00'),
  (13, 5,  2, 'Lahore Campus Residence','Township',         'Sector B-1, Township, Lahore',               '1.9 km from city centre', 'Clean twin-sharing girls hostel in Township close to universities with meals, Wi-Fi, CCTV and resident warden.', 10000, 'double', 'girls', 40, 20, 'pending',  0, NULL, 0,   '2026-12-18 14:00:00')
ON DUPLICATE KEY UPDATE name = VALUES(name);

-- -----------------------------------------------------------------------------
-- Hostel Images (real hostel photos packaged in api/uploads/hostels/)
-- -----------------------------------------------------------------------------
INSERT INTO hostel_images (hostel_id, path, sort_order, is_cover) VALUES
  (1,  'uploads/hostels/hostel_01.jpg', 0, 1), (1,  'uploads/hostels/hostel_09.jpg', 1, 0), (1,  'uploads/hostels/hostel_06.jpg', 2, 0),
  (2,  'uploads/hostels/hostel_02.jpg', 0, 1), (2,  'uploads/hostels/hostel_10.jpg', 1, 0), (2,  'uploads/hostels/hostel_12.jpg', 2, 0),
  (3,  'uploads/hostels/hostel_03.jpg', 0, 1), (3,  'uploads/hostels/hostel_09.jpg', 1, 0), (3,  'uploads/hostels/hostel_04.jpg', 2, 0),
  (4,  'uploads/hostels/hostel_08.jpg', 0, 1), (4,  'uploads/hostels/hostel_02.jpg', 1, 0), (4,  'uploads/hostels/hostel_11.jpg', 2, 0),
  (5,  'uploads/hostels/hostel_04.jpg', 0, 1), (5,  'uploads/hostels/hostel_05.jpg', 1, 0), (5,  'uploads/hostels/hostel_01.jpg', 2, 0),
  (6,  'uploads/hostels/hostel_05.jpg', 0, 1), (6,  'uploads/hostels/hostel_03.jpg', 1, 0), (6,  'uploads/hostels/hostel_10.jpg', 2, 0),
  (7,  'uploads/hostels/hostel_06.jpg', 0, 1), (7,  'uploads/hostels/hostel_12.jpg', 1, 0), (7,  'uploads/hostels/hostel_09.jpg', 2, 0),
  (8,  'uploads/hostels/hostel_07.jpg', 0, 1), (8,  'uploads/hostels/hostel_01.jpg', 1, 0), (8,  'uploads/hostels/hostel_05.jpg', 2, 0),
  (9,  'uploads/hostels/hostel_10.jpg', 0, 1), (9,  'uploads/hostels/hostel_03.jpg', 1, 0), (9,  'uploads/hostels/hostel_08.jpg', 2, 0),
  (10, 'uploads/hostels/hostel_12.jpg', 0, 1), (10, 'uploads/hostels/hostel_08.jpg', 1, 0), (10, 'uploads/hostels/hostel_04.jpg', 2, 0),
  (11, 'uploads/hostels/hostel_09.jpg', 0, 1),
  (12, 'uploads/hostels/hostel_05.jpg', 0, 1),
  (13, 'uploads/hostels/hostel_11.jpg', 0, 1);

-- -----------------------------------------------------------------------------
-- Hostel Facilities
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO hostel_facilities (hostel_id, facility_id) VALUES
  (1,1),(1,2),(1,3),(1,4),(1,5),(1,6),
  (2,1),(2,2),(2,4),(2,8),(2,7),(2,10),
  (3,1),(3,2),(3,3),(3,4),(3,9),(3,6),
  (4,1),(4,3),(4,4),(4,5),(4,10),
  (5,1),(5,2),(5,3),(5,4),(5,6),
  (6,1),(6,2),(6,4),(6,9),(6,5),
  (7,1),(7,2),(7,3),(7,4),(7,7),(7,8),
  (8,1),(8,2),(8,3),(8,6),(8,9),
  (9,1),(9,2),(9,3),(9,4),(9,5),
  (10,1),(10,2),(10,4),(10,10),(10,3),
  (11,1),(11,2),(11,4),(11,6),
  (12,1),(12,2),(12,3),(12,4),
  (13,1),(13,2),(13,4),(13,10);

-- -----------------------------------------------------------------------------
-- Saved Hostels (for Ahmed Raza)
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO saved_hostels (seeker_id, hostel_id) VALUES (12, 1), (12, 3);

-- -----------------------------------------------------------------------------
-- Applications
-- -----------------------------------------------------------------------------
INSERT INTO applications (id, reference, seeker_id, hostel_id, applicant_name, applicant_phone, seeker_type, university, course, organization, designation, stay_reason, move_in_month, status, decided_at, created_at) VALUES
  (101, 'HH-2027-001', 12, 1, 'Ahmed Raza',    '03001234567', 'student', 'COMSATS University Islamabad',     'BS Software Engineering, 3rd semester', NULL, NULL, NULL, 'February 2027', 'pending',  NULL,                 '2026-12-19 08:30:00'),
  (102, 'HH-2027-002', 13, 1, 'Bilal Hussain', '03025550136', 'student', 'International Islamic University', 'BBA, 1st semester',                     NULL, NULL, NULL, 'March 2027',    'pending',  NULL,                 '2026-12-18 14:20:00'),
  (103, 'HH-2027-003', 14, 1, 'Hamza Sheikh',  '03345550191', 'working', NULL, NULL, 'Shifa International Hospital', 'Medical technician',              NULL, 'February 2027', 'pending',  NULL,                 '2026-12-17 11:10:00'),
  (104, 'HH-2027-004', 15, 1, 'Imran Ali',     '03035550121', 'other',   NULL, NULL, NULL, NULL, 'In Islamabad for a 2-month computer training course',      'March 2027',    'pending',  NULL,                 '2026-12-16 16:40:00'),
  (105, 'HH-2027-005', 16, 1, 'Usman Ghani',   '03115550174', 'student', 'NUML Islamabad',                   'MS English, 2nd semester',              NULL, NULL, NULL, 'January 2027',  'accepted', '2026-12-14 10:00:00','2026-12-12 09:00:00'),
  (106, 'HH-2027-006', 20, 1, 'Ali Hamza',     '03015550142', 'student', 'COMSATS University Islamabad',     'BS Data Science',                       NULL, NULL, NULL, 'January 2027',  'placed',   '2026-12-10 12:00:00','2026-12-08 09:00:00'),
  (107, 'HH-2027-007', 17, 2, 'Maryam Fatima', '03225550187', 'student', 'University of the Punjab',         'BS Computer Science',                   NULL, NULL, NULL, 'January 2027',  'accepted', '2026-12-14 15:00:00','2026-12-13 10:00:00'),
  (108, 'HH-2027-008', 18, 4, 'Sana Iqbal',    '03235550149', 'working', NULL, NULL, 'City Hospital, Lahore',        'Nursing staff',                   NULL, 'January 2027',  'pending',  NULL,                 '2026-12-18 17:00:00'),
  (109, 'HH-2027-009', 19, 10,'Fatima Zahra',  '03125550167', 'other',   NULL, NULL, NULL, NULL, 'Preparing for CSS exam — needs a quiet room',              'January 2027',  'placed',   '2026-12-11 11:00:00','2026-12-09 10:00:00')
ON DUPLICATE KEY UPDATE status = VALUES(status);

-- -----------------------------------------------------------------------------
-- Payments
-- -----------------------------------------------------------------------------
INSERT INTO payments (id, reference, payer_id, type, hostel_id, application_id, detail, amount, status, due_date, paid_at, method, created_at) VALUES
  (1, 'PAY-1042', 3,  'verification', 2,  NULL, 'Capital Residency badge',           2500, 'paid', '2026-12-16', '2026-12-16 14:00:00', 'Bank transfer', '2026-12-16 11:00:00'),
  (2, 'PAY-1041', 2,  'promotion',    1,  NULL, 'Margalla Student Lodge — 7 days',   1500, 'paid', '2026-12-15', '2026-12-15 16:00:00', 'JazzCash',      '2026-12-15 10:00:00'),
  (3, 'PAY-1040', 2,  'commission',   1,  105,  'Placement #105 — Usman Ghani',      3000, 'due',  '2026-12-28', NULL,                   NULL,            '2026-12-14 10:00:00'),
  (4, 'PAY-1039', 2,  'commission',   1,  106,  'Placement #106 — Ali Hamza',        3000, 'paid', '2026-12-11', '2026-12-11 13:00:00', 'Bank transfer', '2026-12-10 12:00:00'),
  (5, 'PAY-1038', 3,  'commission',   2,  107,  'Placement #107 — Maryam Fatima',    3000, 'due',  '2026-12-28', NULL,                   NULL,            '2026-12-14 15:00:00'),
  (6, 'PAY-1037', 11, 'verification', 10, NULL, 'Madina Town Residency badge',       2500, 'paid', '2026-12-06', '2026-12-06 10:00:00', 'Bank transfer', '2026-12-06 09:00:00'),
  (7, 'PAY-1036', 11, 'commission',   10, 109,  'Placement #109 — Fatima Zahra',     3000, 'paid', '2026-12-11', '2026-12-11 17:00:00', 'EasyPaisa',     '2026-12-11 11:00:00')
ON DUPLICATE KEY UPDATE status = VALUES(status);

-- -----------------------------------------------------------------------------
-- Verification Requests
-- -----------------------------------------------------------------------------
INSERT INTO verification_requests (id, hostel_id, owner_id, payment_id, docs_note, status, created_at) VALUES
  (1, 4, 5, NULL, 'CNIC + ownership proof', 'pending', '2026-12-17 12:00:00'),
  (2, 8, 9, NULL, 'CNIC + utility bill',    'pending', '2026-12-18 10:00:00')
ON DUPLICATE KEY UPDATE status = VALUES(status);

-- -----------------------------------------------------------------------------
-- Promotions
-- -----------------------------------------------------------------------------
INSERT INTO promotions (id, hostel_id, payment_id, plan_label, starts_at, ends_at, status) VALUES
  (1, 1, 2,    'Featured — 7 days',  DATE_SUB(NOW(), INTERVAL 2 DAY), DATE_ADD(NOW(), INTERVAL 5 DAY),  'active'),
  (2, 2, NULL, 'Featured — 30 days', DATE_SUB(NOW(), INTERVAL 3 DAY), DATE_ADD(NOW(), INTERVAL 11 DAY), 'active'),
  (3, 5, NULL, 'Featured — 7 days',  DATE_SUB(NOW(), INTERVAL 14 DAY),DATE_SUB(NOW(), INTERVAL 7 DAY),   'expired')
ON DUPLICATE KEY UPDATE status = VALUES(status);

-- -----------------------------------------------------------------------------
-- Reviews
-- -----------------------------------------------------------------------------
INSERT INTO reviews (id, seeker_id, hostel_id, rating, comment, stay_meta, status, is_hidden, created_at) VALUES
  (1, 20, 1, 5, 'Clean rooms, mess food is good and the owner responds quickly on the app. Wi-Fi speed is enough for work and study.', 'Resident · stayed 8 months', 'published', 0, '2026-12-12 10:00:00'),
  (2, 16, 1, 4, 'Good value for the price. Location is the best part — everything is within walking distance. Book early, beds fill fast.', 'Resident · stayed 1 year',   'published', 0, '2026-12-13 15:00:00'),
  (3, 17, 2, 5, 'Safe and quiet. Study room stays open late during exams.',                                                                 'Resident · stayed 6 months', 'published', 0, '2026-12-15 11:00:00'),
  (4, 21, 5, 1, 'Wrong rent mentioned on phone compared to the listing.',                                                                   'Resident',                   'reported',  0, '2026-12-16 14:00:00')
ON DUPLICATE KEY UPDATE status = VALUES(status);

-- -----------------------------------------------------------------------------
-- Reports
-- -----------------------------------------------------------------------------
INSERT INTO reports (id, reporter_id, hostel_id, reason, reason_label, detail, status, created_at) VALUES
  (1, 13, 5, 'wrong_information', 'Wrong price',   'Listing says Rs 12,000 but owner asked Rs 14,000 on call.', 'open',     '2026-12-18 11:00:00'),
  (2, 21, 8, 'fake_listing',      'Fake photos',   'Photos look copied from another hostel website.',           'open',     '2026-12-16 14:00:00'),
  (3, 17, 3, 'wrong_information', 'Wrong location','Pin shows Block H, hostel is in Block G.',                  'resolved', '2026-12-09 10:00:00')
ON DUPLICATE KEY UPDATE status = VALUES(status);

-- -----------------------------------------------------------------------------
-- Audit Logs (recent activity)
-- -----------------------------------------------------------------------------
INSERT INTO audit_logs (id, admin_id, icon, action, entity_type, entity_id, summary, created_at) VALUES
  (1, 1, 'file',   'listing_submitted', 'hostel',      11, 'Ch. Muhammad Aslam submitted Margalla Annexe for approval',        '2026-12-19 14:00:00'),
  (2, 1, 'check',  'placement_accepted','application', 105,'Placement #105 accepted — commission of Rs 3,000 is due',          '2026-12-19 11:00:00'),
  (3, 1, 'flag',   'report_opened',     'report',      1,  'New report on Chenab Boys Hostel: wrong price',                    '2026-12-18 11:00:00'),
  (4, 1, 'wallet', 'payment_paid',      'payment',     1,  'Mrs. Shazia Tariq paid verification fee Rs 2,500',                 '2026-12-16 14:00:00'),
  (5, 1, 'user',   'seeker_joined',     'user',        15, 'Imran Ali joined as a seeker (Other seeker) in Islamabad',         '2026-12-15 09:00:00')
ON DUPLICATE KEY UPDATE summary = VALUES(summary);
