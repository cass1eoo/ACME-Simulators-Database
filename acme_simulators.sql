-- ============================================================================
-- ACME SIMULATORS DOCUMENT VERSIONING PLATFORM
-- DELIVERABLE 2: MYSQL DDL, DML, AND SAMPLE QUERIES
-- Group 2: Cassie Yang, Cara Yu, Mo Zhou, Renkai Zhu
-- Course: INSY 661
-- Generated: 2026-08-13
-- Target DBMS: MySQL 8.0+
--
-- Execution order: run this entire file from top to bottom.
-- The script is rerunnable: existing tables are dropped before reconstruction.
-- ============================================================================

-- SECTION 1: REMOVE PREVIOUS TABLES
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS NOTIFICATION;
DROP TABLE IF EXISTS PROJECT_DOCUMENT_VERSION;
DROP TABLE IF EXISTS APPROVAL_TASK;
DROP TABLE IF EXISTS CHANGE_LOG;
DROP TABLE IF EXISTS DOCUMENT_LOCK;
DROP TABLE IF EXISTS VERSION_ROW;
DROP TABLE IF EXISTS DOCUMENT_VERSION;
DROP TABLE IF EXISTS DOCUMENT_ROW;
DROP TABLE IF EXISTS DOCUMENT;
DROP TABLE IF EXISTS PROJECT_OPTION_SELECTION;
DROP TABLE IF EXISTS PROJECT;
DROP TABLE IF EXISTS CLIENT;
DROP TABLE IF EXISTS OPTION_VALUE;
DROP TABLE IF EXISTS CONFIGURATION_OPTION;
DROP TABLE IF EXISTS PLATFORM;
DROP TABLE IF EXISTS PRODUCT;
DROP TABLE IF EXISTS CONFIGURABLE_ITEM;
DROP TABLE IF EXISTS APP_USER;
DROP TABLE IF EXISTS APP_ROLE;
SET FOREIGN_KEY_CHECKS = 1;

-- SECTION 2: CREATE TABLES AND INTEGRITY CONSTRAINTS
-- Defines a permission role assigned to an application user.
CREATE TABLE APP_ROLE (
    role_id INT NOT NULL,
    role_name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255),
    CONSTRAINT pk_app_role PRIMARY KEY (role_id)
);

