-- ============================================================
--  UNIFINA GROUP — HR ATTENDANCE MANAGEMENT SYSTEM
--  Microsoft SQL Server | Enterprise Financial Services Company
--  Branches: Cairo HQ (Maadi) & New Cairo Branch
--  Business Lines: Investment Management | Home Financing | Equipment Leasing | Insurance
-- ============================================================

USE master;
GO

IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'unifina_group')
    CREATE DATABASE unifina_group;
GO
USE unifina_group;
GO

-- ============================================================
-- TABLE: branches
-- ============================================================
IF OBJECT_ID('branches','U') IS NOT NULL DROP TABLE branches;
CREATE TABLE branches (
    branch_id       INT IDENTITY(1,1) PRIMARY KEY,
    branch_name     NVARCHAR(100) NOT NULL,
    branch_code     NVARCHAR(10)  NOT NULL UNIQUE,
    city            NVARCHAR(50)  NOT NULL,
    address         NVARCHAR(255),
    phone           NVARCHAR(20),
    email           NVARCHAR(100),
    floors          TINYINT DEFAULT 5,
    capacity        INT,                          -- Max headcount
    established     DATE,
    is_hq           BIT DEFAULT 0
);

INSERT INTO branches (branch_name, branch_code, city, address, phone, email, floors, capacity, established, is_hq) VALUES
(N'UNIFINA Group — Cairo HQ',         N'CAI-HQ', N'Cairo',     N'15 El-Lasilky St, Maadi, Cairo',          N'0225209000', N'hq@unifina.com.eg',       6, 220, '2012-01-15', 1),
(N'UNIFINA Group — New Cairo Branch', N'NCA-BR', N'New Cairo', N'Building 7, Southern 90th St, New Cairo', N'0225509100', N'newcairo@unifina.com.eg', 5, 180, '2016-06-01', 0);
GO


-- ============================================================
-- TABLE: departments
-- ============================================================
IF OBJECT_ID('departments','U') IS NOT NULL DROP TABLE departments;
CREATE TABLE departments (
    department_id   INT IDENTITY(1,1) PRIMARY KEY,
    name            NVARCHAR(100) NOT NULL,
    division        NVARCHAR(50)  NOT NULL
                        CHECK (division IN ('Investment Management','Home Financing','Equipment Leasing','Insurance','Corporate')),
    branch_id       INT NOT NULL,
    floor_number    TINYINT,
    wing            NVARCHAR(10),
    manager_id      INT NULL,
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
);
GO


-- ============================================================
-- TABLE: employees
-- ============================================================
IF OBJECT_ID('employees','U') IS NOT NULL DROP TABLE employees;
CREATE TABLE employees (
    employee_id          INT IDENTITY(1,1) PRIMARY KEY,
    first_name           NVARCHAR(50)  NOT NULL,
    last_name            NVARCHAR(50)  NOT NULL,
    email                NVARCHAR(100) NOT NULL UNIQUE,
    phone                NVARCHAR(20),
    department_id        INT,
    branch_id            INT NOT NULL,
    job_title            NVARCHAR(100),
    employment_type      NVARCHAR(20) DEFAULT 'Full-Time'
                             CHECK (employment_type IN ('Full-Time','Part-Time','Contractor')),
    salary               DECIMAL(10,2),
    hire_date            DATE,
    birth_date           DATE,
    gender               NVARCHAR(10) NOT NULL
                             CHECK (gender IN ('Male','Female')),
    national_id          NVARCHAR(20) UNIQUE,
    address              NVARCHAR(255),
    status               NVARCHAR(20) DEFAULT 'Active'
                             CHECK (status IN ('Active','Inactive','On Leave')),
    work_arrangement     NVARCHAR(20) DEFAULT 'On-Site'
                             CHECK (work_arrangement IN ('On-Site','Remote','Hybrid')),
    remote_days_per_week TINYINT DEFAULT 0,       -- 0=fully on-site, 5=fully remote
    FOREIGN KEY (department_id) REFERENCES departments(department_id),
    FOREIGN KEY (branch_id)     REFERENCES branches(branch_id)
);
GO


-- ============================================================
-- TABLE: rfid_cards
-- ============================================================
IF OBJECT_ID('rfid_cards','U') IS NOT NULL DROP TABLE rfid_cards;
CREATE TABLE rfid_cards (
    card_id         INT IDENTITY(1,1) PRIMARY KEY,
    card_uid        NVARCHAR(50) NOT NULL UNIQUE,
    employee_id     INT UNIQUE,
    issued_date     DATE NOT NULL,
    expiry_date     AS DATEADD(YEAR, 3, issued_date) PERSISTED,  -- computed column
    is_active       BIT DEFAULT 1,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
);
GO


-- ============================================================
-- TABLE: shifts
-- ============================================================
IF OBJECT_ID('shifts','U') IS NOT NULL DROP TABLE shifts;
CREATE TABLE shifts (
    shift_id        INT IDENTITY(1,1) PRIMARY KEY,
    shift_name      NVARCHAR(50) NOT NULL,
    start_time      TIME NOT NULL,
    end_time        TIME NOT NULL,
    break_minutes   INT DEFAULT 60,
    applicable_to   NVARCHAR(20) DEFAULT 'All'
                        CHECK (applicable_to IN ('On-Site','Remote','All'))
);
GO


-- ============================================================
-- TABLE: employee_shifts
-- ============================================================
IF OBJECT_ID('employee_shifts','U') IS NOT NULL DROP TABLE employee_shifts;
CREATE TABLE employee_shifts (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    employee_id     INT,
    shift_id        INT,
    effective_from  DATE NOT NULL,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id),
    FOREIGN KEY (shift_id)    REFERENCES shifts(shift_id)
);
GO


-- ============================================================
-- TABLE: attendance
-- ============================================================
IF OBJECT_ID('attendance','U') IS NOT NULL DROP TABLE attendance;
CREATE TABLE attendance (
    attendance_id   INT IDENTITY(1,1) PRIMARY KEY,
    employee_id     INT NOT NULL,
    card_uid        NVARCHAR(50),
    scan_time       DATETIME NOT NULL,
    scan_type       NVARCHAR(20) NOT NULL
                        CHECK (scan_type IN ('Check-In','Check-Out')),
    reader_location NVARCHAR(100) DEFAULT 'Main Entrance',
    scan_source     NVARCHAR(20) DEFAULT 'RFID'
                        CHECK (scan_source IN ('RFID','System','Manual')),
    attendance_type NVARCHAR(20) DEFAULT 'On-Site'
                        CHECK (attendance_type IN ('On-Site','Work-From-Home')),
    status          NVARCHAR(20) DEFAULT 'On Time'
                        CHECK (status IN ('On Time','Late','Early Leave','Absent')),
    notes           NVARCHAR(255),
    branch_id       INT,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id),
    FOREIGN KEY (branch_id)   REFERENCES branches(branch_id)
);
GO


-- ============================================================
-- TABLE: work_from_home_requests
-- ============================================================
IF OBJECT_ID('work_from_home_requests','U') IS NOT NULL DROP TABLE work_from_home_requests;
CREATE TABLE work_from_home_requests (
    wfh_id          INT IDENTITY(1,1) PRIMARY KEY,
    employee_id     INT NOT NULL,
    request_date    DATE NOT NULL,
    reason          NVARCHAR(MAX),
    status          NVARCHAR(20) DEFAULT 'Pending'
                        CHECK (status IN ('Pending','Approved','Rejected')),
    reviewed_by     INT NULL,
    requested_at    DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id),
    FOREIGN KEY (reviewed_by) REFERENCES employees(employee_id)
);
GO


-- ============================================================
-- TABLE: leave_types
-- ============================================================
IF OBJECT_ID('leave_types','U') IS NOT NULL DROP TABLE leave_types;
CREATE TABLE leave_types (
    leave_type_id     INT IDENTITY(1,1) PRIMARY KEY,
    type_name         NVARCHAR(50) NOT NULL,
    max_days_per_year INT DEFAULT 14,
    is_paid           BIT DEFAULT 1
);
GO


-- ============================================================
-- TABLE: leave_requests
-- ============================================================
IF OBJECT_ID('leave_requests','U') IS NOT NULL DROP TABLE leave_requests;
CREATE TABLE leave_requests (
    leave_id        INT IDENTITY(1,1) PRIMARY KEY,
    employee_id     INT NOT NULL,
    leave_type_id   INT NOT NULL,
    start_date      DATE NOT NULL,
    end_date        DATE NOT NULL,
    total_days      INT,
    reason          NVARCHAR(MAX),
    status          NVARCHAR(20) DEFAULT 'Pending'
                        CHECK (status IN ('Pending','Approved','Rejected')),
    reviewed_by     INT NULL,
    requested_at    DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (employee_id)   REFERENCES employees(employee_id),
    FOREIGN KEY (leave_type_id) REFERENCES leave_types(leave_type_id),
    FOREIGN KEY (reviewed_by)   REFERENCES employees(employee_id)
);
GO


