-- =====================================================================
-- ResidenceHub | 5. Analytical queries (Q01-Q15)
-- =====================================================================

USE residencehub_project;

-- Q01 | SELECT / WHERE / ORDER BY / DATE: scheduled events and seat limits
SELECT event_id, title, event_type, DATE_FORMAT(start_at, '%b %d, %Y %h:%i %p') AS starts,
       max_participants
FROM events
WHERE event_status = 'SCHEDULED' AND start_at >= NOW()
ORDER BY start_at;

-- Q02 | GROUP BY / HAVING / aggregate: categories with at least 2 events
SELECT event_type, COUNT(*) AS event_count, ROUND(AVG(max_participants), 1) AS avg_capacity
FROM events
GROUP BY event_type
HAVING COUNT(*) >= 2
ORDER BY event_count DESC, event_type;

-- Q03 | MULTI-JOIN (4 tables) to list attendees and residence
SELECT e.title, CONCAT(s.first_name, ' ', s.last_name) AS attendee,
       h.residence_name, DATE_FORMAT(a.checked_in_at, '%H:%i') AS checkin
FROM attendance a
JOIN events e ON e.event_id = a.event_id
JOIN students s ON s.student_id = a.student_id
JOIN residences h ON h.residence_id = s.residence_id
WHERE a.event_id = 201
ORDER BY attendee;

-- Q04 | UNCORRELATED SUBQUERY with aggregate
SELECT event_id, title, max_participants
FROM events
WHERE max_participants > (SELECT AVG(max_participants) FROM events)
ORDER BY max_participants DESC;

-- Q05 | CORRELATED SUBQUERY: count registrations for every event
SELECT e.event_id, e.title, e.max_participants,
       (SELECT COUNT(*) FROM registrations r
        WHERE r.event_id = e.event_id AND r.registration_status = 'CONFIRMED') AS registrations
FROM events e
WHERE (SELECT COUNT(*) FROM registrations r
       WHERE r.event_id = e.event_id AND r.registration_status = 'CONFIRMED') >= 5
ORDER BY registrations DESC, e.event_id;

-- Q06 | MULTIPLE JOIN + HAVING: active students with 3+ confirmed registrations
SELECT s.student_id, CONCAT(s.first_name, ' ', s.last_name) AS full_name,
       h.residence_name, COUNT(*) AS confirmed_events
FROM students s
JOIN residences h ON h.residence_id = s.residence_id
JOIN registrations r ON r.student_id = s.student_id
WHERE s.student_status = 'ACTIVE' AND r.registration_status = 'CONFIRMED'
GROUP BY s.student_id, s.first_name, s.last_name, h.residence_name
HAVING COUNT(*) >= 3
ORDER BY confirmed_events DESC, full_name;

-- Q07 | NESTED AGGREGATION: average checked-in attendees per completed event by residence
SELECT x.residence_name, COUNT(*) AS completed_events,
       ROUND(AVG(x.attendee_count), 2) AS avg_attendance_per_event
FROM (
    SELECT h.residence_name, e.event_id, COUNT(a.student_id) AS attendee_count
    FROM events e
    JOIN venues v ON v.venue_id = e.venue_id
    JOIN residences h ON h.residence_id = v.residence_id
    LEFT JOIN attendance a ON a.event_id = e.event_id
    WHERE e.event_status = 'COMPLETED'
    GROUP BY h.residence_name, e.event_id
) x
GROUP BY x.residence_name
ORDER BY avg_attendance_per_event DESC;

-- Q08 | DATE, STRING, MATH functions
SELECT event_id, UPPER(title) AS event_heading,
       DAYNAME(start_at) AS weekday,
       TIMESTAMPDIFF(MINUTE, start_at, end_at) AS duration_minutes,
       ROUND(max_participants / 2.0, 1) AS half_capacity
FROM events ORDER BY event_id;

-- Q09 | VIEW - event activity and attendance rate
SELECT event_id, title, confirmed_registrations, checked_in_count,
       attendance_pct, average_rating
FROM v_event_dashboard
WHERE event_status = 'COMPLETED'
ORDER BY attendance_pct DESC, title;

-- Q10 | EQUIPMENT view with math: reservation counts are per-event, not concurrent stock
SELECT equipment_name, number_of_events, total_units_planned, total_quantity
FROM v_equipment_demand ORDER BY total_units_planned DESC;

-- Q11 | NOT EXISTS correlated: active students who never attended any event
SELECT s.student_id, CONCAT(s.first_name, ' ', s.last_name) AS full_name
FROM students s
WHERE s.student_status = 'ACTIVE'
  AND NOT EXISTS (SELECT 1 FROM attendance a WHERE a.student_id = s.student_id)
ORDER BY full_name;

-- Q12 | TWO joins on keys; organizer performance, including events with no feedback
SELECT s.student_id, CONCAT(s.first_name, ' ', s.last_name) AS organizer,
       COUNT(DISTINCT e.event_id) AS events_hosted,
       ROUND(AVG(f.rating), 2) AS avg_feedback
FROM students s
JOIN events e ON e.organizer_student_id = s.student_id
LEFT JOIN feedback f ON f.event_id = e.event_id
GROUP BY s.student_id, s.first_name, s.last_name
ORDER BY events_hosted DESC, organizer;

-- Q13 | Composite-key relation + multi-join + string expression
SELECT e.title, q.equipment_name, ee.quantity_reserved,
       ROUND(ee.quantity_reserved*q.replacement_cost, 2) AS insured_value
FROM event_equipment ee
JOIN events e ON e.event_id = ee.event_id
JOIN equipment q ON q.equipment_id = ee.equipment_id
WHERE ee.quantity_reserved >= 4
ORDER BY insured_value DESC;

-- Q14 | VIEW and filtering
SELECT full_name, residence_name, confirmed_events, attended_events
FROM v_student_participation
WHERE confirmed_events >= 3
ORDER BY attended_events DESC, confirmed_events DESC, full_name;

-- Q15 | Query planner and index inspection
EXPLAIN SELECT event_id, title, start_at FROM events
WHERE event_type = 'Academic' AND start_at >= '2026-11-01'
ORDER BY start_at;
SHOW INDEX FROM events;