-- Stores people who own projects, create content, review versions, or receive notifications.
CREATE TABLE APP_USER (
    user_id INT NOT NULL,
    role_id INT NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    status VARCHAR(20) NOT NULL,
    created_at DATETIME NOT NULL,
    CONSTRAINT pk_app_user PRIMARY KEY (user_id),
    CONSTRAINT fk_app_user_role_id FOREIGN KEY (role_id) REFERENCES APP_ROLE (role_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_app_user_1 CHECK (status IN ('ACTIVE', 'INACTIVE'))
);

-- Provides a common parent for products and simulator platforms that can own options and documents.
CREATE TABLE CONFIGURABLE_ITEM (
    item_id INT NOT NULL,
    item_type VARCHAR(20) NOT NULL,
    name VARCHAR(120) NOT NULL,
    status VARCHAR(20) NOT NULL,
    created_by INT NOT NULL,
    created_at DATETIME NOT NULL,
    CONSTRAINT pk_configurable_item PRIMARY KEY (item_id),
    CONSTRAINT fk_configurable_item_created_by FOREIGN KEY (created_by) REFERENCES APP_USER (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_configurable_item_1 CHECK (item_type IN ('PRODUCT', 'PLATFORM')),
    CONSTRAINT ck_configurable_item_2 CHECK (status IN ('ACTIVE', 'DEPRECATED', 'ARCHIVED'))
);

-- Stores vehicle-specific details for a configurable product.
CREATE TABLE PRODUCT (
    product_id INT NOT NULL,
    family VARCHAR(60) NOT NULL,
    vehicle_type VARCHAR(40) NOT NULL,
    standard VARCHAR(40),
    model_year YEAR NOT NULL,
    product_type VARCHAR(20) NOT NULL,
    CONSTRAINT pk_product PRIMARY KEY (product_id),
    CONSTRAINT fk_product_product_id FOREIGN KEY (product_id) REFERENCES CONFIGURABLE_ITEM (item_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_product_1 CHECK (model_year BETWEEN 2000 AND 2100),
    CONSTRAINT ck_product_2 CHECK (product_type IN ('CIVIL', 'MOTORSPORT', 'MILITARY'))
);

-- Stores details for a simulator platform that can be combined with a product.
CREATE TABLE PLATFORM (
    platform_id INT NOT NULL,
    description VARCHAR(255),
    technology_level VARCHAR(30),
    platform_version VARCHAR(20) NOT NULL,
    model_year YEAR NOT NULL,
    platform_type VARCHAR(20) NOT NULL,
    CONSTRAINT pk_platform PRIMARY KEY (platform_id),
    CONSTRAINT fk_platform_platform_id FOREIGN KEY (platform_id) REFERENCES CONFIGURABLE_ITEM (item_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_platform_1 CHECK (model_year BETWEEN 2000 AND 2100),
    CONSTRAINT ck_platform_2 CHECK (platform_type IN ('CIVIL', 'MOTORSPORT', 'MILITARY'))
);

-- Defines a configurable characteristic belonging to one product or platform.
CREATE TABLE CONFIGURATION_OPTION (
    option_id INT NOT NULL,
    item_id INT NOT NULL,
    option_name VARCHAR(80) NOT NULL,
    data_type VARCHAR(20) NOT NULL,
    is_required BOOLEAN NOT NULL,
    CONSTRAINT pk_configuration_option PRIMARY KEY (option_id),
    CONSTRAINT uq_configuration_option_item_id_option_name UNIQUE (item_id, option_name),
    CONSTRAINT fk_configuration_option_item_id FOREIGN KEY (item_id) REFERENCES CONFIGURABLE_ITEM (item_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_configuration_option_1 CHECK (data_type IN ('ENUM', 'BOOLEAN', 'STRING', 'NUMBER')),
    CONSTRAINT ck_configuration_option_2 CHECK (is_required IN (0, 1))
);

-- Stores an allowed value for a configuration option.
CREATE TABLE OPTION_VALUE (
    option_value_id INT NOT NULL,
    option_id INT NOT NULL,
    value_text VARCHAR(100) NOT NULL,
    is_active BOOLEAN NOT NULL,
    CONSTRAINT pk_option_value PRIMARY KEY (option_value_id),
    CONSTRAINT uq_option_value_option_id_value_text UNIQUE (option_id, value_text),
    CONSTRAINT uq_option_value_id_option_id UNIQUE (option_value_id, option_id),
    CONSTRAINT fk_option_value_option_id FOREIGN KEY (option_id) REFERENCES CONFIGURATION_OPTION (option_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_option_value_1 CHECK (is_active IN (0, 1))
);

-- Stores client organizations that place simulator project orders.
CREATE TABLE CLIENT (
    client_id INT NOT NULL,
    client_name VARCHAR(120) NOT NULL UNIQUE,
    client_type VARCHAR(50),
    contact_email VARCHAR(120),
    status VARCHAR(20) NOT NULL,
    CONSTRAINT pk_client PRIMARY KEY (client_id),
    CONSTRAINT ck_client_1 CHECK (status IN ('ACTIVE', 'INACTIVE'))
);

-- Represents a client order that combines one product and one platform configuration.
CREATE TABLE PROJECT (
    project_id INT NOT NULL,
    project_name VARCHAR(120) NOT NULL,
    client_id INT NOT NULL,
    owner_user_id INT NOT NULL,
    product_id INT NOT NULL,
    platform_id INT NOT NULL,
    status VARCHAR(20) NOT NULL,
    created_at DATETIME NOT NULL,
    CONSTRAINT pk_project PRIMARY KEY (project_id),
    CONSTRAINT fk_project_client_id FOREIGN KEY (client_id) REFERENCES CLIENT (client_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_project_owner_user_id FOREIGN KEY (owner_user_id) REFERENCES APP_USER (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_project_product_id FOREIGN KEY (product_id) REFERENCES PRODUCT (product_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_project_platform_id FOREIGN KEY (platform_id) REFERENCES PLATFORM (platform_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_project_1 CHECK (status IN ('PLANNED', 'CONFIGURING', 'IN_REVIEW', 'READY', 'DEPLOYED', 'CANCELLED'))
);

-- Associates a project with the value chosen for each product and platform option.
-- Catalog options (ENUM/BOOLEAN) store option_value_id; free-text options (STRING) store selected_text.
-- The composite FK uses RESTRICT because MySQL does not allow CHECK constraints on columns with cascading FK actions.
CREATE TABLE PROJECT_OPTION_SELECTION (
    project_id INT NOT NULL,
    option_id INT NOT NULL,
    option_value_id INT,
    selected_text VARCHAR(100),
    CONSTRAINT pk_project_option_selection PRIMARY KEY (project_id, option_id),
    CONSTRAINT fk_project_option_selection_project_id FOREIGN KEY (project_id) REFERENCES PROJECT (project_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_project_option_selection_option_id FOREIGN KEY (option_id) REFERENCES CONFIGURATION_OPTION (option_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_project_option_selection_option_value FOREIGN KEY (option_value_id, option_id) REFERENCES OPTION_VALUE (option_value_id, option_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT ck_project_option_selection_1 CHECK ((option_value_id IS NOT NULL AND selected_text IS NULL) OR (option_value_id IS NULL AND selected_text IS NOT NULL))
);

-- Stores a reusable manual or guide belonging to a product or platform.
CREATE TABLE DOCUMENT (
    document_id INT NOT NULL,
    item_id INT NOT NULL,
    document_code VARCHAR(30) NOT NULL UNIQUE,
    title VARCHAR(150) NOT NULL,
    description VARCHAR(255),
    status VARCHAR(20) NOT NULL,
    created_by INT NOT NULL,
    created_at DATETIME NOT NULL,
    CONSTRAINT pk_document PRIMARY KEY (document_id),
    CONSTRAINT fk_document_item_id FOREIGN KEY (item_id) REFERENCES CONFIGURABLE_ITEM (item_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_document_created_by FOREIGN KEY (created_by) REFERENCES APP_USER (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_document_1 CHECK (status IN ('DRAFT', 'ACTIVE', 'ARCHIVED'))
);

-- Stores stable, ordered content rows; HEADER rows and parent links represent sections and subsections.
CREATE TABLE DOCUMENT_ROW (
    row_id INT NOT NULL,
    document_id INT NOT NULL,
    parent_row_id INT,
    row_type VARCHAR(20) NOT NULL,
    content TEXT NOT NULL,
    row_order DECIMAL(8,2) NOT NULL,
    condition_expression VARCHAR(255),
    is_active BOOLEAN NOT NULL,
    CONSTRAINT pk_document_row PRIMARY KEY (row_id),
    CONSTRAINT fk_document_row_document_id FOREIGN KEY (document_id) REFERENCES DOCUMENT (document_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_document_row_parent_row_id FOREIGN KEY (parent_row_id) REFERENCES DOCUMENT_ROW (row_id) ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT ck_document_row_1 CHECK (row_type IN ('HEADER', 'TEXT', 'ACTION')),
    CONSTRAINT ck_document_row_2 CHECK (row_order > 0),
    CONSTRAINT ck_document_row_3 CHECK (is_active IN (0, 1))
);

-- Stores each immutable draft or released version of a document.
CREATE TABLE DOCUMENT_VERSION (
    version_id INT NOT NULL,
    document_id INT NOT NULL,
    version_number INT NOT NULL,
    status VARCHAR(20) NOT NULL,
    release_id VARCHAR(50) UNIQUE,
    created_by INT NOT NULL,
    created_at DATETIME NOT NULL,
    submitted_at DATETIME,
    approved_at DATETIME,
    CONSTRAINT pk_document_version PRIMARY KEY (version_id),
    CONSTRAINT uq_document_version_document_id_version_number UNIQUE (document_id, version_number),
    CONSTRAINT fk_document_version_document_id FOREIGN KEY (document_id) REFERENCES DOCUMENT (document_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_document_version_created_by FOREIGN KEY (created_by) REFERENCES APP_USER (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_document_version_1 CHECK (status IN ('DRAFT', 'SUBMITTED', 'APPROVED', 'REJECTED')),
    CONSTRAINT ck_document_version_2 CHECK (version_number > 0),
    CONSTRAINT ck_document_version_3 CHECK ((status = 'APPROVED' AND release_id IS NOT NULL AND approved_at IS NOT NULL) OR (status <> 'APPROVED' AND release_id IS NULL)),
    CONSTRAINT ck_document_version_4 CHECK (approved_at IS NULL OR submitted_at IS NULL OR approved_at >= submitted_at)
);

-- Stores an immutable snapshot of every row included in a document version.
CREATE TABLE VERSION_ROW (
    version_row_id INT NOT NULL,
    version_id INT NOT NULL,
    source_row_id INT NOT NULL,
    parent_version_row_id INT,
    row_type VARCHAR(20) NOT NULL,
    content TEXT NOT NULL,
    row_order DECIMAL(8,2) NOT NULL,
    condition_expression VARCHAR(255),
    CONSTRAINT pk_version_row PRIMARY KEY (version_row_id),
    CONSTRAINT uq_version_row_version_id_source_row_id UNIQUE (version_id, source_row_id),
    CONSTRAINT fk_version_row_version_id FOREIGN KEY (version_id) REFERENCES DOCUMENT_VERSION (version_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_version_row_source_row_id FOREIGN KEY (source_row_id) REFERENCES DOCUMENT_ROW (row_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_version_row_parent_version_row_id FOREIGN KEY (parent_version_row_id) REFERENCES VERSION_ROW (version_row_id) ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT ck_version_row_1 CHECK (row_type IN ('HEADER', 'TEXT', 'ACTION')),
    CONSTRAINT ck_version_row_2 CHECK (row_order > 0)
);

-- Records the single active editing lock that may be held on a document.
CREATE TABLE DOCUMENT_LOCK (
    document_id INT NOT NULL,
    locked_by INT NOT NULL,
    locked_at DATETIME NOT NULL,
    expires_at DATETIME,
    CONSTRAINT pk_document_lock PRIMARY KEY (document_id),
    CONSTRAINT fk_document_lock_document_id FOREIGN KEY (document_id) REFERENCES DOCUMENT (document_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_document_lock_locked_by FOREIGN KEY (locked_by) REFERENCES APP_USER (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_document_lock_1 CHECK (expires_at IS NULL OR expires_at > locked_at)
);

-- Audits each add, edit, delete, or reorder operation applied to a version.
CREATE TABLE CHANGE_LOG (
    change_id INT NOT NULL,
    version_id INT NOT NULL,
    source_row_id INT,
    changed_by INT NOT NULL,
    change_type VARCHAR(20) NOT NULL,
    old_value TEXT,
    new_value TEXT,
    changed_at DATETIME NOT NULL,
    CONSTRAINT pk_change_log PRIMARY KEY (change_id),
    CONSTRAINT fk_change_log_version_id FOREIGN KEY (version_id) REFERENCES DOCUMENT_VERSION (version_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_change_log_source_row_id FOREIGN KEY (source_row_id) REFERENCES DOCUMENT_ROW (row_id) ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_change_log_changed_by FOREIGN KEY (changed_by) REFERENCES APP_USER (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_change_log_1 CHECK (change_type IN ('ADD', 'EDIT', 'DELETE', 'REORDER')),
    CONSTRAINT ck_change_log_2 CHECK (old_value IS NOT NULL OR new_value IS NOT NULL)
);

-- Assigns a document version to a reviewer and records the review outcome.
CREATE TABLE APPROVAL_TASK (
    approval_id INT NOT NULL,
    version_id INT NOT NULL,
    reviewer_id INT NOT NULL,
    status VARCHAR(20) NOT NULL,
    comments VARCHAR(500),
    assigned_at DATETIME NOT NULL,
    reviewed_at DATETIME,
    CONSTRAINT pk_approval_task PRIMARY KEY (approval_id),
    CONSTRAINT fk_approval_task_version_id FOREIGN KEY (version_id) REFERENCES DOCUMENT_VERSION (version_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_approval_task_reviewer_id FOREIGN KEY (reviewer_id) REFERENCES APP_USER (user_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_approval_task_1 CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
    CONSTRAINT ck_approval_task_2 CHECK ((status = 'PENDING' AND reviewed_at IS NULL) OR (status IN ('APPROVED', 'REJECTED') AND reviewed_at IS NOT NULL))
);

-- Associates a project with each approved document version selected for deployment.
CREATE TABLE PROJECT_DOCUMENT_VERSION (
    project_id INT NOT NULL,
    version_id INT NOT NULL,
    handbook_order INT NOT NULL,
    CONSTRAINT pk_project_document_version PRIMARY KEY (project_id, version_id),
    CONSTRAINT uq_project_document_version_project_id_handbook_order UNIQUE (project_id, handbook_order),
    CONSTRAINT fk_project_document_version_project_id FOREIGN KEY (project_id) REFERENCES PROJECT (project_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_project_document_version_version_id FOREIGN KEY (version_id) REFERENCES DOCUMENT_VERSION (version_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_project_document_version_1 CHECK (handbook_order > 0)
);

-- Stores workflow alerts delivered to users.
CREATE TABLE NOTIFICATION (
    notification_id INT NOT NULL,
    user_id INT NOT NULL,
    event_type VARCHAR(40) NOT NULL,
    message VARCHAR(500) NOT NULL,
    is_read BOOLEAN NOT NULL,
    created_at DATETIME NOT NULL,
    CONSTRAINT pk_notification PRIMARY KEY (notification_id),
    CONSTRAINT fk_notification_user_id FOREIGN KEY (user_id) REFERENCES APP_USER (user_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_notification_1 CHECK (is_read IN (0, 1))
);

-- SECTION 3: INSERT SAMPLE DATA
-- Sample data for APP_ROLE (5 records).
INSERT INTO APP_ROLE (role_id, role_name, description) VALUES
    (1, 'Administrator', 'Manages users, catalog data, and system settings.'),
    (2, 'Author', 'Creates and edits reusable document content.'),
    (3, 'Reviewer', 'Reviews submitted document versions.'),
    (4, 'Project Manager', 'Owns client projects and selects released documents.'),
    (5, 'Viewer', 'Reads project handbooks and notifications.');

-- Sample data for APP_USER (7 records).
INSERT INTO APP_USER (user_id, role_id, full_name, email, status, created_at) VALUES
    (1, 4, 'Cara Yu', 'cara.yu@acme.example', 'ACTIVE', '2026-01-05 09:00:00'),
    (2, 2, 'Alex Morgan', 'alex.morgan@acme.example', 'ACTIVE', '2026-01-06 09:15:00'),
    (3, 3, 'Priya Shah', 'priya.shah@acme.example', 'ACTIVE', '2026-01-07 10:00:00'),
    (4, 1, 'Marc Tremblay', 'marc.tremblay@acme.example', 'ACTIVE', '2026-01-08 08:30:00'),
    (5, 2, 'Leah Chen', 'leah.chen@acme.example', 'ACTIVE', '2026-01-09 11:00:00'),
    (6, 3, 'Daniel Ortiz', 'daniel.ortiz@acme.example', 'ACTIVE', '2026-01-10 09:45:00'),
    (7, 5, 'Nora Ibrahim', 'nora.ibrahim@acme.example', 'INACTIVE', '2026-01-11 13:00:00');

-- Sample data for CONFIGURABLE_ITEM (10 records).
INSERT INTO CONFIGURABLE_ITEM (item_id, item_type, name, status, created_by, created_at) VALUES
    (1, 'PRODUCT', 'Toyota Camry Driver Trainer', 'ACTIVE', 2, '2026-01-12 09:00:00'),
    (2, 'PRODUCT', 'Honda Civic Driver Trainer', 'ACTIVE', 2, '2026-01-12 09:30:00'),
    (3, 'PRODUCT', 'Ford F-150 Driver Trainer', 'ACTIVE', 5, '2026-01-12 10:00:00'),
    (4, 'PRODUCT', 'Formula Racing Simulator', 'ACTIVE', 5, '2026-01-12 10:30:00'),
    (5, 'PRODUCT', 'Armoured Vehicle Trainer', 'ACTIVE', 2, '2026-01-12 11:00:00'),
    (101, 'PLATFORM', 'Desktop Fixed-Base Platform', 'ACTIVE', 4, '2026-01-13 09:00:00'),
    (102, 'PLATFORM', 'Compact Motion Platform', 'ACTIVE', 4, '2026-01-13 09:30:00'),
    (103, 'PLATFORM', 'Full-Motion Platform', 'ACTIVE', 4, '2026-01-13 10:00:00'),
    (104, 'PLATFORM', 'VR Training Platform', 'ACTIVE', 4, '2026-01-13 10:30:00'),
    (105, 'PLATFORM', 'Portable Demonstration Platform', 'DEPRECATED', 4, '2026-01-13 11:00:00');

-- Sample data for PRODUCT (5 records).
INSERT INTO PRODUCT (product_id, family, vehicle_type, standard, model_year, product_type) VALUES
    (1, 'Toyota', 'Sedan', 'ISO-A', 2026, 'CIVIL'),
    (2, 'Honda', 'Hatchback', 'ISO-A', 2026, 'CIVIL'),
    (3, 'Ford', 'Pickup Truck', 'ISO-B', 2025, 'CIVIL'),
    (4, 'ACME Racing', 'Formula Car', 'FIA-SIM', 2026, 'MOTORSPORT'),
    (5, 'ACME Defence', 'Armoured Vehicle', 'MIL-SIM', 2025, 'MILITARY');

-- Sample data for PLATFORM (5 records).
INSERT INTO PLATFORM (platform_id, description, technology_level, platform_version, model_year, platform_type) VALUES
    (101, 'Fixed-base desktop simulator for classroom use.', 'STANDARD', '2.1', 2024, 'CIVIL'),
    (102, 'Compact two-axis motion simulator.', 'INTERMEDIATE', '1.4', 2025, 'CIVIL'),
    (103, 'Six-degree-of-freedom motion simulator.', 'ADVANCED', '3.0', 2026, 'MOTORSPORT'),
    (104, 'Immersive virtual-reality training station.', 'ADVANCED', '1.2', 2026, 'CIVIL'),
    (105, 'Transportable demonstration unit.', 'BASIC', '0.9', 2022, 'MILITARY');

-- Sample data for CONFIGURATION_OPTION (12 records).
INSERT INTO CONFIGURATION_OPTION (option_id, item_id, option_name, data_type, is_required) VALUES
    (1, 1, 'Transmission', 'ENUM', 1),
    (2, 1, 'Steering Side', 'ENUM', 1),
    (3, 2, 'Powertrain', 'ENUM', 1),
    (4, 3, 'Payload Mode', 'ENUM', 1),
    (5, 4, 'Weather Package', 'ENUM', 1),
    (6, 5, 'Mission Scenario', 'ENUM', 1),
    (101, 101, 'Display Mode', 'ENUM', 1),
    (102, 102, 'Motion Intensity', 'ENUM', 1),
    (103, 103, 'Degrees of Freedom', 'ENUM', 1),
    (104, 104, 'Headset Model', 'ENUM', 1),
    (105, 105, 'Power Source', 'ENUM', 1),
    (106, 104, 'Language Pack', 'STRING', 0);

-- Sample data for OPTION_VALUE (25 records).
INSERT INTO OPTION_VALUE (option_value_id, option_id, value_text, is_active) VALUES
    (1001, 1, 'Automatic', 1),
    (1002, 1, 'Manual', 1),
    (1003, 2, 'Left-Hand Drive', 1),
    (1004, 2, 'Right-Hand Drive', 1),
    (1005, 3, 'Petrol', 1),
    (1006, 3, 'Hybrid', 1),
    (1007, 3, 'Electric', 1),
    (1008, 4, 'Standard Load', 1),
    (1009, 4, 'Heavy Load', 1),
    (1010, 5, 'Dry', 1),
    (1011, 5, 'Rain', 1),
    (1012, 5, 'Night', 1),
    (1013, 6, 'Urban Patrol', 1),
    (1014, 6, 'Convoy Protection', 1),
    (1101, 101, 'Single Screen', 1),
    (1102, 101, 'Triple Screen', 1),
    (1103, 102, 'Low', 1),
    (1104, 102, 'Medium', 1),
    (1105, 102, 'High', 0),
    (1106, 103, '3-DOF', 1),
    (1107, 103, '6-DOF', 1),
    (1108, 104, 'Meta Quest 3', 1),
    (1109, 104, 'Varjo XR-4', 1),
    (1110, 105, 'AC Power', 1),
    (1111, 105, 'Battery Pack', 1);

-- Sample data for CLIENT (5 records).
INSERT INTO CLIENT (client_id, client_name, client_type, contact_email, status) VALUES
    (1, 'McGill Mobility Lab', 'Training Institution', 'mobility@mcgill.example', 'ACTIVE'),
    (2, 'Quebec Motorsport Academy', 'Motorsport Team', 'ops@qma.example', 'ACTIVE'),
    (3, 'Northern Freight School', 'Training Institution', 'training@nfs.example', 'ACTIVE'),
    (4, 'Canadian Defence Training Unit', 'Government', 'procurement@cdtu.example', 'ACTIVE'),
    (5, 'Maple Auto Research', 'Manufacturer', 'research@mapleauto.example', 'INACTIVE');

-- Sample data for PROJECT (6 records).
INSERT INTO PROJECT (project_id, project_name, client_id, owner_user_id, product_id, platform_id, status, created_at) VALUES
    (5001, 'McGill Full-Motion Camry Lab', 1, 1, 1, 103, 'DEPLOYED', '2026-02-01 09:00:00'),
    (5002, 'McGill VR Civic Pilot', 1, 1, 2, 104, 'IN_REVIEW', '2026-02-10 10:00:00'),
    (5003, 'Quebec Formula Rain Training', 2, 1, 4, 103, 'READY', '2026-02-15 11:00:00'),
    (5004, 'Northern Freight Motion Trainer', 3, 4, 3, 102, 'CONFIGURING', '2026-03-01 09:30:00'),
    (5005, 'Defence Portable Convoy Trainer', 4, 4, 5, 105, 'PLANNED', '2026-03-12 13:00:00'),
    (5006, 'Maple Auto Civic Display', 5, 1, 2, 101, 'DEPLOYED', '2026-01-20 08:45:00');

-- Sample data for PROJECT_OPTION_SELECTION (14 records).
INSERT INTO PROJECT_OPTION_SELECTION (project_id, option_id, option_value_id, selected_text) VALUES
    (5001, 1, 1001, NULL),
    (5001, 2, 1003, NULL),
    (5001, 103, 1107, NULL),
    (5002, 3, 1006, NULL),
    (5002, 104, 1109, NULL),
    (5003, 5, 1011, NULL),
    (5003, 103, 1107, NULL),
    (5004, 4, 1009, NULL),
    (5004, 102, 1104, NULL),
    (5005, 6, 1014, NULL),
    (5005, 105, 1111, NULL),
    (5006, 3, 1007, NULL),
    (5006, 101, 1102, NULL),
    (5002, 106, NULL, 'fr-CA');

-- Sample data for DOCUMENT (10 records).
INSERT INTO DOCUMENT (document_id, item_id, document_code, title, description, status, created_by, created_at) VALUES
    (2001, 1, 'CAM-OPS', 'Camry Operating Manual', 'Operating instructions for the Camry trainer.', 'ACTIVE', 2, '2026-01-20 09:00:00'),
    (2002, 2, 'CIV-OPS', 'Civic Operating Manual', 'Operating instructions for Civic powertrains.', 'ACTIVE', 5, '2026-01-21 09:00:00'),
    (2003, 3, 'F150-LOAD', 'F-150 Payload Guide', 'Payload setup and safety instructions.', 'ACTIVE', 2, '2026-01-22 09:00:00'),
    (2004, 4, 'FORM-WX', 'Formula Weather Guide', 'Weather package operating guidance.', 'ACTIVE', 5, '2026-01-23 09:00:00'),
    (2005, 5, 'ARM-MSN', 'Armoured Mission Guide', 'Mission scenario and safety guidance.', 'ACTIVE', 2, '2026-01-24 09:00:00'),
    (2101, 101, 'DESK-SET', 'Desktop Platform Setup', 'Display and control setup instructions.', 'ACTIVE', 5, '2026-01-25 09:00:00'),
    (2102, 102, 'CMP-MOT', 'Compact Motion Setup', 'Compact motion calibration instructions.', 'ACTIVE', 2, '2026-01-26 09:00:00'),
    (2103, 103, 'FULL-MOT', 'Full-Motion Setup', 'Full-motion calibration and safety instructions.', 'ACTIVE', 5, '2026-01-27 09:00:00'),
    (2104, 104, 'VR-SET', 'VR Platform Setup', 'VR headset and tracking setup instructions.', 'ACTIVE', 2, '2026-01-28 09:00:00'),
    (2105, 105, 'PORT-PWR', 'Portable Platform Power Guide', 'Portable unit power instructions.', 'DRAFT', 5, '2026-01-29 09:00:00');

-- Sample data for DOCUMENT_ROW (30 records).
INSERT INTO DOCUMENT_ROW (row_id, document_id, parent_row_id, row_type, content, row_order, condition_expression, is_active) VALUES
    (20011, 2001, NULL, 'HEADER', 'Camry Operating Manual', 1.0, NULL, 1),
    (20012, 2001, 20011, 'TEXT', 'Review the prerequisites for Camry Operating Manual.', 2.0, 'Transmission = ''Automatic''', 1),
    (20013, 2001, 20011, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1),
    (20021, 2002, NULL, 'HEADER', 'Civic Operating Manual', 1.0, NULL, 1),
    (20022, 2002, 20021, 'TEXT', 'Review the prerequisites for Civic Operating Manual.', 2.0, NULL, 1),
    (20023, 2002, 20021, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1),
    (20031, 2003, NULL, 'HEADER', 'F-150 Payload Guide', 1.0, NULL, 1),
    (20032, 2003, 20031, 'TEXT', 'Review the prerequisites for F-150 Payload Guide.', 2.0, NULL, 1),
    (20033, 2003, 20031, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1),
    (20041, 2004, NULL, 'HEADER', 'Formula Weather Guide', 1.0, NULL, 1),
    (20042, 2004, 20041, 'TEXT', 'Review the prerequisites for Formula Weather Guide.', 2.0, 'Weather Package = ''Rain''', 1),
    (20043, 2004, 20041, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1),
    (20051, 2005, NULL, 'HEADER', 'Armoured Mission Guide', 1.0, NULL, 1),
    (20052, 2005, 20051, 'TEXT', 'Review the prerequisites for Armoured Mission Guide.', 2.0, NULL, 1),
    (20053, 2005, 20051, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1),
    (21011, 2101, NULL, 'HEADER', 'Desktop Platform Setup', 1.0, NULL, 1),
    (21012, 2101, 21011, 'TEXT', 'Review the prerequisites for Desktop Platform Setup.', 2.0, NULL, 1),
    (21013, 2101, 21011, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1),
    (21021, 2102, NULL, 'HEADER', 'Compact Motion Setup', 1.0, NULL, 1),
    (21022, 2102, 21021, 'TEXT', 'Review the prerequisites for Compact Motion Setup.', 2.0, NULL, 1),
    (21023, 2102, 21021, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1),
    (21031, 2103, NULL, 'HEADER', 'Full-Motion Setup', 1.0, NULL, 1),
    (21032, 2103, 21031, 'TEXT', 'Review the prerequisites for Full-Motion Setup.', 2.0, 'Degrees of Freedom = ''6-DOF''', 1),
    (21033, 2103, 21031, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1),
    (21041, 2104, NULL, 'HEADER', 'VR Platform Setup', 1.0, NULL, 1),
    (21042, 2104, 21041, 'TEXT', 'Review the prerequisites for VR Platform Setup.', 2.0, NULL, 1),
    (21043, 2104, 21041, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1),
    (21051, 2105, NULL, 'HEADER', 'Portable Platform Power Guide', 1.0, NULL, 1),
    (21052, 2105, 21051, 'TEXT', 'Review the prerequisites for Portable Platform Power Guide.', 2.0, NULL, 1),
    (21053, 2105, 21051, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL, 1);

-- Sample data for DOCUMENT_VERSION (12 records).
INSERT INTO DOCUMENT_VERSION (version_id, document_id, version_number, status, release_id, created_by, created_at, submitted_at, approved_at) VALUES
    (3001, 2001, 1, 'APPROVED', 'REL-CAM-001', 2, '2026-02-02 09:00:00', '2026-02-03 09:00:00', '2026-02-04 14:00:00'),
    (3002, 2001, 2, 'DRAFT', NULL, 2, '2026-04-10 09:00:00', NULL, NULL),
    (3003, 2002, 1, 'APPROVED', 'REL-CIV-001', 5, '2026-02-12 09:00:00', '2026-02-13 09:00:00', '2026-02-14 15:00:00'),
    (3004, 2002, 2, 'SUBMITTED', NULL, 5, '2026-03-15 09:00:00', '2026-03-16 09:00:00', NULL),
    (3005, 2003, 1, 'APPROVED', 'REL-F150-001', 2, '2026-03-04 09:00:00', '2026-03-05 09:00:00', '2026-03-06 11:00:00'),
    (3006, 2004, 1, 'APPROVED', 'REL-FORM-001', 5, '2026-03-08 09:00:00', '2026-03-09 09:00:00', '2026-03-10 10:00:00'),
    (3007, 2005, 1, 'APPROVED', 'REL-ARM-001', 2, '2026-03-18 09:00:00', '2026-03-19 09:00:00', '2026-03-20 16:00:00'),
    (3101, 2101, 1, 'APPROVED', 'REL-DESK-001', 5, '2026-02-19 09:00:00', '2026-02-20 09:00:00', '2026-02-21 09:30:00'),
    (3102, 2102, 1, 'APPROVED', 'REL-CMP-001', 2, '2026-03-01 09:00:00', '2026-03-02 09:00:00', '2026-03-03 12:00:00'),
    (3103, 2103, 1, 'APPROVED', 'REL-FULL-001', 5, '2026-02-06 09:00:00', '2026-02-07 09:00:00', '2026-02-08 13:00:00'),
    (3104, 2104, 1, 'APPROVED', 'REL-VR-001', 2, '2026-02-15 09:00:00', '2026-02-16 09:00:00', '2026-02-17 10:00:00'),
    (3105, 2105, 1, 'REJECTED', NULL, 5, '2026-04-04 09:00:00', '2026-04-05 09:00:00', NULL);

-- Sample data for VERSION_ROW (36 records).
INSERT INTO VERSION_ROW (version_row_id, version_id, source_row_id, parent_version_row_id, row_type, content, row_order, condition_expression) VALUES
    (30011, 3001, 20011, NULL, 'HEADER', 'Camry Operating Manual', 1.0, NULL),
    (30012, 3001, 20012, 30011, 'TEXT', 'Review the prerequisites for Camry Operating Manual.', 2.0, 'Transmission = ''Automatic'''),
    (30013, 3001, 20013, 30011, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (30021, 3002, 20011, NULL, 'HEADER', 'Camry Operating Manual', 1.0, NULL),
    (30022, 3002, 20012, 30021, 'TEXT', 'Review the prerequisites for Camry Operating Manual.', 2.0, 'Transmission = ''Automatic'''),
    (30023, 3002, 20013, 30021, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (30031, 3003, 20021, NULL, 'HEADER', 'Civic Operating Manual', 1.0, NULL),
    (30032, 3003, 20022, 30031, 'TEXT', 'Review the prerequisites for Civic Operating Manual.', 2.0, NULL),
    (30033, 3003, 20023, 30031, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (30041, 3004, 20021, NULL, 'HEADER', 'Civic Operating Manual', 1.0, NULL),
    (30042, 3004, 20022, 30041, 'TEXT', 'Review the prerequisites for Civic Operating Manual.', 2.0, NULL),
    (30043, 3004, 20023, 30041, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (30051, 3005, 20031, NULL, 'HEADER', 'F-150 Payload Guide', 1.0, NULL),
    (30052, 3005, 20032, 30051, 'TEXT', 'Review the prerequisites for F-150 Payload Guide.', 2.0, NULL),
    (30053, 3005, 20033, 30051, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (30061, 3006, 20041, NULL, 'HEADER', 'Formula Weather Guide', 1.0, NULL),
    (30062, 3006, 20042, 30061, 'TEXT', 'Review the prerequisites for Formula Weather Guide.', 2.0, 'Weather Package = ''Rain'''),
    (30063, 3006, 20043, 30061, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (30071, 3007, 20051, NULL, 'HEADER', 'Armoured Mission Guide', 1.0, NULL),
    (30072, 3007, 20052, 30071, 'TEXT', 'Review the prerequisites for Armoured Mission Guide.', 2.0, NULL),
    (30073, 3007, 20053, 30071, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (31011, 3101, 21011, NULL, 'HEADER', 'Desktop Platform Setup', 1.0, NULL),
    (31012, 3101, 21012, 31011, 'TEXT', 'Review the prerequisites for Desktop Platform Setup.', 2.0, NULL),
    (31013, 3101, 21013, 31011, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (31021, 3102, 21021, NULL, 'HEADER', 'Compact Motion Setup', 1.0, NULL),
    (31022, 3102, 21022, 31021, 'TEXT', 'Review the prerequisites for Compact Motion Setup.', 2.0, NULL),
    (31023, 3102, 21023, 31021, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (31031, 3103, 21031, NULL, 'HEADER', 'Full-Motion Setup', 1.0, NULL),
    (31032, 3103, 21032, 31031, 'TEXT', 'Review the prerequisites for Full-Motion Setup.', 2.0, 'Degrees of Freedom = ''6-DOF'''),
    (31033, 3103, 21033, 31031, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (31041, 3104, 21041, NULL, 'HEADER', 'VR Platform Setup', 1.0, NULL),
    (31042, 3104, 21042, 31041, 'TEXT', 'Review the prerequisites for VR Platform Setup.', 2.0, NULL),
    (31043, 3104, 21043, 31041, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL),
    (31051, 3105, 21051, NULL, 'HEADER', 'Portable Platform Power Guide', 1.0, NULL),
    (31052, 3105, 21052, 31051, 'TEXT', 'Review the prerequisites for Portable Platform Power Guide.', 2.0, NULL),
    (31053, 3105, 21053, 31051, 'ACTION', 'Complete the safety and setup checklist.', 3.0, NULL);

-- Sample data for DOCUMENT_LOCK (5 records).
INSERT INTO DOCUMENT_LOCK (document_id, locked_by, locked_at, expires_at) VALUES
    (2001, 2, '2026-08-12 09:00:00', '2026-08-12 12:00:00'),
    (2002, 5, '2026-08-12 09:15:00', '2026-08-12 12:15:00'),
    (2003, 2, '2026-08-12 10:00:00', '2026-08-12 13:00:00'),
    (2103, 5, '2026-08-12 10:30:00', '2026-08-12 13:30:00'),
    (2104, 2, '2026-08-12 11:00:00', '2026-08-12 14:00:00');

-- Sample data for CHANGE_LOG (10 records).
INSERT INTO CHANGE_LOG (change_id, version_id, source_row_id, changed_by, change_type, old_value, new_value, changed_at) VALUES
    (4001, 3001, 20012, 2, 'EDIT', 'Maximum speed is 90 km/h.', 'Maximum speed is 100 km/h.', '2026-02-02 10:00:00'),
    (4002, 3001, 20013, 2, 'ADD', NULL, 'Confirm emergency-stop operation.', '2026-02-02 10:20:00'),
    (4003, 3003, 20022, 5, 'EDIT', 'Check fuel level.', 'Check powertrain energy level.', '2026-02-11 09:30:00'),
    (4004, 3004, 20023, 5, 'REORDER', 'Order 2.00', 'Order 3.00', '2026-03-15 14:00:00'),
    (4005, 3005, 20032, 2, 'EDIT', 'Set payload.', 'Verify selected payload mode.', '2026-03-04 11:15:00'),
    (4006, 3006, 20042, 5, 'EDIT', 'Select weather.', 'Select the approved weather package.', '2026-03-08 12:00:00'),
    (4007, 3007, 20052, 2, 'ADD', NULL, 'Review mission safety boundaries.', '2026-03-18 10:30:00'),
    (4008, 3101, 21012, 5, 'EDIT', 'Connect display.', 'Connect and calibrate the display.', '2026-02-19 13:00:00'),
    (4009, 3103, 21032, 2, 'EDIT', 'Inspect platform.', 'Inspect all motion-platform actuators.', '2026-02-06 09:00:00'),
    (4010, 3105, 21052, 5, 'DELETE', 'Use legacy battery adapter.', NULL, '2026-04-04 15:00:00');

-- Sample data for APPROVAL_TASK (11 records).
INSERT INTO APPROVAL_TASK (approval_id, version_id, reviewer_id, status, comments, assigned_at, reviewed_at) VALUES
    (50001, 3001, 3, 'APPROVED', 'Safety details verified.', '2026-02-03 09:00:00', '2026-02-04 14:00:00'),
    (50002, 3003, 6, 'APPROVED', 'Approved for hybrid and electric variants.', '2026-02-13 09:00:00', '2026-02-14 15:00:00'),
    (50003, 3004, 3, 'PENDING', NULL, '2026-03-16 09:00:00', NULL),
    (50004, 3005, 6, 'APPROVED', 'Payload instructions are complete.', '2026-03-05 09:00:00', '2026-03-06 11:00:00'),
    (50005, 3006, 3, 'APPROVED', 'Racing controls verified.', '2026-03-09 09:00:00', '2026-03-10 10:00:00'),
    (50006, 3007, 6, 'APPROVED', 'Mission safety review complete.', '2026-03-19 09:00:00', '2026-03-20 16:00:00'),
    (50007, 3101, 3, 'APPROVED', 'Display setup verified.', '2026-02-20 09:00:00', '2026-02-21 09:30:00'),
    (50008, 3102, 6, 'APPROVED', 'Motion limits verified.', '2026-03-02 09:00:00', '2026-03-03 12:00:00'),
    (50009, 3103, 3, 'APPROVED', 'Full-motion calibration accepted.', '2026-02-07 09:00:00', '2026-02-08 13:00:00'),
    (50010, 3104, 6, 'APPROVED', 'VR setup accepted.', '2026-02-16 09:00:00', '2026-02-17 10:00:00'),
    (50011, 3105, 3, 'REJECTED', 'Battery adapter section must be rewritten.', '2026-04-05 09:00:00', '2026-04-06 16:00:00');

-- Sample data for PROJECT_DOCUMENT_VERSION (10 records).
INSERT INTO PROJECT_DOCUMENT_VERSION (project_id, version_id, handbook_order) VALUES
    (5001, 3001, 1),
    (5001, 3103, 2),
    (5002, 3003, 1),
    (5002, 3104, 2),
    (5003, 3006, 1),
    (5003, 3103, 2),
    (5004, 3005, 1),
    (5004, 3102, 2),
    (5006, 3003, 1),
    (5006, 3101, 2);

-- Sample data for NOTIFICATION (10 records).
INSERT INTO NOTIFICATION (notification_id, user_id, event_type, message, is_read, created_at) VALUES
    (6001, 1, 'PROJECT_READY', 'Project 5003 is ready for handbook generation.', 0, '2026-03-11 09:00:00'),
    (6002, 2, 'VERSION_APPROVED', 'Version 3001 was approved.', 1, '2026-02-04 14:05:00'),
    (6003, 3, 'REVIEW_ASSIGNED', 'Version 3004 requires your review.', 0, '2026-03-16 09:05:00'),
    (6004, 5, 'VERSION_APPROVED', 'Version 3003 was approved.', 1, '2026-02-14 15:05:00'),
    (6005, 6, 'REVIEW_ASSIGNED', 'Version 3007 requires your review.', 1, '2026-03-19 09:05:00'),
    (6006, 1, 'PROJECT_DEPLOYED', 'Project 5001 was deployed.', 0, '2026-04-01 10:00:00'),
    (6007, 4, 'LOCK_EXPIRES', 'Document 2003 lock expires soon.', 0, '2026-08-12 12:30:00'),
    (6008, 2, 'VERSION_REJECTED', 'Version 3105 requires revision.', 0, '2026-04-06 16:05:00'),
    (6009, 3, 'REVIEW_COMPLETED', 'Your review for version 3001 was recorded.', 1, '2026-02-04 14:10:00'),
    (6010, 5, 'CONTENT_CHANGED', 'A row in document 2002 was edited.', 0, '2026-03-15 14:05:00');

-- SECTION 4: SAMPLE BUSINESS QUERIES
-- Q01 Objective: List every application role and the number of active users assigned to it.
SELECT r.role_name,
       COUNT(u.user_id) AS active_user_count
FROM APP_ROLE AS r
LEFT JOIN APP_USER AS u
       ON r.role_id = u.role_id
      AND u.status = 'ACTIVE'
GROUP BY r.role_id, r.role_name
ORDER BY active_user_count DESC, r.role_name;

-- Q02 Objective: Display active products that can currently be selected for a project.
SELECT p.product_id, ci.name AS product_name, p.family,
       p.vehicle_type, p.model_year, p.product_type
FROM PRODUCT AS p
INNER JOIN CONFIGURABLE_ITEM AS ci
        ON p.product_id = ci.item_id
WHERE ci.status = 'ACTIVE'
ORDER BY p.family, ci.name;

-- Q03 Objective: Show each simulator platform and how many configuration options it provides.
SELECT pf.platform_id, ci.name AS platform_name,
       pf.technology_level, COUNT(co.option_id) AS option_count
FROM PLATFORM AS pf
INNER JOIN CONFIGURABLE_ITEM AS ci
        ON pf.platform_id = ci.item_id
LEFT JOIN CONFIGURATION_OPTION AS co
       ON pf.platform_id = co.item_id
GROUP BY pf.platform_id, ci.name, pf.technology_level
ORDER BY option_count DESC, platform_name;

-- Q04 Objective: List every configuration option and its currently selectable values.
SELECT ci.name AS configurable_item, co.option_name,
       ov.option_value_id, ov.value_text
FROM CONFIGURABLE_ITEM AS ci
INNER JOIN CONFIGURATION_OPTION AS co
        ON ci.item_id = co.item_id
INNER JOIN OPTION_VALUE AS ov
        ON co.option_id = ov.option_id
WHERE ci.status = 'ACTIVE'
  AND ov.is_active = 1
ORDER BY ci.name, co.option_name, ov.value_text;

-- Q05 Objective: Produce a management summary of each project, including client, owner, product, and platform.
SELECT pr.project_id, pr.project_name, c.client_name,
       u.full_name AS project_owner,
       product_item.name AS product_name,
       platform_item.name AS platform_name,
       pr.status
FROM PROJECT AS pr
INNER JOIN CLIENT AS c
        ON pr.client_id = c.client_id
INNER JOIN APP_USER AS u
        ON pr.owner_user_id = u.user_id
INNER JOIN CONFIGURABLE_ITEM AS product_item
        ON pr.product_id = product_item.item_id
INNER JOIN CONFIGURABLE_ITEM AS platform_item
        ON pr.platform_id = platform_item.item_id
ORDER BY pr.created_at DESC;

-- Q06 Objective: Display the value selected for each option of each project (catalog or free text).
SELECT pr.project_id, pr.project_name,
       co.option_name,
       COALESCE(ov.value_text, pos.selected_text) AS selected_value
FROM PROJECT AS pr
INNER JOIN PROJECT_OPTION_SELECTION AS pos
        ON pr.project_id = pos.project_id
INNER JOIN CONFIGURATION_OPTION AS co
        ON pos.option_id = co.option_id
LEFT JOIN OPTION_VALUE AS ov
       ON pos.option_value_id = ov.option_value_id
ORDER BY pr.project_id, co.option_name;

-- Q07 Objective: Find projects with more than two configured options.
SELECT pr.project_id, pr.project_name,
       COUNT(pos.option_id) AS selected_value_count
FROM PROJECT AS pr
INNER JOIN PROJECT_OPTION_SELECTION AS pos
        ON pr.project_id = pos.project_id
GROUP BY pr.project_id, pr.project_name
HAVING COUNT(pos.option_id) > 2
ORDER BY selected_value_count DESC;

-- Q08 Objective: Compare total and deployed project counts for every client.
SELECT c.client_id, c.client_name,
       COUNT(pr.project_id) AS total_projects,
       SUM(CASE WHEN pr.status = 'DEPLOYED' THEN 1 ELSE 0 END) AS deployed_projects
FROM CLIENT AS c
LEFT JOIN PROJECT AS pr
       ON c.client_id = pr.client_id
GROUP BY c.client_id, c.client_name
ORDER BY total_projects DESC, c.client_name;

-- Q09 Objective: Identify products used by the largest number of projects.
SELECT p.product_id, ci.name AS product_name,
       COUNT(pr.project_id) AS project_count
FROM PRODUCT AS p
INNER JOIN CONFIGURABLE_ITEM AS ci
        ON p.product_id = ci.item_id
LEFT JOIN PROJECT AS pr
       ON p.product_id = pr.product_id
GROUP BY p.product_id, ci.name
ORDER BY project_count DESC, product_name;

-- Q10 Objective: Measure how often each product-platform combination is used.
SELECT product_item.name AS product_name,
       platform_item.name AS platform_name,
       COUNT(*) AS combination_count
FROM PROJECT AS pr
INNER JOIN CONFIGURABLE_ITEM AS product_item
        ON pr.product_id = product_item.item_id
INNER JOIN CONFIGURABLE_ITEM AS platform_item
        ON pr.platform_id = platform_item.item_id
GROUP BY product_item.name, platform_item.name
ORDER BY combination_count DESC, product_name, platform_name;

-- Q11 Objective: Show every configurable item and the number of reusable documents it owns.
SELECT ci.item_id, ci.item_type, ci.name,
       COUNT(d.document_id) AS document_count
FROM CONFIGURABLE_ITEM AS ci
LEFT JOIN DOCUMENT AS d
       ON ci.item_id = d.item_id
GROUP BY ci.item_id, ci.item_type, ci.name
ORDER BY ci.item_type, ci.name;

-- Q12 Objective: Display the current document hierarchy by pairing child rows with their parent section.
SELECT d.document_code, child.row_id, child.row_type,
       parent.content AS parent_section,
       child.content, child.row_order
FROM DOCUMENT_ROW AS child
INNER JOIN DOCUMENT AS d
        ON child.document_id = d.document_id
LEFT JOIN DOCUMENT_ROW AS parent
       ON child.parent_row_id = parent.row_id
WHERE child.is_active = 1
ORDER BY d.document_code, child.row_order;

-- Q13 Objective: Display the complete version history for each document.
SELECT d.document_code, d.title, dv.version_number,
       dv.status, dv.release_id, dv.created_at,
       creator.full_name AS created_by
FROM DOCUMENT AS d
INNER JOIN DOCUMENT_VERSION AS dv
        ON d.document_id = dv.document_id
INNER JOIN APP_USER AS creator
        ON dv.created_by = creator.user_id
ORDER BY d.document_code, dv.version_number DESC;

-- Q14 Objective: Return only the latest version of every document.
WITH latest_version AS (
    SELECT document_id, MAX(version_number) AS latest_number
    FROM DOCUMENT_VERSION
    GROUP BY document_id
)
SELECT d.document_code, d.title,
       dv.version_id, dv.version_number, dv.status
FROM DOCUMENT AS d
INNER JOIN latest_version AS lv
        ON d.document_id = lv.document_id
INNER JOIN DOCUMENT_VERSION AS dv
        ON lv.document_id = dv.document_id
       AND lv.latest_number = dv.version_number
ORDER BY d.document_code;

-- Q15 Objective: Show submitted versions that still have a pending approval task.
SELECT at.approval_id, dv.version_id, d.document_code,
       reviewer.full_name AS reviewer, at.assigned_at
FROM APPROVAL_TASK AS at
INNER JOIN DOCUMENT_VERSION AS dv
        ON at.version_id = dv.version_id
INNER JOIN DOCUMENT AS d
        ON dv.document_id = d.document_id
INNER JOIN APP_USER AS reviewer
        ON at.reviewer_id = reviewer.user_id
WHERE dv.status = 'SUBMITTED'
  AND at.status = 'PENDING'
ORDER BY at.assigned_at;

-- Q16 Objective: Summarize each reviewer's completed and pending workload.
SELECT u.user_id, u.full_name,
       COUNT(at.approval_id) AS assigned_reviews,
       SUM(CASE WHEN at.status = 'PENDING' THEN 1 ELSE 0 END) AS pending_reviews,
       SUM(CASE WHEN at.status = 'APPROVED' THEN 1 ELSE 0 END) AS approved_reviews,
       SUM(CASE WHEN at.status = 'REJECTED' THEN 1 ELSE 0 END) AS rejected_reviews
FROM APP_USER AS u
INNER JOIN APPROVAL_TASK AS at
        ON u.user_id = at.reviewer_id
GROUP BY u.user_id, u.full_name
ORDER BY pending_reviews DESC, assigned_reviews DESC;

-- Q17 Objective: Calculate the percentage of versions approved for each document.
SELECT d.document_code, d.title,
       COUNT(dv.version_id) AS total_versions,
       SUM(CASE WHEN dv.status = 'APPROVED' THEN 1 ELSE 0 END) AS approved_versions,
       ROUND(100.0 * SUM(CASE WHEN dv.status = 'APPROVED' THEN 1 ELSE 0 END)
             / COUNT(dv.version_id), 1) AS approval_percentage
FROM DOCUMENT AS d
INNER JOIN DOCUMENT_VERSION AS dv
        ON d.document_id = dv.document_id
GROUP BY d.document_id, d.document_code, d.title
ORDER BY approval_percentage DESC, d.document_code;

-- Q18 Objective: Find documents that do not yet have an approved released version.
SELECT d.document_id, d.document_code, d.title
FROM DOCUMENT AS d
WHERE NOT EXISTS (
    SELECT 1
    FROM DOCUMENT_VERSION AS dv
    WHERE dv.document_id = d.document_id
      AND dv.status = 'APPROVED'
      AND dv.release_id IS NOT NULL
)
ORDER BY d.document_code;

-- Q19 Objective: Summarize audit activity by user and change type.
SELECT u.full_name, cl.change_type,
       COUNT(*) AS change_count
FROM CHANGE_LOG AS cl
INNER JOIN APP_USER AS u
        ON cl.changed_by = u.user_id
GROUP BY u.user_id, u.full_name, cl.change_type
ORDER BY change_count DESC, u.full_name;

-- Q20 Objective: List documents that are currently locked and identify the lock holder.
SELECT d.document_code, d.title,
       u.full_name AS locked_by,
       dl.locked_at, dl.expires_at
FROM DOCUMENT_LOCK AS dl
INNER JOIN DOCUMENT AS d
        ON dl.document_id = d.document_id
INNER JOIN APP_USER AS u
        ON dl.locked_by = u.user_id
ORDER BY dl.expires_at;

-- Q21 Objective: Count unread notifications for every active user.
SELECT u.user_id, u.full_name,
       COUNT(n.notification_id) AS unread_notification_count
FROM APP_USER AS u
LEFT JOIN NOTIFICATION AS n
       ON u.user_id = n.user_id
      AND n.is_read = 0
WHERE u.status = 'ACTIVE'
GROUP BY u.user_id, u.full_name
ORDER BY unread_notification_count DESC, u.full_name;

-- Q22 Objective: Generate the ordered list of released documents in each project handbook.
SELECT pr.project_id, pr.project_name,
       pdv.handbook_order, d.document_code, d.title,
       dv.version_number, dv.release_id
FROM PROJECT AS pr
INNER JOIN PROJECT_DOCUMENT_VERSION AS pdv
        ON pr.project_id = pdv.project_id
INNER JOIN DOCUMENT_VERSION AS dv
        ON pdv.version_id = dv.version_id
INNER JOIN DOCUMENT AS d
        ON dv.document_id = d.document_id
WHERE dv.status = 'APPROVED'
  AND dv.release_id IS NOT NULL
ORDER BY pr.project_id, pdv.handbook_order;

-- Q23 Objective: Find projects that do not yet have any document version assigned to their handbook.
SELECT pr.project_id, pr.project_name, pr.status
FROM PROJECT AS pr
LEFT JOIN PROJECT_DOCUMENT_VERSION AS pdv
       ON pr.project_id = pdv.project_id
WHERE pdv.project_id IS NULL
ORDER BY pr.project_id;

-- Q24 Objective: Show conditional version content that may be included at runtime for each project.
SELECT pr.project_id, pr.project_name,
       d.document_code, vr.row_order,
       vr.content, vr.condition_expression
FROM PROJECT AS pr
INNER JOIN PROJECT_DOCUMENT_VERSION AS pdv
        ON pr.project_id = pdv.project_id
INNER JOIN DOCUMENT_VERSION AS dv
        ON pdv.version_id = dv.version_id
INNER JOIN DOCUMENT AS d
        ON dv.document_id = d.document_id
INNER JOIN VERSION_ROW AS vr
        ON dv.version_id = vr.version_id
WHERE vr.condition_expression IS NOT NULL
ORDER BY pr.project_id, pdv.handbook_order, vr.row_order;

-- Q25 Objective: Rank clients by the number of projects they have commissioned.
WITH client_project_count AS (
    SELECT c.client_id, c.client_name,
           COUNT(pr.project_id) AS project_count
    FROM CLIENT AS c
    LEFT JOIN PROJECT AS pr
           ON c.client_id = pr.client_id
    GROUP BY c.client_id, c.client_name
)
SELECT client_id, client_name, project_count,
       RANK() OVER (ORDER BY project_count DESC) AS project_rank
FROM client_project_count
ORDER BY project_rank, client_name;

-- END OF DELIVERABLE 2
