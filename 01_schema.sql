-- =====================================================================
-- ResidenceHub | 1. Schema
-- MySQL 8.0.16+ / MariaDB 10.5+
-- CAUTION: this deletes and recreates the residencehub_project database.
-- =====================================================================

DROP DATABASE IF EXISTS residencehub_project;
CREATE DATABASE residencehub_project CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE residencehub_project;

-- Reference / parent tables
CREATE TABLE residences (
    residence_id INT PRIMARY KEY,
    residence_name VARCHAR(80) NOT NULL UNIQUE,
    building_code VARCHAR(10) NOT NULL UNIQUE,
    total_beds INT NOT NULL,
    CONSTRAINT chk_residence_beds CHECK (total_beds > 0)
) ENGINE = InnoDB;

CREATE TABLE students (
    student_id INT PRIMARY KEY,
    residence_id INT NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    phone VARCHAR(25),
    joined_on DATE NOT NULL,
    student_status VARCHAR(12) NOT NULL DEFAULT 'ACTIVE',
    CONSTRAINT chk_student_status CHECK (student_status IN ('ACTIVE', 'INACTIVE')),
    CONSTRAINT fk_student_residence FOREIGN KEY (residence_id)
        REFERENCES residences(residence_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE venues (
    venue_id INT PRIMARY KEY,
    residence_id INT NOT NULL,
    venue_name VARCHAR(80) NOT NULL,
    seat_capacity INT NOT NULL,
    CONSTRAINT uq_venue_per_residence UNIQUE (residence_id, venue_name),
    CONSTRAINT chk_venue_capacity CHECK (seat_capacity > 0),
    CONSTRAINT fk_venue_residence FOREIGN KEY (residence_id)
        REFERENCES residences(residence_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

-- Events and participation
CREATE TABLE events (
    event_id INT PRIMARY KEY,
    venue_id INT NOT NULL,
    organizer_student_id INT NOT NULL,
    title VARCHAR(100) NOT NULL,
    event_type VARCHAR(20) NOT NULL,
    start_at DATETIME NOT NULL,
    end_at DATETIME NOT NULL,
    max_participants INT NOT NULL,
    event_status VARCHAR(15) NOT NULL,
    created_at DATETIME NOT NULL,
    CONSTRAINT chk_event_dates CHECK (end_at > start_at),
    CONSTRAINT chk_event_capacity CHECK (max_participants > 0),
    CONSTRAINT chk_event_status CHECK (event_status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED')),
    CONSTRAINT chk_event_type CHECK (event_type IN ('Sports', 'Social', 'Academic', 'Wellness')),
    CONSTRAINT fk_event_venue FOREIGN KEY (venue_id)
        REFERENCES venues(venue_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_event_organizer FOREIGN KEY (organizer_student_id)
        REFERENCES students(student_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE registrations (
    event_id INT NOT NULL,
    student_id INT NOT NULL,
    registered_at DATETIME NOT NULL,
    registration_status VARCHAR(12) NOT NULL DEFAULT 'CONFIRMED',
    PRIMARY KEY (event_id, student_id),
    CONSTRAINT chk_registration_status CHECK (registration_status IN ('CONFIRMED', 'CANCELLED')),
    CONSTRAINT fk_reg_event FOREIGN KEY (event_id)
        REFERENCES events(event_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_reg_student FOREIGN KEY (student_id)
        REFERENCES students(student_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE attendance (
    event_id INT NOT NULL,
    student_id INT NOT NULL,
    checked_in_at DATETIME NOT NULL,
    PRIMARY KEY (event_id, student_id),
    CONSTRAINT fk_att_registration FOREIGN KEY (event_id, student_id)
        REFERENCES registrations(event_id, student_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE feedback (
    event_id INT NOT NULL,
    student_id INT NOT NULL,
    rating TINYINT NOT NULL,
    comments VARCHAR(300),
    submitted_at DATETIME NOT NULL,
    PRIMARY KEY (event_id, student_id),
    CONSTRAINT chk_feedback_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT fk_feedback_attendance FOREIGN KEY (event_id, student_id)
        REFERENCES attendance(event_id, student_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

-- Equipment and its many-to-many bridge to events
CREATE TABLE equipment (
    equipment_id INT PRIMARY KEY,
    equipment_name VARCHAR(80) NOT NULL UNIQUE,
    category VARCHAR(25) NOT NULL,
    total_quantity INT NOT NULL,
    replacement_cost DECIMAL(9, 2) NOT NULL,
    CONSTRAINT chk_equipment_quantity CHECK (total_quantity >= 0),
    CONSTRAINT chk_equipment_cost CHECK (replacement_cost >= 0)
) ENGINE = InnoDB;

CREATE TABLE event_equipment (
    event_id INT NOT NULL,
    equipment_id INT NOT NULL,
    quantity_reserved INT NOT NULL,
    PRIMARY KEY (event_id, equipment_id),
    CONSTRAINT chk_reserved_quantity CHECK (quantity_reserved > 0),
    CONSTRAINT fk_ee_event FOREIGN KEY (event_id)
        REFERENCES events(event_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_ee_equipment FOREIGN KEY (equipment_id)
        REFERENCES equipment(equipment_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

-- Audit trail for registration status changes
CREATE TABLE registration_audit (
    audit_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    event_id INT NOT NULL,
    student_id INT NOT NULL,
    old_status VARCHAR(12) NOT NULL,
    new_status VARCHAR(12) NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_audit_event FOREIGN KEY (event_id) REFERENCES events(event_id),
    CONSTRAINT fk_audit_student FOREIGN KEY (student_id) REFERENCES students(student_id)
) ENGINE = InnoDB;

-- Secondary indexes
-- Primary keys and UNIQUE columns already provide indexes automatically.
CREATE INDEX idx_events_venue_start ON events(venue_id, start_at);
CREATE INDEX idx_events_type_start ON events(event_type, start_at);
CREATE INDEX idx_reg_student_status ON registrations(student_id, registration_status);
CREATE INDEX idx_att_checkin ON attendance(checked_in_at);
CREATE INDEX idx_ee_equipment ON event_equipment(equipment_id);

-- Schema change: track the condition of each equipment item
ALTER TABLE equipment ADD COLUMN condition_note VARCHAR(100) NULL;
