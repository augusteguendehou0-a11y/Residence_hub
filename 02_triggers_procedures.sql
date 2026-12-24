-- =====================================================================
-- ResidenceHub | 2. Triggers and stored procedures
-- =====================================================================

USE residencehub_project;

-- Validation and audit triggers
DELIMITER $$
CREATE TRIGGER trg_event_capacity_insert
BEFORE INSERT ON events FOR EACH ROW
BEGIN
    DECLARE v_venue_capacity INT;
    SELECT seat_capacity INTO v_venue_capacity FROM venues WHERE venue_id = NEW.venue_id;
    IF NEW.max_participants > v_venue_capacity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event capacity exceeds venue capacity';
    END IF;
END$$

CREATE TRIGGER trg_event_capacity_update
BEFORE UPDATE ON events FOR EACH ROW
BEGIN
    DECLARE v_venue_capacity INT;
    SELECT seat_capacity INTO v_venue_capacity FROM venues WHERE venue_id = NEW.venue_id;
    IF NEW.max_participants > v_venue_capacity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event capacity exceeds venue capacity';
    END IF;
END$$

CREATE TRIGGER trg_equipment_quantity_insert
BEFORE INSERT ON event_equipment FOR EACH ROW
BEGIN
    DECLARE v_total INT;
    SELECT total_quantity INTO v_total FROM equipment WHERE equipment_id = NEW.equipment_id;
    IF NEW.quantity_reserved > v_total THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event equipment request exceeds inventory';
    END IF;
END$$

CREATE TRIGGER trg_equipment_quantity_update
BEFORE UPDATE ON event_equipment FOR EACH ROW
BEGIN
    DECLARE v_total INT;
    SELECT total_quantity INTO v_total FROM equipment WHERE equipment_id = NEW.equipment_id;
    IF NEW.quantity_reserved > v_total THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event equipment request exceeds inventory';
    END IF;
END$$

CREATE TRIGGER trg_attendance_confirmed
BEFORE INSERT ON attendance FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(12);
    SELECT registration_status INTO v_status
    FROM registrations WHERE event_id = NEW.event_id AND student_id = NEW.student_id;
    IF v_status IS NULL OR v_status <> 'CONFIRMED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only confirmed registrants can check in';
    END IF;
END$$

CREATE TRIGGER trg_registration_status_audit
AFTER UPDATE ON registrations FOR EACH ROW
BEGIN
    IF NOT (OLD.registration_status <=> NEW.registration_status) THEN
        INSERT INTO registration_audit(event_id, student_id, old_status, new_status)
        VALUES (NEW.event_id, NEW.student_id, OLD.registration_status, NEW.registration_status);
    END IF;
END$$

-- Transaction/row-lock ensures concurrent callers do not overbook the event.
-- Application roles should use this procedure instead of directly inserting registrations.
CREATE PROCEDURE sp_register_student(IN p_event_id INT, IN p_student_id INT)
BEGIN
    DECLARE v_cap INT DEFAULT NULL;
    DECLARE v_status VARCHAR(15) DEFAULT NULL;
    DECLARE v_start DATETIME DEFAULT NULL;
    DECLARE v_student_status VARCHAR(12) DEFAULT NULL;
    DECLARE v_booked INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    SELECT max_participants, event_status, start_at INTO v_cap, v_status, v_start
    FROM events WHERE event_id = p_event_id FOR UPDATE;
    SELECT student_status INTO v_student_status
    FROM students WHERE student_id = p_student_id;
    IF v_cap IS NULL OR v_student_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event or student does not exist';
    END IF;
    IF v_status <> 'SCHEDULED' OR v_student_status <> 'ACTIVE' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event must be scheduled and student active';
    END IF;
    IF v_start <= NOW() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event has already started';
    END IF;
    IF EXISTS (SELECT 1 FROM registrations
               WHERE event_id = p_event_id AND student_id = p_student_id
                 AND registration_status = 'CONFIRMED') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration already exists';
    END IF;
    SELECT COUNT(*) INTO v_booked FROM registrations
    WHERE event_id = p_event_id AND registration_status = 'CONFIRMED';
    IF v_booked >= v_cap THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No seats available';
    END IF;
    INSERT INTO registrations(event_id, student_id, registered_at, registration_status)
    VALUES (p_event_id, p_student_id, NOW(), 'CONFIRMED')
    -- A cancelled registration is switched back on instead of duplicated.
    ON DUPLICATE KEY UPDATE registration_status = 'CONFIRMED', registered_at = NOW();
    COMMIT;
END$$

CREATE PROCEDURE sp_check_in(IN p_event_id INT, IN p_student_id INT, IN p_checked_in_at DATETIME)
BEGIN
    -- Trigger ensures confirmed registration; PK prevents duplicate check-in.
    INSERT INTO attendance(event_id, student_id, checked_in_at)
    VALUES (p_event_id, p_student_id, p_checked_in_at);
END$$
DELIMITER ;