-- ============================================================
-- TABLE: payroll
-- ============================================================
IF OBJECT_ID('payroll','U') IS NOT NULL DROP TABLE payroll;
CREATE TABLE payroll (
    payroll_id      INT IDENTITY(1,1) PRIMARY KEY,
    employee_id     INT NOT NULL,
    month           TINYINT NOT NULL,
    year            SMALLINT NOT NULL,            -- SQL Server has no YEAR type; use SMALLINT
    base_salary     DECIMAL(10,2),
    overtime_hours  DECIMAL(5,2) DEFAULT 0,
    overtime_pay    DECIMAL(10,2) DEFAULT 0,
    deductions      DECIMAL(10,2) DEFAULT 0,
    net_salary      DECIMAL(10,2),
    paid_on         DATE,
    status          NVARCHAR(20) DEFAULT 'Pending'
                        CHECK (status IN ('Pending','Paid')),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
);
GO


-- ============================================================
-- TABLE: rfid_unknown_scans
-- ============================================================
IF OBJECT_ID('rfid_unknown_scans','U') IS NOT NULL DROP TABLE rfid_unknown_scans;
CREATE TABLE rfid_unknown_scans (
    scan_id         INT IDENTITY(1,1) PRIMARY KEY,
    card_uid        NVARCHAR(50) NOT NULL,
    scan_time       DATETIME NOT NULL,
    reader_location NVARCHAR(100),
    branch_id       INT,
    flagged         BIT DEFAULT 1,
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
);
GO


-- ============================================================
-- TABLE: rfid_scan_log
-- ============================================================
IF OBJECT_ID('rfid_scan_log','U') IS NOT NULL DROP TABLE rfid_scan_log;
CREATE TABLE rfid_scan_log (
    log_id          BIGINT IDENTITY(1,1) PRIMARY KEY,
    card_uid        NVARCHAR(50) NOT NULL,
    scan_time       DATETIME NOT NULL DEFAULT GETDATE(),
    reader_location NVARCHAR(100),
    branch_id       INT,
    resolved        BIT DEFAULT 0
);
CREATE INDEX idx_card_uid  ON rfid_scan_log (card_uid);
CREATE INDEX idx_scan_time ON rfid_scan_log (scan_time);
GO


-- ============================================================
-- STORED PROCEDURE: sp_process_rfid_scan
-- ============================================================
IF OBJECT_ID('sp_process_rfid_scan','P') IS NOT NULL DROP PROCEDURE sp_process_rfid_scan;
GO

CREATE PROCEDURE sp_process_rfid_scan
    @p_card_uid   NVARCHAR(50),
    @p_location   NVARCHAR(100),
    @p_branch_id  INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_employee_id  INT         = NULL;
    DECLARE @v_card_active  BIT         = 0;
    DECLARE @v_last_type    NVARCHAR(20) = NULL;
    DECLARE @v_new_type     NVARCHAR(20);
    DECLARE @v_shift_start  TIME;
    DECLARE @v_shift_end    TIME;
    DECLARE @v_late_cutoff  TIME;
    DECLARE @v_att_status   NVARCHAR(20) = 'On Time';
    DECLARE @v_now          DATETIME    = GETDATE();

    -- 1. Log the raw scan
    INSERT INTO rfid_scan_log (card_uid, scan_time, reader_location, branch_id)
    VALUES (@p_card_uid, @v_now, @p_location, @p_branch_id);

    -- 2. Look up employee & card status
    SELECT TOP 1
        @v_employee_id = rc.employee_id,
        @v_card_active = rc.is_active
    FROM rfid_cards rc
    WHERE rc.card_uid = @p_card_uid;

    -- 3a. Unknown or inactive card
    IF @v_employee_id IS NULL OR @v_card_active = 0
    BEGIN
        INSERT INTO rfid_unknown_scans (card_uid, scan_time, reader_location, branch_id, flagged)
        VALUES (@p_card_uid, @v_now, @p_location, @p_branch_id, 1);

        UPDATE rfid_scan_log SET resolved = 1
        WHERE card_uid = @p_card_uid AND scan_time = @v_now;

        SELECT
            N'UNKNOWN_OR_INACTIVE' AS result,
            @p_card_uid            AS card_uid,
            NULL                   AS employee_id,
            @v_now                 AS scan_time;
    END
    ELSE
    BEGIN
        -- 3b. Determine Check-In vs Check-Out
        SELECT TOP 1 @v_last_type = a.scan_type
        FROM attendance a
        WHERE a.employee_id = @v_employee_id
          AND CAST(a.scan_time AS DATE) = CAST(@v_now AS DATE)
        ORDER BY a.scan_time DESC;

        IF @v_last_type IS NULL OR @v_last_type = 'Check-Out'
            SET @v_new_type = 'Check-In';
        ELSE
            SET @v_new_type = 'Check-Out';

        -- 3c. Attendance status
        IF @v_new_type = 'Check-In'
        BEGIN
            SELECT TOP 1 @v_shift_start = s.start_time
            FROM employee_shifts es
            JOIN shifts s ON es.shift_id = s.shift_id
            WHERE es.employee_id = @v_employee_id
            ORDER BY es.effective_from DESC;

            IF @v_shift_start IS NOT NULL
            BEGIN
                -- ADDTIME equivalent: DATEADD on a combined datetime, then extract time
                SET @v_late_cutoff = CAST(
                    DATEADD(MINUTE, 15,
                        CAST(CAST(@v_now AS DATE) AS DATETIME)
                        + CAST(@v_shift_start AS DATETIME)
                    ) AS TIME);
                IF CAST(@v_now AS TIME) > @v_late_cutoff
                    SET @v_att_status = 'Late';
            END
        END
        ELSE
        BEGIN
            SELECT TOP 1 @v_shift_end = s.end_time
            FROM employee_shifts es
            JOIN shifts s ON es.shift_id = s.shift_id
            WHERE es.employee_id = @v_employee_id
            ORDER BY es.effective_from DESC;

            IF @v_shift_end IS NOT NULL
            BEGIN
                SET @v_late_cutoff = CAST(
                    DATEADD(MINUTE, -30,
                        CAST(CAST(@v_now AS DATE) AS DATETIME)
                        + CAST(@v_shift_end AS DATETIME)
                    ) AS TIME);
                IF CAST(@v_now AS TIME) < @v_late_cutoff
                    SET @v_att_status = 'Early Leave';
            END
        END

        -- 3d. Insert attendance record
        INSERT INTO attendance
            (employee_id, card_uid, scan_time, scan_type, reader_location, scan_source, attendance_type, status, branch_id)
        VALUES
            (@v_employee_id, @p_card_uid, @v_now, @v_new_type, @p_location, 'RFID', 'On-Site', @v_att_status, @p_branch_id);

        -- 3e. Mark raw log resolved
        UPDATE rfid_scan_log SET resolved = 1
        WHERE card_uid = @p_card_uid AND scan_time = @v_now;

        -- 3f. Return result
        SELECT
            N'OK'           AS result,
            @p_card_uid     AS card_uid,
            @v_employee_id  AS employee_id,
            @v_new_type     AS scan_type,
            @v_att_status   AS status,
            @v_now          AS scan_time,
            @p_location     AS location;
    END
END;
GO


-- ============================================================
-- DATA: departments — Cairo HQ (branch_id = 1)
-- ============================================================
INSERT INTO departments (name, division, branch_id, floor_number, wing, manager_id) VALUES
(N'Executive & Strategy',        N'Corporate',             1, 6, N'A', NULL),
(N'Human Resources',             N'Corporate',             1, 1, N'A', NULL),
(N'Finance & Accounting',        N'Corporate',             1, 1, N'B', NULL),
(N'IT & Infrastructure',         N'Corporate',             1, 2, N'C', NULL),
(N'Legal & Compliance',          N'Corporate',             1, 2, N'A', NULL),
(N'Portfolio Management',        N'Investment Management', 1, 3, N'A', NULL),
(N'Research & Analysis',         N'Investment Management', 1, 3, N'B', NULL),
(N'Client Relations — Invest',   N'Investment Management', 1, 4, N'A', NULL),
(N'Mortgage Origination',        N'Home Financing',        1, 4, N'B', NULL),
(N'Mortgage Underwriting',       N'Home Financing',        1, 5, N'A', NULL),
(N'Loan Servicing',              N'Home Financing',        1, 5, N'B', NULL),
(N'Leasing Sales',               N'Equipment Leasing',     1, 5, N'C', NULL),
(N'Asset Management',            N'Equipment Leasing',     1, 6, N'B', NULL),
(N'Insurance Products',          N'Insurance',             1, 6, N'C', NULL),
(N'Claims & Risk',               N'Insurance',             1, 6, N'D', NULL);

