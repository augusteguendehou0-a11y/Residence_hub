-- =====================================================================
-- ResidenceHub | 6. Demo of data changes, procedures and audit trail
-- Run once per fresh build; run 01-04 again before repeating it.
-- =====================================================================

USE residencehub_project;

-- INSERT + UPDATE + DELETE: temporary demo student (deleted at the end)
INSERT INTO students(student_id, residence_id, first_name, last_name, email, phone, joined_on, student_status)
VALUES (199, 1, 'Demo', 'Student', 'demo.student@example.edu', NULL, CURRENT_DATE, 'ACTIVE');
UPDATE students SET phone = '705-555-0199' WHERE student_id = 199;
SELECT student_id, email, phone FROM students WHERE student_id = 199;
DELETE FROM students WHERE student_id = 199;
SELECT COUNT(*) AS demo_rows_after_delete FROM students WHERE student_id = 199;

-- TRANSACTION + ROW LOCK in stored procedure: 102 not registered for event 208 yet
CALL sp_register_student(208, 102);
SELECT event_id, student_id, registration_status FROM registrations
WHERE event_id = 208 AND student_id = 102;

-- Cancel, then register again: the trigger records both changes
UPDATE registrations SET registration_status = 'CANCELLED'
WHERE event_id = 208 AND student_id = 102;
CALL sp_register_student(208, 102);
SELECT audit_id, event_id, student_id, old_status, new_status, changed_at
FROM registration_audit ORDER BY audit_id;

-- Attendance procedure (student 111 was registered for event 202 but not checked in)
CALL sp_check_in(202, 111, '2026-11-15 19:12:00');
SELECT event_id, student_id, checked_in_at FROM attendance
WHERE event_id = 202 AND student_id = 111;

-- Show the column added by ALTER TABLE
SHOW COLUMNS FROM equipment LIKE 'condition_note';
-- Verify foreign keys and normalized object definitions in MySQL Workbench:
-- SHOW CREATE TABLE registrations;
-- SHOW CREATE VIEW v_event_dashboard;
-- SHOW TRIGGERS;

-- Integrity checks: the first three should return zero
SELECT COUNT(*) AS over_capacity_events
FROM events e JOIN venues v ON e.venue_id = v.venue_id
WHERE e.max_participants > v.seat_capacity;
SELECT COUNT(*) AS invalid_inventory_requests
FROM event_equipment ee JOIN equipment q ON ee.equipment_id = q.equipment_id
WHERE ee.quantity_reserved > q.total_quantity;
SELECT COUNT(*) AS feedback_without_attendance
FROM feedback f LEFT JOIN attendance a
  ON a.event_id = f.event_id AND a.student_id = f.student_id
WHERE a.student_id IS NULL;

-- Row counts per table
SELECT (SELECT COUNT(*) FROM residences) AS residences,
       (SELECT COUNT(*) FROM students) AS students,
       (SELECT COUNT(*) FROM venues) AS venues,
       (SELECT COUNT(*) FROM events) AS events,
       (SELECT COUNT(*) FROM registrations) AS registrations,
       (SELECT COUNT(*) FROM attendance) AS attendance,
       (SELECT COUNT(*) FROM feedback) AS feedback,
       (SELECT COUNT(*) FROM equipment) AS equipment,
       (SELECT COUNT(*) FROM event_equipment) AS equipment_allocations;
