-- =====================================================================
-- ResidenceHub | 3. Reporting views
-- =====================================================================

USE residencehub_project;

-- Each aggregate is computed before joining, so rows are never double counted.
CREATE VIEW v_event_dashboard AS
SELECT e.event_id, e.title, e.event_type, e.start_at, e.event_status,
       v.venue_name, h.residence_name,
       CONCAT(s.first_name, ' ', s.last_name) AS organizer,
       e.max_participants,
       COALESCE(r.confirmed_count, 0) AS confirmed_registrations,
       COALESCE(a.attendee_count, 0) AS checked_in_count,
       f.average_rating,
       ROUND(100.0*COALESCE(a.attendee_count, 0)/NULLIF(COALESCE(r.confirmed_count, 0), 0), 1)
           AS attendance_pct
FROM events e
JOIN venues v ON v.venue_id = e.venue_id
JOIN residences h ON h.residence_id = v.residence_id
JOIN students s ON s.student_id = e.organizer_student_id
LEFT JOIN (
    SELECT event_id, COUNT(*) AS confirmed_count
    FROM registrations WHERE registration_status = 'CONFIRMED' GROUP BY event_id
) r ON r.event_id = e.event_id
LEFT JOIN (
    SELECT event_id, COUNT(*) AS attendee_count
    FROM attendance GROUP BY event_id
) a ON a.event_id = e.event_id
LEFT JOIN (
    SELECT event_id, ROUND(AVG(rating), 2) AS average_rating
    FROM feedback GROUP BY event_id
) f ON f.event_id = e.event_id;

CREATE VIEW v_student_participation AS
SELECT s.student_id, CONCAT(s.first_name, ' ', s.last_name) AS full_name,
       h.residence_name,
       COALESCE(r.confirmed_events, 0) AS confirmed_events,
       COALESCE(a.attended_events, 0) AS attended_events
FROM students s
JOIN residences h ON h.residence_id = s.residence_id
LEFT JOIN (
    SELECT student_id, COUNT(*) AS confirmed_events
    FROM registrations WHERE registration_status = 'CONFIRMED' GROUP BY student_id
) r ON r.student_id = s.student_id
LEFT JOIN (
    SELECT student_id, COUNT(*) AS attended_events
    FROM attendance GROUP BY student_id
) a ON a.student_id = s.student_id;

CREATE VIEW v_equipment_demand AS
SELECT q.equipment_id, q.equipment_name, q.category, q.total_quantity,
       COALESCE(t.event_count, 0) AS number_of_events,
       COALESCE(t.total_units_planned, 0) AS total_units_planned
FROM equipment q
LEFT JOIN (
    SELECT equipment_id, COUNT(*) AS event_count, SUM(quantity_reserved) AS total_units_planned
    FROM event_equipment GROUP BY equipment_id
) t ON t.equipment_id = q.equipment_id;