-- New Cairo Branch (branch_id = 2)
INSERT INTO departments (name, division, branch_id, floor_number, wing, manager_id) VALUES
(N'Branch Operations',           N'Corporate',             2, 1, N'A', NULL),
(N'Branch HR & Admin',           N'Corporate',             2, 1, N'B', NULL),
(N'Branch IT Support',           N'Corporate',             2, 2, N'A', NULL),
(N'Investment Advisory',         N'Investment Management', 2, 2, N'B', NULL),
(N'Retail Investments',          N'Investment Management', 2, 3, N'A', NULL),
(N'Mortgage Sales — NC',         N'Home Financing',        2, 3, N'B', NULL),
(N'Property Valuation',          N'Home Financing',        2, 4, N'A', NULL),
(N'Leasing Advisory — NC',       N'Equipment Leasing',     2, 4, N'B', NULL),
(N'Insurance Sales — NC',        N'Insurance',             2, 5, N'A', NULL),
(N'Auto & Home Insurance',       N'Insurance',             2, 5, N'B', NULL);
GO


-- ============================================================
-- DATA: shifts
-- ============================================================
INSERT INTO shifts (shift_name, start_time, end_time, break_minutes, applicable_to) VALUES
(N'Standard Office',  '09:00:00', '17:00:00', 60, N'On-Site'),
(N'Early Shift',      '07:30:00', '15:30:00', 60, N'On-Site'),
(N'Evening Shift',    '13:00:00', '21:00:00', 60, N'On-Site'),
(N'Flexible Office',  '08:00:00', '18:00:00', 60, N'On-Site'),
(N'Remote Standard',  '09:00:00', '17:00:00', 60, N'Remote'),
(N'Remote Flexible',  '08:00:00', '18:00:00', 60, N'Remote');
GO


-- ============================================================
-- DATA: employees (50 employees)
-- ============================================================

-- NOTE: SET IDENTITY_INSERT is used per table when you need explicit IDs.
-- Here we rely on natural IDENTITY ordering matching the original IDs.

