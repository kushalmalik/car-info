-- ============================================================================
-- CARINFO: AUTOMOTIVE COMPARISON & DISCOVERY PLATFORM
-- Complete MySQL 8.0+ Workbench Script (Phases 1, 2, 3 & 4 Combined)
-- ============================================================================

DROP DATABASE IF EXISTS carinfo_comparison_db;
CREATE DATABASE carinfo_comparison_db;
USE carinfo_comparison_db;

-- ============================================================================
-- SECTION 1: 11 BCNF CORE TABLES (PHASE 2 & PHASE 3)
-- ============================================================================

-- 1. USER_ACCOUNT TABLE
CREATE TABLE user_account (
    UserID       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    FirstName    VARCHAR(60)     NOT NULL CHECK (TRIM(FirstName) != ''),
    LastName     VARCHAR(60)     NOT NULL CHECK (TRIM(LastName) != ''),
    Email        VARCHAR(254)    NOT NULL UNIQUE CHECK (TRIM(Email) != ''),
    PasswordHash VARCHAR(255)    NOT NULL CHECK (TRIM(PasswordHash) != ''),
    DateJoined   DATE            NOT NULL DEFAULT (CURRENT_DATE)
);

-- 2. USER_PHONE TABLE (1NF Resolution of Multivalued Phone)
CREATE TABLE user_phone (
    UserID      BIGINT UNSIGNED NOT NULL,
    PhoneNumber VARCHAR(20)     NOT NULL CHECK (TRIM(PhoneNumber) != ''),
    PhoneType   VARCHAR(20)     NOT NULL DEFAULT 'Primary'
                CHECK (PhoneType IN ('Primary', 'Alternate')),
    PRIMARY KEY (UserID, PhoneNumber),
    CONSTRAINT uq_user_phone_number UNIQUE (PhoneNumber),
    CONSTRAINT fk_phone_user FOREIGN KEY (UserID) REFERENCES user_account (UserID)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- 3. BRAND TABLE
CREATE TABLE brand (
    BrandID         BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT PRIMARY KEY,
    Name            VARCHAR(100)      NOT NULL UNIQUE CHECK (TRIM(Name) != ''),
    OriginCountry   VARCHAR(80)       NOT NULL CHECK (TRIM(OriginCountry) != ''),
    EstablishedYear SMALLINT UNSIGNED NOT NULL CHECK (EstablishedYear >= 1880)
);

-- 4. BODY_TYPE TABLE
CREATE TABLE body_type (
    TypeID       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    CategoryName VARCHAR(50)     NOT NULL UNIQUE CHECK (TRIM(CategoryName) != ''),
    Description  VARCHAR(300)    NULL
);

-- 5. CAR_MODEL TABLE
CREATE TABLE car_model (
    ModelID    BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT PRIMARY KEY,
    BrandID    BIGINT UNSIGNED   NOT NULL,
    TypeID     BIGINT UNSIGNED   NOT NULL,
    ModelName  VARCHAR(120)      NOT NULL CHECK (TRIM(ModelName) != ''),
    LaunchYear SMALLINT UNSIGNED NOT NULL CHECK (LaunchYear >= 1900),
    BasePrice  DECIMAL(12,2)     NOT NULL CHECK (BasePrice > 0),
    CONSTRAINT uq_brand_model_name UNIQUE (BrandID, ModelName),
    CONSTRAINT fk_model_brand FOREIGN KEY (BrandID) REFERENCES brand (BrandID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_model_body_type FOREIGN KEY (TypeID) REFERENCES body_type (TypeID)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 6. CAR_VARIANT TABLE
CREATE TABLE car_variant (
    VariantID       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    ModelID         BIGINT UNSIGNED NOT NULL,
    VariantName     VARCHAR(120)    NOT NULL CHECK (TRIM(VariantName) != ''),
    ExShowroomPrice DECIMAL(12,2)   NOT NULL CHECK (ExShowroomPrice > 0),
    FuelType        VARCHAR(20)     NOT NULL
                    CHECK (FuelType IN ('Petrol', 'Diesel', 'EV', 'Hybrid', 'CNG')),
    Transmission    VARCHAR(20)     NOT NULL
                    CHECK (Transmission IN ('Manual', 'Automatic', 'AMT', 'CVT', 'DCT')),
    CONSTRAINT uq_model_variant_name UNIQUE (ModelID, VariantName),
    CONSTRAINT fk_variant_model FOREIGN KEY (ModelID) REFERENCES car_model (ModelID)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 7. ENGINE_SPEC TABLE (1:1 with CarVariant)
CREATE TABLE engine_spec (
    EngineID       BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT PRIMARY KEY,
    VariantID      BIGINT UNSIGNED   NOT NULL UNIQUE,
    DisplacementCC SMALLINT UNSIGNED NULL CHECK (DisplacementCC IS NULL OR DisplacementCC > 0),
    MaxPower       VARCHAR(60)       NOT NULL CHECK (TRIM(MaxPower) != ''),
    MaxTorque      VARCHAR(60)       NOT NULL CHECK (TRIM(MaxTorque) != ''),
    Cylinders      TINYINT UNSIGNED  NULL CHECK (Cylinders IS NULL OR Cylinders >= 1),
    CONSTRAINT fk_engine_variant FOREIGN KEY (VariantID) REFERENCES car_variant (VariantID)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- 8. CAR_IMAGE TABLE (Weak Entity)
CREATE TABLE car_image (
    VariantID   BIGINT UNSIGNED   NOT NULL,
    ImageNumber SMALLINT UNSIGNED NOT NULL CHECK (ImageNumber >= 1),
    ImageURL    VARCHAR(500)      NOT NULL CHECK (TRIM(ImageURL) != ''),
    ImageType   VARCHAR(20)       NOT NULL CHECK (ImageType IN ('Interior', 'Exterior')),
    PRIMARY KEY (VariantID, ImageNumber),
    CONSTRAINT fk_image_variant FOREIGN KEY (VariantID) REFERENCES car_variant (VariantID)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- 9. REVIEW TABLE
CREATE TABLE review (
    ReviewID    BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT PRIMARY KEY,
    UserID      BIGINT UNSIGNED  NOT NULL,
    VariantID   BIGINT UNSIGNED  NOT NULL,
    RatingValue TINYINT UNSIGNED NOT NULL CHECK (RatingValue BETWEEN 1 AND 5),
    CommentText TEXT             NOT NULL CHECK (CHAR_LENGTH(TRIM(CommentText)) > 0),
    Timestamp   DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_user_variant_review UNIQUE (UserID, VariantID),
    CONSTRAINT fk_review_user FOREIGN KEY (UserID) REFERENCES user_account (UserID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_review_variant FOREIGN KEY (VariantID) REFERENCES car_variant (VariantID)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 10. COMPARISON_SESSION TABLE
CREATE TABLE comparison_session (
    SessionID   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    UserID      BIGINT UNSIGNED NULL,
    SessionDate DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    IPAddress   VARCHAR(45)     NOT NULL CHECK (TRIM(IPAddress) != ''),
    CONSTRAINT fk_session_user FOREIGN KEY (UserID) REFERENCES user_account (UserID)
        ON DELETE SET NULL ON UPDATE CASCADE
);

-- 11. COMPARISON_ITEM TABLE (M:N Bridge)
CREATE TABLE comparison_item (
    SessionID     BIGINT UNSIGNED  NOT NULL,
    VariantID     BIGINT UNSIGNED  NOT NULL,
    PositionIndex TINYINT UNSIGNED NOT NULL CHECK (PositionIndex BETWEEN 1 AND 4),
    PRIMARY KEY (SessionID, VariantID),
    CONSTRAINT uq_session_position_slot UNIQUE (SessionID, PositionIndex),
    CONSTRAINT fk_comp_item_session FOREIGN KEY (SessionID) REFERENCES comparison_session (SessionID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_comp_item_variant FOREIGN KEY (VariantID) REFERENCES car_variant (VariantID)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ============================================================================
-- SECTION 2: SUPPORTING AUDIT & REPORTING TABLES (PHASE 4)
-- ============================================================================

CREATE TABLE IF NOT EXISTS catalog_valuation_audit (
    AuditID              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    VariantID            BIGINT UNSIGNED NOT NULL,
    FullVehicleTitle     VARCHAR(260)    NOT NULL,
    ExShowroomPrice      DECIMAL(12,2)   NOT NULL,
    EstimatedOnRoadPrice DECIMAL(12,2)   NOT NULL,
    PriceSegment         VARCHAR(30)     NOT NULL,
    GeneratedAt          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_val_audit_variant FOREIGN KEY (VariantID) REFERENCES car_variant (VariantID)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS variant_quality_alert (
    AlertID       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    VariantID     BIGINT UNSIGNED NOT NULL UNIQUE,
    VehicleTitle  VARCHAR(260)    NOT NULL,
    ReviewCount   INT UNSIGNED    NOT NULL,
    AverageRating DECIMAL(3,2)    NOT NULL,
    AlertStatus   VARCHAR(40)     NOT NULL,
    FlaggedAt     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_alert_variant FOREIGN KEY (VariantID) REFERENCES car_variant (VariantID)
        ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS variant_price_history (
    HistoryID     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    VariantID     BIGINT UNSIGNED NOT NULL,
    OldPrice      DECIMAL(12,2)   NOT NULL,
    NewPrice      DECIMAL(12,2)   NOT NULL,
    PercentChange DECIMAL(6,2)    NOT NULL,
    ChangedAt     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ChangedBy     VARCHAR(100)    NOT NULL,
    CONSTRAINT fk_price_hist_variant FOREIGN KEY (VariantID) REFERENCES car_variant (VariantID)
        ON DELETE CASCADE
);

-- ============================================================================
-- SECTION 3: SAMPLE RECORDS INSERTION (PHASE 3)
-- ============================================================================

INSERT INTO user_account (FirstName, LastName, Email, PasswordHash, DateJoined) VALUES
('Aarav', 'Sharma', 'aarav.sharma@example.com', 'sha256$9f86d081884c7d65', '2026-08-14'),
('Priya', 'Nair',   'priya.nair@example.com',   'sha256$4b227777d4dd1fc6', '2026-09-02'),
('Rohan', 'Verma',  'rohan.verma@example.com',  'sha256$ef2d127de37b942b', '2026-09-19');

INSERT INTO user_phone (UserID, PhoneNumber, PhoneType) VALUES
(1, '+91-9876543210', 'Primary'),
(1, '+91-9811223344', 'Alternate'),
(2, '+91-9900112233', 'Primary'),
(3, '+91-9765432109', 'Primary');

INSERT INTO brand (Name, OriginCountry, EstablishedYear) VALUES
('Tata Motors', 'India', 1945),
('Hyundai', 'South Korea', 1967),
('Honda', 'Japan', 1948);

INSERT INTO body_type (CategoryName, Description) VALUES
('SUV', 'Sport Utility Vehicle with high ground clearance and upright stance'),
('Sedan', 'Three-box passenger car with separate engine, cabin, and trunk'),
('Hatchback', 'Compact two-box car with a rear tailgate opening upward');

INSERT INTO car_model (BrandID, TypeID, ModelName, LaunchYear, BasePrice) VALUES
(1, 1, 'Nexon', 2017, 799990.00),
(2, 1, 'Creta', 2015, 1099900.00),
(3, 2, 'City',  1998, 1182000.00);

INSERT INTO car_variant (ModelID, VariantName, ExShowroomPrice, FuelType, Transmission) VALUES
(1, 'Fearless+ S DT Petrol', 1359990.00, 'Petrol', 'DCT'),
(1, 'Empowered+ LR EV',      1699000.00, 'EV',     'Automatic'),
(2, 'SX(O) Turbo Petrol',    1999900.00, 'Petrol', 'DCT'),
(3, 'ZX e:HEV Hybrid',       2055000.00, 'Hybrid', 'CVT');

INSERT INTO engine_spec (VariantID, DisplacementCC, MaxPower, MaxTorque, Cylinders) VALUES
(1, 1199, '118 bhp @ 5500 rpm',   '170 Nm @ 1750 rpm',        3),
(2, NULL, '143 bhp (PMSM Motor)', '215 Nm @ 0 rpm',           NULL),
(3, 1482, '158 bhp @ 5500 rpm',   '253 Nm @ 1500 rpm',        4),
(4, 1498, '125 bhp (Combined)',   '253 Nm (Electric Assist)', 4);

INSERT INTO car_image (VariantID, ImageNumber, ImageURL, ImageType) VALUES
(1, 1, 'https://cdn.carinfo.in/nexon/fearless_ext_1.jpg',     'Exterior'),
(1, 2, 'https://cdn.carinfo.in/nexon/fearless_int_1.jpg',     'Interior'),
(2, 1, 'https://cdn.carinfo.in/nexon_ev/empowered_ext_1.jpg', 'Exterior'),
(3, 1, 'https://cdn.carinfo.in/creta/sxo_ext_1.jpg',          'Exterior');

INSERT INTO review (UserID, VariantID, RatingValue, CommentText, Timestamp) VALUES
(1, 1, 5, 'Refined 7-speed DCT and strong build quality for highway drives.', '2026-10-05 14:20:00'),
(2, 2, 4, 'Silent EV pickup and 350+ km real-world range in city traffic.',    '2026-10-08 18:45:00'),
(3, 3, 5, 'Punchy turbo-petrol engine with feature-rich cabin and ADAS.',      '2026-10-12 10:15:00');

INSERT INTO comparison_session (UserID, SessionDate, IPAddress) VALUES
(1,    '2026-10-15 11:05:00', '103.21.244.12'),
(NULL, '2026-10-16 16:40:00', '49.36.112.88');

INSERT INTO comparison_item (SessionID, VariantID, PositionIndex) VALUES
(1, 1, 1),
(1, 3, 2),
(2, 2, 1),
(2, 4, 2);

-- ============================================================================
-- SECTION 4: STORED PROGRAMS — 2 CURSORS, 2 PROCEDURES, 2 FUNCTIONS, 2 TRIGGERS
-- ============================================================================

DELIMITER $$

-- 1. CURSOR PROGRAM 1: Catalog On-Road Valuation & Market Tier Report
DROP PROCEDURE IF EXISTS sp_generate_catalog_valuation_report$$
CREATE PROCEDURE sp_generate_catalog_valuation_report(OUT p_processed_count INT)
BEGIN
    DECLARE v_done         INT DEFAULT 0;
    DECLARE v_variant_id   BIGINT UNSIGNED;
    DECLARE v_full_title   VARCHAR(260);
    DECLARE v_ex_price     DECIMAL(12,2);
    DECLARE v_fuel         VARCHAR(20);
    DECLARE v_onroad_price DECIMAL(12,2);
    DECLARE v_segment      VARCHAR(30);
    DECLARE v_err_msg      TEXT;

    DECLARE cur_variants CURSOR FOR
        SELECT v.VariantID,
               CONCAT(b.Name, ' ', m.ModelName, ' ', v.VariantName),
               v.ExShowroomPrice,
               v.FuelType
        FROM car_variant v
        JOIN car_model m ON v.ModelID = m.ModelID
        JOIN brand b     ON m.BrandID = b.BrandID
        ORDER BY v.VariantID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_err_msg;
    END;

    SET p_processed_count = 0;
    START TRANSACTION;
    DELETE FROM catalog_valuation_audit;

    OPEN cur_variants;
    read_loop: LOOP
        FETCH cur_variants INTO v_variant_id, v_full_title, v_ex_price, v_fuel;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        IF v_fuel = 'EV' THEN
            SET v_onroad_price = ROUND(v_ex_price * 1.05, 2);
        ELSEIF v_ex_price < 1500000.00 THEN
            SET v_onroad_price = ROUND(v_ex_price * 1.12, 2);
        ELSE
            SET v_onroad_price = ROUND(v_ex_price * 1.15, 2);
        END IF;

        IF v_onroad_price < 1600000.00 THEN
            SET v_segment = 'Value Segment';
        ELSEIF v_onroad_price <= 2100000.00 THEN
            SET v_segment = 'Mid-Premium Segment';
        ELSE
            SET v_segment = 'Executive Segment';
        END IF;

        INSERT INTO catalog_valuation_audit
            (VariantID, FullVehicleTitle, ExShowroomPrice, EstimatedOnRoadPrice, PriceSegment)
        VALUES
            (v_variant_id, v_full_title, v_ex_price, v_onroad_price, v_segment);

        SET p_processed_count = p_processed_count + 1;
    END LOOP;
    CLOSE cur_variants;

    COMMIT;
END$$

-- 2. CURSOR PROGRAM 2: Customer Review Quality Audit
DROP PROCEDURE IF EXISTS sp_flag_low_rated_variants$$
CREATE PROCEDURE sp_flag_low_rated_variants(
    IN  p_min_rating    DECIMAL(3,2),
    OUT p_flagged_count INT
)
BEGIN
    DECLARE v_done       INT DEFAULT 0;
    DECLARE v_variant_id BIGINT UNSIGNED;
    DECLARE v_title      VARCHAR(260);
    DECLARE v_rev_count  INT UNSIGNED;
    DECLARE v_avg_rating DECIMAL(3,2);
    DECLARE v_status     VARCHAR(40);

    DECLARE cur_review_audit CURSOR FOR
        SELECT v.VariantID,
               CONCAT(b.Name, ' ', m.ModelName, ' ', v.VariantName),
               COUNT(r.ReviewID),
               COALESCE(ROUND(AVG(r.RatingValue), 2), 0.00)
        FROM car_variant v
        JOIN car_model m   ON v.ModelID   = m.ModelID
        JOIN brand b       ON m.BrandID   = b.BrandID
        LEFT JOIN review r ON v.VariantID = r.VariantID
        GROUP BY v.VariantID, b.Name, m.ModelName, v.VariantName
        ORDER BY v.VariantID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_min_rating IS NULL OR p_min_rating < 1.00 OR p_min_rating > 5.00 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Threshold rating must be between 1.00 and 5.00.';
    END IF;

    SET p_flagged_count = 0;
    START TRANSACTION;
    DELETE FROM variant_quality_alert;

    OPEN cur_review_audit;
    audit_loop: LOOP
        FETCH cur_review_audit INTO v_variant_id, v_title, v_rev_count, v_avg_rating;
        IF v_done = 1 THEN
            LEAVE audit_loop;
        END IF;

        IF v_rev_count = 0 THEN
            SET v_status = 'No User Reviews Yet';
            INSERT INTO variant_quality_alert
                (VariantID, VehicleTitle, ReviewCount, AverageRating, AlertStatus)
            VALUES
                (v_variant_id, v_title, v_rev_count, v_avg_rating, v_status);
            SET p_flagged_count = p_flagged_count + 1;
        ELSEIF v_avg_rating < p_min_rating THEN
            SET v_status = 'Below Editorial Benchmark';
            INSERT INTO variant_quality_alert
                (VariantID, VehicleTitle, ReviewCount, AverageRating, AlertStatus)
            VALUES
                (v_variant_id, v_title, v_rev_count, v_avg_rating, v_status);
            SET p_flagged_count = p_flagged_count + 1;
        END IF;
    END LOOP;
    CLOSE cur_review_audit;

    COMMIT;
END$$

-- 3. STORED PROCEDURE 1: Atomic Comparison Session & Slot Allocation
DROP PROCEDURE IF EXISTS sp_add_variant_to_comparison$$
CREATE PROCEDURE sp_add_variant_to_comparison(
    INOUT p_session_id    BIGINT UNSIGNED,
    IN    p_user_id       BIGINT UNSIGNED,
    IN    p_ip_address    VARCHAR(45),
    IN    p_variant_id    BIGINT UNSIGNED,
    OUT   p_assigned_slot TINYINT UNSIGNED,
    OUT   p_status_msg    VARCHAR(120)
)
BEGIN
    DECLARE v_variant_exists INT DEFAULT 0;
    DECLARE v_already_added  INT DEFAULT 0;
    DECLARE v_next_slot      TINYINT UNSIGNED;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT COUNT(*) INTO v_variant_exists
    FROM car_variant
    WHERE VariantID = p_variant_id;

    IF v_variant_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Selected car variant does not exist in catalog.';
    END IF;

    START TRANSACTION;

    IF p_session_id IS NULL OR p_session_id = 0 THEN
        INSERT INTO comparison_session (UserID, IPAddress)
        VALUES (p_user_id, COALESCE(NULLIF(TRIM(p_ip_address), ''), '127.0.0.1'));
        SET p_session_id = LAST_INSERT_ID();
    END IF;

    SELECT COUNT(*) INTO v_already_added
    FROM comparison_item
    WHERE SessionID = p_session_id AND VariantID = p_variant_id;

    IF v_already_added > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Variant is already present in this comparison session.';
    END IF;

    SELECT COALESCE(MAX(PositionIndex), 0) + 1 INTO v_next_slot
    FROM comparison_item
    WHERE SessionID = p_session_id;

    IF v_next_slot > 4 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Comparison session already has maximum 4 vehicles.';
    END IF;

    INSERT INTO comparison_item (SessionID, VariantID, PositionIndex)
    VALUES (p_session_id, p_variant_id, v_next_slot);

    SET p_assigned_slot = v_next_slot;
    SET p_status_msg = CONCAT('Added variant to Session #', p_session_id, ' at Slot ', v_next_slot);

    COMMIT;
END$$

-- 4. STORED PROCEDURE 2: Transactional Variant & 1:1 Powertrain Onboarding
DROP PROCEDURE IF EXISTS sp_register_variant_with_engine$$
CREATE PROCEDURE sp_register_variant_with_engine(
    IN  p_model_id        BIGINT UNSIGNED,
    IN  p_variant_name    VARCHAR(120),
    IN  p_price           DECIMAL(12,2),
    IN  p_fuel_type       VARCHAR(20),
    IN  p_transmission    VARCHAR(20),
    IN  p_displacement_cc SMALLINT UNSIGNED,
    IN  p_max_power       VARCHAR(60),
    IN  p_max_torque      VARCHAR(60),
    IN  p_cylinders       TINYINT UNSIGNED,
    OUT p_new_variant_id  BIGINT UNSIGNED,
    OUT p_new_engine_id   BIGINT UNSIGNED
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_price IS NULL OR p_price <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Ex-showroom price must be strictly positive.';
    END IF;

    START TRANSACTION;

    INSERT INTO car_variant (ModelID, VariantName, ExShowroomPrice, FuelType, Transmission)
    VALUES (p_model_id, TRIM(p_variant_name), p_price, p_fuel_type, p_transmission);
    SET p_new_variant_id = LAST_INSERT_ID();

    INSERT INTO engine_spec (VariantID, DisplacementCC, MaxPower, MaxTorque, Cylinders)
    VALUES (p_new_variant_id, p_displacement_cc, TRIM(p_max_power), TRIM(p_max_torque), p_cylinders);
    SET p_new_engine_id = LAST_INSERT_ID();

    COMMIT;
END$$

-- 5. STORED FUNCTION 1: Fuel- & Bracket-Aware On-Road Price Calculator
DROP FUNCTION IF EXISTS fn_calculate_onroad_price$$
CREATE FUNCTION fn_calculate_onroad_price(
    p_ex_showroom DECIMAL(12,2),
    p_fuel_type   VARCHAR(20)
)
RETURNS DECIMAL(12,2)
DETERMINISTIC
NO SQL
BEGIN
    DECLARE v_tax_rate  DECIMAL(5,4);
    DECLARE v_insurance DECIMAL(10,2);

    IF p_ex_showroom IS NULL OR p_ex_showroom <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid ex-showroom price passed to fn_calculate_onroad_price.';
    END IF;

    IF UPPER(TRIM(p_fuel_type)) = 'EV' THEN
        SET v_tax_rate = 0.0100;
    ELSEIF UPPER(TRIM(p_fuel_type)) IN ('HYBRID', 'CNG') THEN
        SET v_tax_rate = 0.0800;
    ELSEIF p_ex_showroom < 1500000.00 THEN
        SET v_tax_rate = 0.1000;
    ELSE
        SET v_tax_rate = 0.1300;
    END IF;

    SET v_insurance = ROUND(p_ex_showroom * 0.0350, 2) + 5000.00;
    RETURN ROUND(p_ex_showroom + (p_ex_showroom * v_tax_rate) + v_insurance, 2);
END$$

-- 6. STORED FUNCTION 2: Variant Mean User Rating Lookup
DROP FUNCTION IF EXISTS fn_get_variant_avg_rating$$
CREATE FUNCTION fn_get_variant_avg_rating(p_variant_id BIGINT UNSIGNED)
RETURNS DECIMAL(3,2)
READS SQL DATA
BEGIN
    DECLARE v_variant_count INT DEFAULT 0;
    DECLARE v_avg           DECIMAL(3,2);

    IF p_variant_id IS NULL OR p_variant_id = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'VariantID must be a valid positive integer.';
    END IF;

    SELECT COUNT(*) INTO v_variant_count
    FROM car_variant
    WHERE VariantID = p_variant_id;

    IF v_variant_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Referenced VariantID does not exist.';
    END IF;

    SELECT COALESCE(ROUND(AVG(RatingValue), 2), 0.00)
    INTO v_avg
    FROM review
    WHERE VariantID = p_variant_id;

    RETURN v_avg;
END$$

-- 7. TRIGGER 1: EV vs. ICE Powertrain Integrity Trigger (BEFORE INSERT)
DROP TRIGGER IF EXISTS trg_validate_engine_spec_before_insert$$
CREATE TRIGGER trg_validate_engine_spec_before_insert
BEFORE INSERT ON engine_spec
FOR EACH ROW
BEGIN
    DECLARE v_fuel_type VARCHAR(20);

    SELECT FuelType INTO v_fuel_type
    FROM car_variant
    WHERE VariantID = NEW.VariantID;

    IF v_fuel_type = 'EV' THEN
        IF NEW.DisplacementCC IS NOT NULL OR NEW.Cylinders IS NOT NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Business Rule Violation: EV variants must have NULL DisplacementCC and Cylinders.';
        END IF;
    ELSE
        IF NEW.DisplacementCC IS NULL OR NEW.Cylinders IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Business Rule Violation: Non-EV variants require positive DisplacementCC and Cylinders.';
        END IF;
    END IF;
END$$

-- 8. TRIGGER 2: Automated Ex-Showroom Price Revision Audit Trigger (AFTER UPDATE)
DROP TRIGGER IF EXISTS trg_audit_variant_price_after_update$$
CREATE TRIGGER trg_audit_variant_price_after_update
AFTER UPDATE ON car_variant
FOR EACH ROW
BEGIN
    DECLARE v_pct_change DECIMAL(6,2);

    IF OLD.ExShowroomPrice <> NEW.ExShowroomPrice THEN
        SET v_pct_change = ROUND(((NEW.ExShowroomPrice - OLD.ExShowroomPrice) / OLD.ExShowroomPrice) * 100, 2);

        INSERT INTO variant_price_history
            (VariantID, OldPrice, NewPrice, PercentChange, ChangedBy)
        VALUES
            (NEW.VariantID, OLD.ExShowroomPrice, NEW.ExShowroomPrice, v_pct_change, CURRENT_USER());
    END IF;
END$$

DELIMITER ;

-- ============================================================================
-- SECTION 5: VERIFICATION QUERIES & STORED PROGRAM EXECUTIONS (PHASE 3 & 4)
-- ============================================================================

-- Verify all 14 tables
SHOW TABLES;

-- Phase 3 Join 1: Full Vehicle Catalog & Powertrain View
SELECT b.Name AS Brand, bt.CategoryName AS BodyType, m.ModelName AS Model,
       v.VariantName AS Variant, v.FuelType, v.ExShowroomPrice,
       COALESCE(CAST(e.DisplacementCC AS CHAR), 'EV') AS CC, e.MaxPower
FROM brand b
JOIN car_model m   ON b.BrandID   = m.BrandID
JOIN body_type bt  ON m.TypeID    = bt.TypeID
JOIN car_variant v ON m.ModelID   = v.ModelID
JOIN engine_spec e ON v.VariantID = e.VariantID
ORDER BY v.ExShowroomPrice;

-- Phase 3 Join 2: Comparison Session Breakdown Including Guests
SELECT cs.SessionID,
       COALESCE(CONCAT(u.FirstName, ' ', u.LastName), CONCAT('Guest (', cs.IPAddress, ')')) AS UserOrGuest,
       ci.PositionIndex AS Slot,
       CONCAT(b.Name, ' ', m.ModelName, ' ', v.VariantName) AS ComparedVehicle
FROM comparison_session cs
LEFT JOIN user_account u  ON cs.UserID    = u.UserID
JOIN comparison_item ci   ON cs.SessionID = ci.SessionID
JOIN car_variant v        ON ci.VariantID = v.VariantID
JOIN car_model m          ON v.ModelID    = m.ModelID
JOIN brand b              ON m.BrandID    = b.BrandID
ORDER BY cs.SessionID, ci.PositionIndex;

-- Execute Cursor 1
CALL sp_generate_catalog_valuation_report(@total_variants);
SELECT @total_variants AS VariantsProcessed;
SELECT * FROM catalog_valuation_audit;

-- Execute Cursor 2
CALL sp_flag_low_rated_variants(4.50, @alerts_created);
SELECT @alerts_created AS TotalQualityAlerts;
SELECT * FROM variant_quality_alert;

-- Execute Procedure 1
SET @sess_id = NULL;
CALL sp_add_variant_to_comparison(@sess_id, 2, '103.45.88.19', 1, @slot1, @msg1);
CALL sp_add_variant_to_comparison(@sess_id, 2, '103.45.88.19', 4, @slot2, @msg2);
SELECT @sess_id AS ActiveSessionID, @slot1 AS FirstSlot, @msg1 AS Msg1, @slot2 AS SecondSlot, @msg2 AS Msg2;

-- Execute Procedure 2
CALL sp_register_variant_with_engine(
    2, 'SX Tech IVT Petrol', 1749000.00, 'Petrol', 'CVT',
    1497, '113 bhp @ 6300 rpm', '144 Nm @ 4500 rpm', 4,
    @created_vid, @created_eid
);
SELECT @created_vid AS NewVariantID, @created_eid AS NewEngineID;

-- Execute Functions 1 & 2
SELECT v.VariantID,
       CONCAT(b.Name, ' ', m.ModelName, ' ', v.VariantName) AS Vehicle,
       v.FuelType,
       v.ExShowroomPrice,
       fn_calculate_onroad_price(v.ExShowroomPrice, v.FuelType) AS EstimatedOnRoad,
       fn_get_variant_avg_rating(v.VariantID) AS AvgUserRating
FROM car_variant v
JOIN car_model m ON v.ModelID = m.ModelID
JOIN brand b     ON m.BrandID = b.BrandID
ORDER BY v.VariantID;

-- Execute Trigger 2 (Price Audit Update)
UPDATE car_variant SET ExShowroomPrice = 1389990.00 WHERE VariantID = 1;
SELECT * FROM variant_price_history;