INSERT INTO employees (first_name, last_name, email, phone, department_id, branch_id, job_title, salary, hire_date, birth_date, gender, national_id, address, status, work_arrangement, remote_days_per_week) VALUES
-- dept 1: Executive & Strategy
(N'Tarek',   N'Mansour',    N'tarek.mansour@unifina.com.eg',     N'01001000001', 1,  1, N'CEO',                          85000.00, '2012-01-15', '1972-03-10', N'Male',   N'27203101234501', N'Cairo, Zamalek',    N'Active', N'On-Site', 0),
(N'Sherine', N'El-Masry',   N'sherine.elmasry@unifina.com.eg',   N'01001000002', 1,  1, N'COO',                          72000.00, '2013-05-01', '1975-08-22', N'Female', N'27508221234502', N'Cairo, Maadi',      N'Active', N'On-Site', 0),
(N'Hossam',  N'Badawi',     N'hossam.badawi@unifina.com.eg',     N'01001000003', 1,  1, N'Chief Strategy Officer',       65000.00, '2014-02-20', '1978-11-05', N'Male',   N'27811051234503', N'Cairo, New Cairo',  N'Active', N'Hybrid',  1),
-- dept 2: Human Resources
(N'Dina',    N'Kamel',      N'dina.kamel@unifina.com.eg',        N'01001000004', 2,  1, N'HR Director',                  35000.00, '2014-07-10', '1980-04-17', N'Female', N'28004171234504', N'Cairo, Heliopolis', N'Active', N'On-Site', 0),
(N'Omar',    N'Farag',      N'omar.farag@unifina.com.eg',        N'01001000005', 2,  1, N'HR Manager',                   22000.00, '2017-03-01', '1985-09-30', N'Male',   N'28509301234505', N'Cairo, Nasr City',  N'Active', N'Hybrid',  2),
(N'Amira',   N'Soliman',    N'amira.soliman@unifina.com.eg',     N'01001000006', 2,  1, N'Recruitment Specialist',       13500.00, '2020-06-15', '1994-02-12', N'Female', N'29402121234506', N'Giza, Dokki',       N'Active', N'Hybrid',  2),
(N'Kareem',  N'Abdalla',    N'kareem.abdalla@unifina.com.eg',    N'01001000007', 2,  1, N'HR Officer',                   11000.00, '2022-01-10', '1998-07-01', N'Male',   N'29807011234507', N'Cairo, Shubra',     N'Active', N'On-Site', 0),
-- dept 3: Finance & Accounting
(N'Walid',   N'Fouad',      N'walid.fouad@unifina.com.eg',       N'01001000008', 3,  1, N'CFO',                          68000.00, '2012-01-15', '1973-06-28', N'Male',   N'27306281234508', N'Cairo, Garden City',N'Active', N'On-Site', 0),
(N'Rania',   N'El-Sayed',   N'rania.elsayed@unifina.com.eg',     N'01001000009', 3,  1, N'Finance Manager',              30000.00, '2015-09-01', '1982-12-14', N'Female', N'28212141234509', N'Cairo, Heliopolis', N'Active', N'On-Site', 0),
(N'Hassan',  N'Gomaa',      N'hassan.gomaa@unifina.com.eg',      N'01001000010', 3,  1, N'Senior Accountant',            18500.00, '2018-04-15', '1989-03-22', N'Male',   N'28903221234510', N'Cairo, Nasr City',  N'Active', N'Hybrid',  1),
-- dept 4: IT & Infrastructure
(N'Mahmoud', N'Zahran',     N'mahmoud.zahran@unifina.com.eg',    N'01001000011', 4,  1, N'IT Director',                  40000.00, '2014-11-01', '1979-07-09', N'Male',   N'27907091234511', N'Cairo, Maadi',      N'Active', N'On-Site', 0),
(N'Layla',   N'Nour',       N'layla.nour@unifina.com.eg',        N'01001000012', 4,  1, N'Senior DevOps Engineer',       25000.00, '2019-02-18', '1991-05-15', N'Female', N'29105151234512', N'Cairo, New Cairo',  N'Active', N'Remote',  5),
(N'Bilal',   N'Khamis',     N'bilal.khamis@unifina.com.eg',      N'01001000013', 4,  1, N'Network Engineer',             18000.00, '2020-08-01', '1993-10-03', N'Male',   N'29310031234513', N'Giza, 6th October', N'Active', N'Hybrid',  3),
-- dept 5: Legal & Compliance
(N'Sara',    N'Hafez',      N'sara.hafez@unifina.com.eg',        N'01001000014', 5,  1, N'Chief Legal Officer',          58000.00, '2013-03-10', '1977-01-25', N'Female', N'27701251234514', N'Cairo, Zamalek',    N'Active', N'On-Site', 0),
(N'Ahmed',   N'El-Rashidy', N'ahmed.elrashidy@unifina.com.eg',   N'01001000015', 5,  1, N'Compliance Manager',           32000.00, '2016-07-20', '1983-04-11', N'Male',   N'28304111234515', N'Cairo, Maadi',      N'Active', N'On-Site', 0),
-- dept 6: Portfolio Management
(N'Yasmin',  N'Sherif',     N'yasmin.sherif@unifina.com.eg',     N'01001000016', 6,  1, N'Head of Portfolio Management', 52000.00, '2015-02-01', '1980-09-07', N'Female', N'28009071234516', N'Cairo, Zamalek',    N'Active', N'Hybrid',  1),
(N'Youssef', N'Tawfik',     N'youssef.tawfik@unifina.com.eg',   N'01001000017', 6,  1, N'Senior Portfolio Manager',     38000.00, '2017-06-12', '1986-02-18', N'Male',   N'28602181234517', N'Cairo, New Cairo',  N'Active', N'Hybrid',  2),
(N'Nour',    N'Ibrahim',    N'nour.ibrahim@unifina.com.eg',      N'01001000018', 6,  1, N'Portfolio Analyst',            22000.00, '2021-03-01', '1995-11-30', N'Female', N'29511301234518', N'Cairo, Heliopolis', N'Active', N'Hybrid',  2),
-- dept 7: Research & Analysis
(N'Mohamed', N'Shalaby',    N'mohamed.shalaby@unifina.com.eg',   N'01001000019', 7,  1, N'Head of Research',             45000.00, '2016-09-01', '1981-07-14', N'Male',   N'28107141234519', N'Cairo, Maadi',      N'Active', N'Hybrid',  2),
(N'Hana',    N'Samir',      N'hana.samir@unifina.com.eg',        N'01001000020', 7,  1, N'Senior Research Analyst',      28000.00, '2019-11-01', '1990-03-25', N'Female', N'29003251234520', N'Giza, Mohandessin', N'Active', N'Remote',  5),
-- dept 8: Client Relations
(N'Ashraf',  N'Lotfy',      N'ashraf.lotfy@unifina.com.eg',      N'01001000021', 8,  1, N'Senior Client Advisor',        30000.00, '2018-01-15', '1984-06-08', N'Male',   N'28406081234521', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
(N'Mona',    N'Adel',       N'mona.adel@unifina.com.eg',         N'01001000022', 8,  1, N'Client Relations Officer',     18000.00, '2020-05-10', '1993-09-16', N'Female', N'29309161234522', N'Cairo, Heliopolis', N'Active', N'Hybrid',  1),
-- dept 9: Mortgage Origination
(N'Karim',   N'Nasser',     N'karim.nasser@unifina.com.eg',      N'01001000023', 9,  1, N'Head of Mortgage Origination', 42000.00, '2015-08-01', '1980-12-20', N'Male',   N'28012201234523', N'Cairo, Zamalek',    N'Active', N'On-Site', 0),
(N'Rana',    N'Magdy',      N'rana.magdy@unifina.com.eg',        N'01001000024', 9,  1, N'Mortgage Loan Officer',        20000.00, '2019-04-01', '1992-05-07', N'Female', N'29205071234524', N'Giza, Dokki',       N'Active', N'On-Site', 0),
-- dept 10: Mortgage Underwriting
(N'Tarek',   N'Salah',      N'tarek.salah@unifina.com.eg',       N'01001000025', 10, 1, N'Senior Underwriter',           32000.00, '2017-11-15', '1985-08-30', N'Male',   N'28508301234525', N'Cairo, Nasr City',  N'Active', N'Hybrid',  1),
-- dept 11: Loan Servicing
(N'Nadia',   N'Kamal',      N'nadia.kamal@unifina.com.eg',       N'01001000026', 11, 1, N'Loan Servicing Manager',       28000.00, '2018-06-01', '1987-02-14', N'Female', N'28702141234526', N'Cairo, Heliopolis', N'Active', N'On-Site', 0),
(N'Islam',   N'Fouad',      N'islam.fouad@unifina.com.eg',       N'01001000027', 11, 1, N'Loan Officer',                 17000.00, '2021-09-01', '1995-07-22', N'Male',   N'29507221234527', N'Giza, 6th October', N'Active', N'On-Site', 0),
-- dept 12: Leasing Sales
(N'Sameh',   N'Osman',      N'sameh.osman@unifina.com.eg',       N'01001000028', 12, 1, N'Head of Leasing Sales',        38000.00, '2016-03-01', '1982-10-04', N'Male',   N'28210041234528', N'Cairo, Maadi',      N'Active', N'On-Site', 0),
(N'Farah',   N'Nabil',      N'farah.nabil@unifina.com.eg',       N'01001000029', 12, 1, N'Leasing Sales Executive',      19000.00, '2020-07-01', '1996-04-19', N'Female', N'29604191234529', N'Cairo, New Cairo',  N'Active', N'Hybrid',  2),
-- dept 13: Asset Management
(N'Ziad',    N'Aziz',       N'ziad.aziz@unifina.com.eg',         N'01001000030', 13, 1, N'Asset Manager',                33000.00, '2017-05-10', '1984-01-11', N'Male',   N'28401111234530', N'Cairo, Garden City',N'Active', N'On-Site', 0),
-- dept 14: Insurance Products
(N'Amr',     N'Sayed',      N'amr.sayed@unifina.com.eg',         N'01001000031', 14, 1, N'Head of Insurance Products',   40000.00, '2015-10-01', '1978-06-17', N'Male',   N'27806171234531', N'Cairo, Zamalek',    N'Active', N'On-Site', 0),
(N'Heba',    N'Morsi',      N'heba.morsi@unifina.com.eg',        N'01001000032', 14, 1, N'Insurance Product Specialist', 22000.00, '2019-08-12', '1991-11-25', N'Female', N'29111251234532', N'Cairo, Shubra',     N'Active', N'Hybrid',  2),
-- dept 15: Claims & Risk
(N'Noha',    N'Selim',      N'noha.selim@unifina.com.eg',        N'01001000033', 15, 1, N'Claims Manager',               30000.00, '2017-02-01', '1983-08-09', N'Female', N'28308091234533', N'Cairo, Maadi',      N'Active', N'On-Site', 0),
(N'Khaled',  N'El-Shafei',  N'khaled.elshafei@unifina.com.eg',   N'01001000034', 15, 1, N'Risk Analyst',                 20000.00, '2020-11-01', '1992-03-31', N'Male',   N'29203311234534', N'Cairo, Heliopolis', N'Active', N'Hybrid',  1),
-- dept 16: Branch Operations (NC)
(N'Reem',    N'Abdel-Hamid',N'reem.abdelhamid@unifina.com.eg',   N'01001000035', 16, 2, N'Branch Manager',               48000.00, '2016-06-01', '1978-05-20', N'Female', N'27805201234535', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
(N'Samir',   N'Ragab',      N'samir.ragab@unifina.com.eg',       N'01001000036', 16, 2, N'Operations Supervisor',        24000.00, '2018-09-15', '1984-12-05', N'Male',   N'28412051234536', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
-- dept 17: Branch HR & Admin (NC)
(N'Mariam',  N'Fahmy',      N'mariam.fahmy@unifina.com.eg',      N'01001000037', 17, 2, N'Branch HR Manager',            25000.00, '2017-01-20', '1986-03-14', N'Female', N'28603141234537', N'Cairo, New Cairo',  N'Active', N'Hybrid',  2),
(N'Mostafa', N'Amin',       N'mostafa.amin@unifina.com.eg',      N'01001000038', 17, 2, N'HR & Admin Officer',           13000.00, '2021-04-01', '1997-06-28', N'Male',   N'29706281234538', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
-- dept 18: Branch IT Support (NC)
(N'Salma',   N'Gamal',      N'salma.gamal@unifina.com.eg',       N'01001000039', 18, 2, N'IT Support Lead',              20000.00, '2019-07-10', '1992-09-11', N'Female', N'29209111234539', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
-- dept 19: Investment Advisory (NC)
(N'Ahmed',   N'Mostafa',    N'ahmed.mostafa@unifina.com.eg',     N'01001000040', 19, 2, N'Investment Advisory Manager',  44000.00, '2016-06-01', '1979-11-02', N'Male',   N'27911021234540', N'Cairo, New Cairo',  N'Active', N'Hybrid',  1),
(N'Sara',    N'Khalil',     N'sara.khalil@unifina.com.eg',       N'01001000041', 19, 2, N'Investment Advisor',           26000.00, '2019-10-01', '1991-07-18', N'Female', N'29107181234541', N'Cairo, New Cairo',  N'Active', N'Hybrid',  2),
-- dept 20: Retail Investments (NC)
(N'Mahmoud', N'Hassan',     N'mahmoud.hassan@unifina.com.eg',    N'01001000042', 20, 2, N'Retail Investment Specialist', 22000.00, '2021-02-01', '1994-04-05', N'Male',   N'29404051234542', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
-- dept 21: Mortgage Sales NC
(N'Yasmine', N'Abdel-Aziz', N'yasmine.abdelaziz@unifina.com.eg', N'01001000043', 21, 2, N'Mortgage Sales Manager',       35000.00, '2017-06-01', '1982-01-29', N'Female', N'28201291234543', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
(N'Wael',    N'Ibrahim',    N'wael.ibrahim@unifina.com.eg',      N'01001000044', 21, 2, N'Mortgage Sales Executive',     19000.00, '2020-09-01', '1993-08-14', N'Male',   N'29308141234544', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
-- dept 22: Property Valuation (NC)
(N'Dalia',   N'Mansour',    N'dalia.mansour@unifina.com.eg',     N'01001000045', 22, 2, N'Property Valuation Specialist',24000.00, '2018-11-01', '1988-10-20', N'Female', N'28810201234545', N'Cairo, New Cairo',  N'Active', N'Hybrid',  2),
-- dept 23: Leasing Advisory NC
(N'Hesham',  N'El-Gammal',  N'hesham.elgammal@unifina.com.eg',   N'01001000046', 23, 2, N'Leasing Advisory Manager',    36000.00, '2016-06-01', '1980-07-03', N'Male',   N'28007031234546', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
-- dept 24: Insurance Sales NC
(N'Nada',    N'Hamdi',      N'nada.hamdi@unifina.com.eg',        N'01001000047', 24, 2, N'Insurance Sales Manager',     32000.00, '2017-03-01', '1983-05-16', N'Female', N'28305161234547', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
(N'Yasser',  N'Khalaf',     N'yasser.khalaf@unifina.com.eg',     N'01001000048', 24, 2, N'Insurance Sales Executive',   18000.00, '2021-06-01', '1996-12-10', N'Male',   N'29612101234548', N'Cairo, New Cairo',  N'Active', N'On-Site', 0),
-- dept 25: Auto & Home Insurance NC
(N'Doaa',    N'El-Naggar',  N'doaa.elnaggar@unifina.com.eg',     N'01001000049', 25, 2, N'Auto Insurance Specialist',   20000.00, '2019-09-01', '1990-02-28', N'Female', N'29002281234549', N'Cairo, New Cairo',  N'Active', N'Hybrid',  2),
(N'Ali',     N'Taha',       N'ali.taha@unifina.com.eg',          N'01001000050', 25, 2, N'Home Insurance Specialist',   20000.00, '2020-01-15', '1991-06-07', N'Male',   N'29106071234550', N'Cairo, New Cairo',  N'Active', N'Hybrid',  2);
GO


-- ============================================================
-- Set department managers
-- ============================================================
UPDATE departments SET manager_id = 1  WHERE department_id = 1;
UPDATE departments SET manager_id = 4  WHERE department_id = 2;
UPDATE departments SET manager_id = 8  WHERE department_id = 3;
UPDATE departments SET manager_id = 11 WHERE department_id = 4;
UPDATE departments SET manager_id = 14 WHERE department_id = 5;
UPDATE departments SET manager_id = 16 WHERE department_id = 6;
UPDATE departments SET manager_id = 19 WHERE department_id = 7;
UPDATE departments SET manager_id = 21 WHERE department_id = 8;
UPDATE departments SET manager_id = 23 WHERE department_id = 9;
UPDATE departments SET manager_id = 25 WHERE department_id = 10;
UPDATE departments SET manager_id = 26 WHERE department_id = 11;
UPDATE departments SET manager_id = 28 WHERE department_id = 12;
UPDATE departments SET manager_id = 30 WHERE department_id = 13;
UPDATE departments SET manager_id = 31 WHERE department_id = 14;
UPDATE departments SET manager_id = 33 WHERE department_id = 15;
UPDATE departments SET manager_id = 35 WHERE department_id = 16;
UPDATE departments SET manager_id = 37 WHERE department_id = 17;
UPDATE departments SET manager_id = 39 WHERE department_id = 18;
UPDATE departments SET manager_id = 40 WHERE department_id = 19;
UPDATE departments SET manager_id = 42 WHERE department_id = 20;
UPDATE departments SET manager_id = 43 WHERE department_id = 21;
UPDATE departments SET manager_id = 45 WHERE department_id = 22;
UPDATE departments SET manager_id = 46 WHERE department_id = 23;
UPDATE departments SET manager_id = 47 WHERE department_id = 24;
UPDATE departments SET manager_id = 49 WHERE department_id = 25;
GO


-- ============================================================
-- DATA: rfid_cards
-- ============================================================
INSERT INTO rfid_cards (card_uid, employee_id, issued_date, is_active) VALUES
(N'UNF-HQ-001', 1,  '2012-01-15', 1),
(N'UNF-HQ-002', 2,  '2013-05-01', 1),
(N'UNF-HQ-003', 3,  '2014-02-20', 1),
(N'UNF-HQ-004', 4,  '2014-07-10', 1),
(N'UNF-HQ-005', 5,  '2017-03-01', 1),
(N'UNF-HQ-006', 6,  '2020-06-15', 1),
(N'UNF-HQ-007', 7,  '2022-01-10', 1),
(N'UNF-HQ-008', 8,  '2012-01-15', 1),
(N'UNF-HQ-009', 9,  '2015-09-01', 1),
(N'UNF-HQ-010', 10, '2018-04-15', 1),
(N'UNF-HQ-011', 11, '2014-11-01', 1),
(N'UNF-HQ-012', 12, '2019-02-18', 0),  -- Remote-only, inactive
(N'UNF-HQ-013', 13, '2020-08-01', 1),
(N'UNF-HQ-014', 14, '2013-03-10', 1),
(N'UNF-HQ-015', 15, '2016-07-20', 1),
(N'UNF-HQ-016', 16, '2015-02-01', 1),
(N'UNF-HQ-017', 17, '2017-06-12', 1),
(N'UNF-HQ-018', 18, '2021-03-01', 1),
(N'UNF-HQ-019', 19, '2016-09-01', 1),
(N'UNF-HQ-020', 20, '2019-11-01', 0),  -- Fully remote
(N'UNF-HQ-021', 21, '2018-01-15', 1),
(N'UNF-HQ-022', 22, '2020-05-10', 1),
(N'UNF-HQ-023', 23, '2015-08-01', 1),
(N'UNF-HQ-024', 24, '2019-04-01', 1),
(N'UNF-HQ-025', 25, '2017-11-15', 1),
(N'UNF-HQ-026', 26, '2018-06-01', 1),
(N'UNF-HQ-027', 27, '2021-09-01', 1),
(N'UNF-HQ-028', 28, '2016-03-01', 1),
(N'UNF-HQ-029', 29, '2020-07-01', 1),
(N'UNF-HQ-030', 30, '2017-05-10', 1),
(N'UNF-HQ-031', 31, '2015-10-01', 1),
(N'UNF-HQ-032', 32, '2019-08-12', 1),
(N'UNF-HQ-033', 33, '2017-02-01', 1),
(N'UNF-HQ-034', 34, '2020-11-01', 1),
(N'UNF-NC-001', 35, '2016-06-01', 1),
(N'UNF-NC-002', 36, '2018-09-15', 1),
(N'UNF-NC-003', 37, '2017-01-20', 1),
(N'UNF-NC-004', 38, '2021-04-01', 1),
(N'UNF-NC-005', 39, '2019-07-10', 1),
(N'UNF-NC-006', 40, '2016-06-01', 1),
(N'UNF-NC-007', 41, '2019-10-01', 1),
(N'UNF-NC-008', 42, '2021-02-01', 1),
(N'UNF-NC-009', 43, '2017-06-01', 1),
(N'UNF-NC-010', 44, '2020-09-01', 1),
(N'UNF-NC-011', 45, '2018-11-01', 1),
(N'UNF-NC-012', 46, '2016-06-01', 1),
(N'UNF-NC-013', 47, '2017-03-01', 1),
(N'UNF-NC-014', 48, '2021-06-01', 1),
(N'UNF-NC-015', 49, '2019-09-01', 1),
(N'UNF-NC-016', 50, '2020-01-15', 1);
GO


-- ============================================================
-- DATA: employee_shifts
-- ============================================================
INSERT INTO employee_shifts (employee_id, shift_id, effective_from) VALUES
(1,1,'2012-01-15'),(2,1,'2013-05-01'),(3,4,'2014-02-20'),
(4,1,'2014-07-10'),(5,4,'2017-03-01'),(6,4,'2020-06-15'),
(7,1,'2022-01-10'),(8,1,'2012-01-15'),(9,1,'2015-09-01'),
(10,4,'2018-04-15'),(11,1,'2014-11-01'),(12,5,'2019-02-18'),
(13,4,'2020-08-01'),(14,1,'2013-03-10'),(15,1,'2016-07-20'),
(16,4,'2015-02-01'),(17,4,'2017-06-12'),(18,4,'2021-03-01'),
(19,4,'2016-09-01'),(20,5,'2019-11-01'),
(21,1,'2018-01-15'),(22,4,'2020-05-10'),(23,1,'2015-08-01'),
(24,1,'2019-04-01'),(25,4,'2017-11-15'),(26,1,'2018-06-01'),
(27,1,'2021-09-01'),(28,1,'2016-03-01'),(29,4,'2020-07-01'),
(30,1,'2017-05-10'),(31,1,'2015-10-01'),(32,4,'2019-08-12'),
(33,1,'2017-02-01'),(34,4,'2020-11-01'),
(35,1,'2016-06-01'),(36,1,'2018-09-15'),(37,4,'2017-01-20'),
(38,1,'2021-04-01'),(39,1,'2019-07-10'),(40,4,'2016-06-01'),
(41,4,'2019-10-01'),(42,1,'2021-02-01'),(43,1,'2017-06-01'),
(44,1,'2020-09-01'),(45,4,'2018-11-01'),(46,1,'2016-06-01'),
(47,1,'2017-03-01'),(48,1,'2021-06-01'),(49,4,'2019-09-01'),
(50,4,'2020-01-15');
GO


-- ============================================================
-- DATA: leave_types
-- ============================================================
INSERT INTO leave_types (type_name, max_days_per_year, is_paid) VALUES
(N'Annual Leave',    21,  1),
(N'Sick Leave',      14,  1),
(N'Emergency Leave',  3,  1),
(N'Maternity Leave', 90,  1),
(N'Paternity Leave',  7,  1),
(N'Unpaid Leave',    30,  0),
(N'Study Leave',     10,  1);
GO


-- ============================================================
-- DATA: attendance — April 2025
-- ============================================================
INSERT INTO attendance (employee_id, card_uid, scan_time, scan_type, reader_location, scan_source, attendance_type, status, branch_id) VALUES
-- April 1 — Cairo HQ
(1, N'UNF-HQ-001','2025-04-01 08:58:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(1, N'UNF-HQ-001','2025-04-01 17:10:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(2, N'UNF-HQ-002','2025-04-01 09:02:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(2, N'UNF-HQ-002','2025-04-01 17:30:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(4, N'UNF-HQ-004','2025-04-01 08:55:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(4, N'UNF-HQ-004','2025-04-01 17:05:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(5, N'UNF-HQ-005','2025-04-01 09:20:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'Late',    1),
(5, N'UNF-HQ-005','2025-04-01 17:00:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(12,NULL,          '2025-04-01 09:05:00',N'Check-In', N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(12,NULL,          '2025-04-01 17:03:00',N'Check-Out',N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(20,NULL,          '2025-04-01 09:00:00',N'Check-In', N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(20,NULL,          '2025-04-01 17:00:00',N'Check-Out',N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(6, NULL,          '2025-04-01 09:10:00',N'Check-In', N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(6, NULL,          '2025-04-01 17:05:00',N'Check-Out',N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
-- April 1 — New Cairo Branch
(35,N'UNF-NC-001','2025-04-01 08:57:00',N'Check-In', N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
(35,N'UNF-NC-001','2025-04-01 17:00:00',N'Check-Out',N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
(40,N'UNF-NC-006','2025-04-01 09:00:00',N'Check-In', N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
(40,N'UNF-NC-006','2025-04-01 17:00:00',N'Check-Out',N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
-- April 2
(1, N'UNF-HQ-001','2025-04-02 09:00:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(1, N'UNF-HQ-001','2025-04-02 17:00:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(8, N'UNF-HQ-008','2025-04-02 08:50:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(8, N'UNF-HQ-008','2025-04-02 17:15:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(16,N'UNF-HQ-016','2025-04-02 09:30:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'Late',    1),
(16,N'UNF-HQ-016','2025-04-02 17:10:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(12,NULL,          '2025-04-02 09:00:00',N'Check-In', N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(12,NULL,          '2025-04-02 17:00:00',N'Check-Out',N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(36,N'UNF-NC-002','2025-04-02 09:05:00',N'Check-In', N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
(36,N'UNF-NC-002','2025-04-02 17:00:00',N'Check-Out',N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
-- April 3
(4, N'UNF-HQ-004','2025-04-03 08:55:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(4, N'UNF-HQ-004','2025-04-03 18:00:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(23,N'UNF-HQ-023','2025-04-03 09:10:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(23,N'UNF-HQ-023','2025-04-03 15:45:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'Early Leave',1),
(20,NULL,          '2025-04-03 09:00:00',N'Check-In', N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(20,NULL,          '2025-04-03 17:00:00',N'Check-Out',N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(37,N'UNF-NC-003','2025-04-03 09:00:00',N'Check-In', N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
(37,N'UNF-NC-003','2025-04-03 17:00:00',N'Check-Out',N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
-- April 6
(1, N'UNF-HQ-001','2025-04-06 09:01:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(1, N'UNF-HQ-001','2025-04-06 17:00:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(11,N'UNF-HQ-011','2025-04-06 08:50:00',N'Check-In', N'HQ Server Room',        N'RFID',  N'On-Site',       N'On Time', 1),
(11,N'UNF-HQ-011','2025-04-06 17:00:00',N'Check-Out',N'HQ Server Room',        N'RFID',  N'On-Site',       N'On Time', 1),
(12,NULL,          '2025-04-06 09:00:00',N'Check-In', N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(12,NULL,          '2025-04-06 17:00:00',N'Check-Out',N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(20,N'UNF-HQ-020','2025-04-06 09:00:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(20,N'UNF-HQ-020','2025-04-06 17:00:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(43,N'UNF-NC-009','2025-04-06 09:00:00',N'Check-In', N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
(43,N'UNF-NC-009','2025-04-06 17:05:00',N'Check-Out',N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
-- April 7
(2, N'UNF-HQ-002','2025-04-07 09:00:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(2, N'UNF-HQ-002','2025-04-07 17:00:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(19,N'UNF-HQ-019','2025-04-07 09:15:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'Late',    1),
(19,N'UNF-HQ-019','2025-04-07 17:00:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(20,NULL,          '2025-04-07 09:00:00',N'Check-In', N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(20,NULL,          '2025-04-07 17:00:00',N'Check-Out',N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(41,N'UNF-NC-007','2025-04-07 09:00:00',N'Check-In', N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
(41,N'UNF-NC-007','2025-04-07 17:00:00',N'Check-Out',N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
-- April 8
(8, N'UNF-HQ-008','2025-04-08 09:00:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(8, N'UNF-HQ-008','2025-04-08 17:30:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(33,N'UNF-HQ-033','2025-04-08 09:25:00',N'Check-In', N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'Late',    1),
(33,N'UNF-HQ-033','2025-04-08 17:00:00',N'Check-Out',N'HQ Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 1),
(12,NULL,          '2025-04-08 09:00:00',N'Check-In', N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(12,NULL,          '2025-04-08 17:00:00',N'Check-Out',N'VPN / Remote System',   N'System',N'Work-From-Home', N'On Time', 1),
(44,N'UNF-NC-010','2025-04-08 09:00:00',N'Check-In', N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2),
(44,N'UNF-NC-010','2025-04-08 17:00:00',N'Check-Out',N'NC Main Entrance',      N'RFID',  N'On-Site',       N'On Time', 2);
GO


-- ============================================================
-- DATA: work_from_home_requests
-- ============================================================
INSERT INTO work_from_home_requests (employee_id, request_date, reason, status, reviewed_by) VALUES
(6,  '2025-04-01', N'Weekly WFH day',                         N'Approved', 4),
(5,  '2025-04-03', N'Doctor appointment in afternoon',         N'Approved', 4),
(18, '2025-04-07', N'Urgent personal matter',                  N'Approved', 16),
(10, '2025-04-10', N'Working on quarterly report remotely',    N'Approved', 8),
(34, '2025-04-14', N'System access issues at branch',          N'Pending',  NULL),
(41, '2025-04-15', N'Personal errand — need flexible hours',   N'Approved', 35),
(29, '2025-04-21', N'Weekly WFH day',                          N'Approved', 28),
(45, '2025-04-22', N'Valuation fieldwork from home office',    N'Approved', 35);
GO


-- ============================================================
-- DATA: leave_requests
-- ============================================================
INSERT INTO leave_requests (employee_id, leave_type_id, start_date, end_date, total_days, reason, status, reviewed_by) VALUES
(7,  1, '2025-04-14','2025-04-18', 5,  N'Family vacation',                  N'Approved', 4),
(13, 2, '2025-04-09','2025-04-10', 2,  N'Flu and fever',                    N'Approved', 4),
(22, 1, '2025-05-01','2025-05-07', 5,  N'Personal travel',                  N'Pending',  NULL),
(27, 4, '2025-03-01','2025-05-29',90,  N'Maternity leave',                  N'Approved', 4),
(18, 3, '2025-04-03','2025-04-03', 1,  N'Family emergency',                 N'Approved', 4),
(34, 2, '2025-04-21','2025-04-23', 3,  N'Medical procedure recovery',       N'Approved', 4),
(38, 1, '2025-05-10','2025-05-14', 5,  N'Annual holiday',                   N'Pending',  NULL),
(48, 1, '2025-06-01','2025-06-05', 5,  N'Graduation trip',                  N'Pending',  NULL),
(32, 6, '2025-04-28','2025-05-02', 5,  N'Unpaid personal leave',            N'Rejected', 31),
(10, 2, '2025-04-22','2025-04-24', 3,  N'Back pain, doctor recommendation', N'Approved', 8),
(44, 5, '2025-04-20','2025-04-26', 5,  N'Paternity leave — newborn',        N'Approved', 35);
GO


-- ============================================================
-- DATA: payroll — March 2025
-- ============================================================
INSERT INTO payroll (employee_id, month, year, base_salary, overtime_hours, overtime_pay, deductions, net_salary, paid_on, status) VALUES
(1, 3,2025,85000.00,0,0,     2125.00,82875.00,'2025-03-31',N'Paid'),
(2, 3,2025,72000.00,0,0,     1800.00,70200.00,'2025-03-31',N'Paid'),
(3, 3,2025,65000.00,2,541.67,1625.00,63916.67,'2025-03-31',N'Paid'),
(4, 3,2025,35000.00,0,0,      875.00,34125.00,'2025-03-31',N'Paid'),
(5, 3,2025,22000.00,0,0,      550.00,21450.00,'2025-03-31',N'Paid'),
(6, 3,2025,13500.00,0,0,      337.50,13162.50,'2025-03-31',N'Paid'),
(7, 3,2025,11000.00,0,0,      275.00,10725.00,'2025-03-31',N'Paid'),
(8, 3,2025,68000.00,0,0,     1700.00,66300.00,'2025-03-31',N'Paid'),
(9, 3,2025,30000.00,0,0,      750.00,29250.00,'2025-03-31',N'Paid'),
(10,3,2025,18500.00,0,0,      462.50,18037.50,'2025-03-31',N'Paid'),
(11,3,2025,40000.00,4,666.67,1000.00,39666.67,'2025-03-31',N'Paid'),
(12,3,2025,25000.00,0,0,      625.00,24375.00,'2025-03-31',N'Paid'),
(13,3,2025,18000.00,2,150.00, 450.00,17700.00,'2025-03-31',N'Paid'),
(14,3,2025,58000.00,0,0,     1450.00,56550.00,'2025-03-31',N'Paid'),
(15,3,2025,32000.00,0,0,      800.00,31200.00,'2025-03-31',N'Paid'),
(16,3,2025,52000.00,0,0,     1300.00,50700.00,'2025-03-31',N'Paid'),
(17,3,2025,38000.00,2,316.67, 950.00,37366.67,'2025-03-31',N'Paid'),
(18,3,2025,22000.00,0,0,      550.00,21450.00,'2025-03-31',N'Paid'),
(19,3,2025,45000.00,3,562.50,1125.00,44437.50,'2025-03-31',N'Paid'),
(20,3,2025,28000.00,0,0,      700.00,27300.00,'2025-03-31',N'Paid'),
(21,3,2025,30000.00,0,0,      750.00,29250.00,'2025-03-31',N'Paid'),
(22,3,2025,18000.00,0,0,      450.00,17550.00,'2025-03-31',N'Paid'),
(23,3,2025,42000.00,0,0,     1050.00,40950.00,'2025-03-31',N'Paid'),
(24,3,2025,20000.00,0,0,      500.00,19500.00,'2025-03-31',N'Paid'),
(25,3,2025,32000.00,2,266.67, 800.00,31466.67,'2025-03-31',N'Paid'),
(26,3,2025,28000.00,0,0,      700.00,27300.00,'2025-03-31',N'Paid'),
(27,3,2025,17000.00,0,0,        0.00,17000.00,'2025-03-31',N'Paid'),
(28,3,2025,38000.00,0,0,      950.00,37050.00,'2025-03-31',N'Paid'),
(29,3,2025,19000.00,0,0,      475.00,18525.00,'2025-03-31',N'Paid'),
(30,3,2025,33000.00,0,0,      825.00,32175.00,'2025-03-31',N'Paid'),
(31,3,2025,40000.00,0,0,     1000.00,39000.00,'2025-03-31',N'Paid'),
(32,3,2025,22000.00,0,0,      550.00,21450.00,'2025-03-31',N'Paid'),
(33,3,2025,30000.00,0,0,      750.00,29250.00,'2025-03-31',N'Paid'),
(34,3,2025,20000.00,0,0,      500.00,19500.00,'2025-03-31',N'Paid'),
(35,3,2025,48000.00,0,0,     1200.00,46800.00,'2025-03-31',N'Paid'),
(36,3,2025,24000.00,2,200.00, 600.00,23600.00,'2025-03-31',N'Paid'),
(37,3,2025,25000.00,0,0,      625.00,24375.00,'2025-03-31',N'Paid'),
(38,3,2025,13000.00,0,0,      325.00,12675.00,'2025-03-31',N'Paid'),
(39,3,2025,20000.00,0,0,      500.00,19500.00,'2025-03-31',N'Paid'),
(40,3,2025,44000.00,3,550.00,1100.00,43450.00,'2025-03-31',N'Paid'),
(41,3,2025,26000.00,0,0,      650.00,25350.00,'2025-03-31',N'Paid'),
(42,3,2025,22000.00,0,0,      550.00,21450.00,'2025-03-31',N'Paid'),
(43,3,2025,35000.00,0,0,      875.00,34125.00,'2025-03-31',N'Paid'),
(44,3,2025,19000.00,0,0,      475.00,18525.00,'2025-03-31',N'Paid'),
(45,3,2025,24000.00,0,0,      600.00,23400.00,'2025-03-31',N'Paid'),
(46,3,2025,36000.00,0,0,      900.00,35100.00,'2025-03-31',N'Paid'),
(47,3,2025,32000.00,0,0,      800.00,31200.00,'2025-03-31',N'Paid'),
(48,3,2025,18000.00,0,0,      450.00,17550.00,'2025-03-31',N'Paid'),
(49,3,2025,20000.00,2,166.67, 500.00,19666.67,'2025-03-31',N'Paid'),
(50,3,2025,20000.00,0,0,      500.00,19500.00,'2025-03-31',N'Paid');
GO


-- ============================================================
-- DATA: rfid_unknown_scans
-- ============================================================
INSERT INTO rfid_unknown_scans (card_uid, scan_time, reader_location, branch_id, flagged) VALUES
(N'DEADBEEF01', '2025-04-02 23:14:00', N'HQ Server Room',   1, 1),
(N'CAFEBABE02', '2025-04-06 02:45:00', N'HQ Main Entrance', 1, 1),
(N'UNKNOWN-03', '2025-04-09 11:30:00', N'NC Main Entrance', 2, 1),
(N'TMPCARD-04', '2025-04-10 08:15:00', N'HQ Finance Floor', 1, 1);
GO


-- ============================================================
-- VIEWS
-- ============================================================

-- Full employee profile view
CREATE OR ALTER VIEW v_employee_full AS
SELECT
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name)  AS full_name,
    e.email,
    e.phone,
    b.branch_name                            AS branch,
    b.city,
    d.name                                   AS department,
    d.division                               AS business_line,
    e.job_title,
    e.salary,
    e.hire_date,
    e.status,
    e.work_arrangement,
    e.remote_days_per_week,
    rc.card_uid,
    rc.is_active                             AS card_active
FROM employees e
LEFT JOIN branches    b  ON e.branch_id     = b.branch_id
LEFT JOIN departments d  ON e.department_id = d.department_id
LEFT JOIN rfid_cards  rc ON e.employee_id   = rc.employee_id;
GO


-- Daily attendance view
CREATE OR ALTER VIEW v_attendance_daily AS
SELECT
    a.attendance_id,
    CONCAT(e.first_name, ' ', e.last_name)  AS full_name,
    b.branch_name                            AS branch,
    d.name                                   AS department,
    CAST(a.scan_time AS DATE)                AS work_date,
    a.scan_type,
    CAST(a.scan_time AS TIME)                AS scan_time,
    a.attendance_type,
    a.scan_source,
    a.reader_location,
    a.status
FROM attendance  a
JOIN employees   e ON a.employee_id    = e.employee_id
JOIN branches    b ON a.branch_id      = b.branch_id
JOIN departments d ON e.department_id  = d.department_id;
GO


-- Monthly attendance summary per employee
-- NOTE: SQL Server does not support MONTH(GETDATE()) in WHERE for views directly;
--       filter at query time or use an inline function / parameterised stored procedure.
CREATE OR ALTER VIEW v_monthly_attendance_summary AS
SELECT
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name)                        AS full_name,
    b.branch_name                                                   AS branch,
    d.name                                                          AS department,
    e.work_arrangement,
    COUNT(DISTINCT CASE WHEN a.attendance_type = 'On-Site'
                         AND a.scan_type = 'Check-In'
                        THEN CAST(a.scan_time AS DATE) END)         AS days_on_site,
    COUNT(DISTINCT CASE WHEN a.attendance_type = 'Work-From-Home'
                         AND a.scan_type = 'Check-In'
                        THEN CAST(a.scan_time AS DATE) END)         AS days_wfh,
    COUNT(DISTINCT CAST(a.scan_time AS DATE))                       AS total_days_present,
    SUM(CASE WHEN a.status = 'Late'        AND a.scan_type = 'Check-In'  THEN 1 ELSE 0 END) AS late_arrivals,
    SUM(CASE WHEN a.status = 'Early Leave' AND a.scan_type = 'Check-Out' THEN 1 ELSE 0 END) AS early_leaves
FROM employees   e
LEFT JOIN attendance  a ON e.employee_id    = a.employee_id
JOIN      branches    b ON e.branch_id      = b.branch_id
JOIN      departments d ON e.department_id  = d.department_id
WHERE MONTH(a.scan_time) = MONTH(GETDATE())
  AND YEAR(a.scan_time)  = YEAR(GETDATE())
GROUP BY e.employee_id,
         e.first_name, e.last_name,
         b.branch_name, d.name, e.work_arrangement;
GO


-- WFH vs On-Site breakdown per branch
CREATE OR ALTER VIEW v_branch_wfh_summary AS
SELECT
    b.branch_name,
    b.city,
    e.work_arrangement,
    COUNT(DISTINCT e.employee_id)          AS employee_count,
    ROUND(AVG(CAST(e.remote_days_per_week AS FLOAT)), 1) AS avg_remote_days_per_week
FROM employees e
JOIN branches  b ON e.branch_id = b.branch_id
WHERE e.status = 'Active'
GROUP BY b.branch_name, b.city, e.work_arrangement;
GO


-- On-site employees who took a WFH day this month
CREATE OR ALTER VIEW v_onsite_wfh_exceptions AS
SELECT
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    b.branch_name,
    d.name                                  AS department,
    e.work_arrangement,
    w.request_date,
    w.reason,
    w.status                                AS wfh_approval
FROM work_from_home_requests w
JOIN employees   e ON w.employee_id    = e.employee_id
JOIN branches    b ON e.branch_id      = b.branch_id
JOIN departments d ON e.department_id  = d.department_id
WHERE e.work_arrangement = 'On-Site'
  AND w.status = 'Approved';
GO


-- Remote/Hybrid employees who came in physically
CREATE OR ALTER VIEW v_remote_onsite_visits AS
SELECT
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    b.branch_name,
    d.name                                  AS department,
    e.work_arrangement,
    CAST(a.scan_time AS DATE)               AS visit_date,
    a.reader_location
FROM attendance  a
JOIN employees   e ON a.employee_id    = e.employee_id
JOIN branches    b ON a.branch_id      = b.branch_id
JOIN departments d ON e.department_id  = d.department_id
WHERE a.attendance_type = 'On-Site'
  AND e.work_arrangement IN ('Remote','Hybrid')
  AND a.scan_type = 'Check-In';
GO


-- Leave summary with reason detail
CREATE OR ALTER VIEW v_leave_summary AS
SELECT
    CONCAT(e.first_name, ' ', e.last_name)  AS employee_name,
    b.branch_name,
    d.name                                   AS department,
    lt.type_name                             AS leave_type,
    lr.start_date,
    lr.end_date,
    lr.total_days,
    lr.reason,
    lr.status                                AS approval_status,
    CONCAT(r.first_name, ' ', r.last_name)   AS reviewed_by
FROM leave_requests lr
JOIN employees   e  ON lr.employee_id   = e.employee_id
JOIN branches    b  ON e.branch_id      = b.branch_id
JOIN departments d  ON e.department_id  = d.department_id
JOIN leave_types lt ON lr.leave_type_id = lt.leave_type_id
LEFT JOIN employees r ON lr.reviewed_by = r.employee_id;
GO


-- ============================================================
-- TRIGGERS
-- ============================================================

-- TRIGGER 1: Auto-calculate total_days on leave_requests INSERT
CREATE OR ALTER TRIGGER trg_leave_calc_days
ON leave_requests
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO leave_requests
        (employee_id, leave_type_id, start_date, end_date, total_days, reason, status, reviewed_by, requested_at)
    SELECT
        employee_id,
        leave_type_id,
        start_date,
        end_date,
        CASE WHEN total_days IS NULL
             THEN DATEDIFF(DAY, start_date, end_date) + 1
             ELSE total_days
        END,
        reason,
        status,
        reviewed_by,
        ISNULL(requested_at, GETDATE())
    FROM inserted;
END;
GO


-- TRIGGER 2: Auto-populate base_salary and net_salary in payroll
CREATE OR ALTER TRIGGER trg_payroll_default_salary
ON payroll
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO payroll
        (employee_id, month, year, base_salary, overtime_hours, overtime_pay, deductions, net_salary, paid_on, status)
    SELECT
        i.employee_id,
        i.month,
        i.year,
        ISNULL(i.base_salary, e.salary),
        ISNULL(i.overtime_hours, 0),
        ISNULL(i.overtime_pay, 0),
        ISNULL(i.deductions, 0),
        CASE WHEN i.net_salary IS NULL
             THEN ISNULL(i.base_salary, e.salary)
                  + ISNULL(i.overtime_pay, 0)
                  - ISNULL(i.deductions, 0)
             ELSE i.net_salary
        END,
        i.paid_on,
        i.status
    FROM inserted i
    JOIN employees e ON i.employee_id = e.employee_id;
END;
GO


-- TRIGGER 3: Deactivate RFID card when employee set to Inactive
CREATE OR ALTER TRIGGER trg_deactivate_card_on_inactive
ON employees
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE rfid_cards
    SET    is_active = 0
    FROM   rfid_cards rc
    JOIN   inserted   i  ON rc.employee_id = i.employee_id
    JOIN   deleted    d  ON i.employee_id  = d.employee_id
    WHERE  i.status = 'Inactive'
      AND  d.status <> 'Inactive';
END;
GO


-- TRIGGER 4: Prevent attendance insert for an inactive employee
CREATE OR ALTER TRIGGER trg_block_inactive_attendance
ON attendance
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN employees e ON i.employee_id = e.employee_id
        WHERE e.status = 'Inactive'
    )
    BEGIN
        RAISERROR('Cannot record attendance for an inactive employee.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    INSERT INTO attendance
        (employee_id, card_uid, scan_time, scan_type, reader_location, scan_source, attendance_type, status, notes, branch_id)
    SELECT
        employee_id, card_uid, scan_time, scan_type, reader_location, scan_source, attendance_type, status, notes, branch_id
    FROM inserted;
END;
GO


-- ============================================================
-- QUERIES
-- ============================================================

-- ── 1. PROJECTION: Full employee directory ───────────────────
SELECT
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    e.job_title,
    e.employment_type,
    e.work_arrangement,
    d.name        AS department,
    b.branch_name AS branch
FROM  employees   e
JOIN  departments d ON e.department_id = d.department_id
JOIN  branches    b ON e.branch_id     = b.branch_id
WHERE e.status = 'Active'
ORDER BY b.branch_name, d.name, e.last_name;


-- ── 2. JOIN + AGGREGATION: Headcount per department per branch ──
SELECT
    b.branch_name,
    d.division,
    d.name                   AS department,
    COUNT(e.employee_id)     AS headcount,
    ROUND(AVG(e.salary), 2)  AS avg_salary
FROM  departments d
JOIN  branches    b  ON d.branch_id     = b.branch_id
LEFT JOIN employees e ON e.department_id = d.department_id
                      AND e.status = 'Active'
GROUP BY b.branch_name, d.division, d.name
ORDER BY b.branch_name, headcount DESC;


-- ── 3. JOIN + AGGREGATION: Monthly payroll cost per branch ──────
SELECT
    b.branch_name,
    p.month,
    p.year,
    SUM(p.base_salary)   AS total_base,
    SUM(p.overtime_pay)  AS total_overtime,
    SUM(p.deductions)    AS total_deductions,
    SUM(p.net_salary)    AS total_net_payout,
    COUNT(p.employee_id) AS employees_paid
FROM  payroll   p
JOIN  employees e ON p.employee_id = e.employee_id
JOIN  branches  b ON e.branch_id   = b.branch_id
GROUP BY b.branch_name, p.year, p.month
ORDER BY p.year DESC, p.month DESC, b.branch_name;


-- ── 4. SUBQUERY: Employees earning above their department avg ───
SELECT
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    e.job_title,
    d.name   AS department,
    e.salary AS employee_salary,
    (SELECT ROUND(AVG(e2.salary), 2)
     FROM   employees e2
     WHERE  e2.department_id = e.department_id
       AND  e2.status = 'Active')           AS dept_avg_salary
FROM  employees   e
JOIN  departments d ON e.department_id = d.department_id
WHERE e.status = 'Active'
  AND e.salary > (
        SELECT AVG(e3.salary)
        FROM   employees e3
        WHERE  e3.department_id = e.department_id
          AND  e3.status = 'Active'
  )
ORDER BY d.name, e.salary DESC;


-- ── 5. SUBQUERY: Employees who have NEVER taken any leave ───────
SELECT
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    e.hire_date,
    b.branch_name,
    d.name AS department
FROM  employees   e
JOIN  branches    b ON e.branch_id     = b.branch_id
JOIN  departments d ON e.department_id = d.department_id
WHERE e.status = 'Active'
  AND e.employee_id NOT IN (
        SELECT DISTINCT employee_id
        FROM   leave_requests
        WHERE  status = 'Approved'
  )
ORDER BY e.hire_date;


-- ── 6. JOIN + AGGREGATION: Late arrivals per employee (Apr 2025)
SELECT
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    b.branch_name,
    d.name                                  AS department,
    COUNT(*)                                AS late_arrivals
FROM  attendance  a
JOIN  employees   e ON a.employee_id   = e.employee_id
JOIN  branches    b ON e.branch_id     = b.branch_id
JOIN  departments d ON e.department_id = d.department_id
WHERE a.scan_type = 'Check-In'
  AND a.status    = 'Late'
  AND YEAR(a.scan_time)  = 2025
  AND MONTH(a.scan_time) = 4
GROUP BY e.employee_id, e.first_name, e.last_name, b.branch_name, d.name
ORDER BY late_arrivals DESC;


-- ── 7. JOIN + SUBQUERY: Departments with no active manager ──────
SELECT
    d.department_id,
    d.name       AS department,
    d.division,
    b.branch_name
FROM  departments d
JOIN  branches    b ON d.branch_id = b.branch_id
WHERE d.manager_id IS NULL
   OR d.manager_id NOT IN (
        SELECT employee_id FROM employees WHERE status = 'Active'
  )
ORDER BY b.branch_name, d.division;


-- ── 8. AGGREGATION + JOIN: Leave usage vs entitlement ───────────
SELECT
    lt.type_name,
    lt.max_days_per_year             AS max_entitlement,
    lt.is_paid,
    COUNT(lr.leave_id)               AS total_requests,
    SUM(lr.total_days)               AS total_days_taken,
    ROUND(AVG(CAST(lr.total_days AS FLOAT)), 1) AS avg_days_per_request
FROM  leave_types   lt
LEFT JOIN leave_requests lr ON lr.leave_type_id = lt.leave_type_id
                             AND lr.status = 'Approved'
GROUP BY lt.leave_type_id, lt.type_name, lt.max_days_per_year, lt.is_paid
ORDER BY total_days_taken DESC;


-- ── 9. SUBQUERY + JOIN: Employees on approved leave today ────────
SELECT
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    b.branch_name,
    lt.type_name  AS leave_type,
    lr.start_date,
    lr.end_date,
    lr.total_days
FROM  leave_requests lr
JOIN  employees   e  ON lr.employee_id   = e.employee_id
JOIN  branches    b  ON e.branch_id      = b.branch_id
JOIN  leave_types lt ON lr.leave_type_id = lt.leave_type_id
WHERE lr.status = 'Approved'
  AND CAST(GETDATE() AS DATE) BETWEEN lr.start_date AND lr.end_date;


-- ── 10. SIMULATE RFID SCAN ───────────────────────────────────────
-- EXEC sp_process_rfid_scan N'UNF-HQ-001', N'HQ Main Entrance', 1;


-- ============================================================
-- END OF SCRIPT — UNIFINA GROUP DATABASE v1.1 (SQL Server)
-- ============================================================