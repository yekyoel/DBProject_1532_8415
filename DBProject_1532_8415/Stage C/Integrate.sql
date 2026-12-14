-- =============================================================================
-- Integrate.sql
-- Stage C: Integration of HR & Manpower with Logistics & Procurement
-- Project: DBProject_1532_8415   (external division: DBProject_0837_0199)
-- Authors: Yoel Yekutiel, Itai Ben Ami
-- Method : Migration
-- =============================================================================
-- BEFORE RUNNING
--   Both original backups must already be restored into ONE empty database:
--     1. Stage B backup2 of our division          ->  7 tables
--     2. backup2 of the Logistics division        -> 11 tables
--   The restore itself moves the external tables and their data into our
--   database, so this script never re-creates an existing table. It only
--   ALTERs the existing tables and adds what is needed to connect them.
--
-- FAILURE HANDLING
--   Everything runs in one transaction. Each step is checked, and any failed
--   check raises an exception, so the database is either fully integrated or
--   left exactly as it was.
--   psql   : run with  -v ON_ERROR_STOP=1
--   pgAdmin: open the file in the Query Tool and press F5. If it fails, run
--            ROLLBACK; before doing anything else.
-- =============================================================================

BEGIN;

-- =============================================================================
-- STEP 0: Preconditions
-- All 18 source tables exist, and the integration has not been run before.
-- =============================================================================
DO $$
DECLARE
    v_missing TEXT;
BEGIN
    SELECT string_agg(t, ', ')
    INTO   v_missing
    FROM   unnest(ARRAY[
               'department', 'employee', 'academicstaff', 'administrativestaff',
               'attendancerecord', 'trainingcourse', 'employee_training',
               'campusroom', 'warehouse', 'storagezone', 'supplier',
               'catalogitem', 'consumableitem', 'fixedassetitem',
               'warehousestock', 'purchaseorder', 'purchaseorderline',
               'equipmentloan']) AS t
    WHERE  to_regclass('public.' || t) IS NULL;

    IF v_missing IS NOT NULL THEN
        RAISE EXCEPTION 'Restore both backups first. Missing tables: %', v_missing;
    END IF;

    IF EXISTS (SELECT 1 FROM information_schema.columns
               WHERE  table_schema = 'public'
                 AND  table_name   = 'warehouse'
                 AND  column_name  = 'managerid') THEN
        RAISE EXCEPTION 'Integrate.sql has already been run on this database.';
    END IF;
END $$;

-- =============================================================================
-- STEP 1: Migration audit schema
-- These two tables are NEW. They document the migration and are kept in their
-- own schema, so the business schema (public) contains only business tables.
-- =============================================================================
CREATE SCHEMA migration;

-- Row count of every business table before and after the integration.
CREATE TABLE migration.RowAudit (
    TableName   VARCHAR(63) PRIMARY KEY,
    Division    VARCHAR(20) NOT NULL CHECK (Division IN ('HR', 'Logistics')),
    RowsBefore  BIGINT      NOT NULL,
    RowsAfter   BIGINT
);

-- Maps each free-text person name of the Logistics division to an employee.
-- This keeps the original values after the text columns are dropped.
CREATE TABLE migration.StaffMap (
    SourceRole   VARCHAR(10)  NOT NULL CHECK (SourceRole IN ('Manager', 'Borrower')),
    SourceName   VARCHAR(100) NOT NULL,
    SourceNumber INT          NOT NULL,
    EmployeeID   INT          NOT NULL,
    PRIMARY KEY (SourceRole, SourceName),
    UNIQUE (SourceRole, EmployeeID),
    FOREIGN KEY (EmployeeID) REFERENCES public.Employee (EmployeeID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

INSERT INTO migration.RowAudit (TableName, Division, RowsBefore)
          SELECT 'department',          'HR',        COUNT(*) FROM Department
UNION ALL SELECT 'employee',            'HR',        COUNT(*) FROM Employee
UNION ALL SELECT 'academicstaff',       'HR',        COUNT(*) FROM AcademicStaff
UNION ALL SELECT 'administrativestaff', 'HR',        COUNT(*) FROM AdministrativeStaff
UNION ALL SELECT 'attendancerecord',    'HR',        COUNT(*) FROM AttendanceRecord
UNION ALL SELECT 'trainingcourse',      'HR',        COUNT(*) FROM TrainingCourse
UNION ALL SELECT 'employee_training',   'HR',        COUNT(*) FROM Employee_Training
UNION ALL SELECT 'campusroom',          'Logistics', COUNT(*) FROM CampusRoom
UNION ALL SELECT 'warehouse',           'Logistics', COUNT(*) FROM Warehouse
UNION ALL SELECT 'storagezone',         'Logistics', COUNT(*) FROM StorageZone
UNION ALL SELECT 'supplier',            'Logistics', COUNT(*) FROM Supplier
UNION ALL SELECT 'catalogitem',         'Logistics', COUNT(*) FROM CatalogItem
UNION ALL SELECT 'consumableitem',      'Logistics', COUNT(*) FROM ConsumableItem
UNION ALL SELECT 'fixedassetitem',      'Logistics', COUNT(*) FROM FixedAssetItem
UNION ALL SELECT 'warehousestock',      'Logistics', COUNT(*) FROM WarehouseStock
UNION ALL SELECT 'purchaseorder',       'Logistics', COUNT(*) FROM PurchaseOrder
UNION ALL SELECT 'purchaseorderline',   'Logistics', COUNT(*) FROM PurchaseOrderLine
UNION ALL SELECT 'equipmentloan',       'Logistics', COUNT(*) FROM EquipmentLoan;

-- =============================================================================
-- STEP 2: Build the staff map
-- The source names are placeholders ('Manager_7', 'Staff_Member_43') and match
-- no employee name, so the rules below are a documented integration decision.
-- =============================================================================

-- Rule A (managers): a warehouse manager is administrative staff.
-- The N-th manager is matched to the N-th administrative employee by EmployeeID.
INSERT INTO migration.StaffMap (SourceRole, SourceName, SourceNumber, EmployeeID)
SELECT 'Manager', src.ManagerName, src.SourceNumber, staff.EmployeeID
FROM (
    SELECT ManagerName,
           SourceNumber,
           ROW_NUMBER() OVER (ORDER BY SourceNumber, ManagerName) AS Position
    FROM (
        SELECT DISTINCT ManagerName,
               SUBSTRING(ManagerName FROM '^Manager_([0-9]+)$')::INT AS SourceNumber
        FROM   Warehouse
    ) AS names
) AS src
JOIN (
    SELECT EmployeeID,
           ROW_NUMBER() OVER (ORDER BY EmployeeID) AS Position
    FROM   AdministrativeStaff
) AS staff ON staff.Position = src.Position;

-- Rule B (borrowers): a borrower may be any employee who was already employed
-- on the date of the first recorded loan, so no loan can predate its borrower's
-- HireDate. The N-th borrower is matched to the N-th such employee.
INSERT INTO migration.StaffMap (SourceRole, SourceName, SourceNumber, EmployeeID)
SELECT 'Borrower', src.BorrowerName, src.SourceNumber, staff.EmployeeID
FROM (
    SELECT BorrowerName,
           SourceNumber,
           ROW_NUMBER() OVER (ORDER BY SourceNumber, BorrowerName) AS Position
    FROM (
        SELECT DISTINCT BorrowerName,
               SUBSTRING(BorrowerName FROM '^Staff_Member_([0-9]+)$')::INT AS SourceNumber
        FROM   EquipmentLoan
    ) AS names
) AS src
JOIN (
    SELECT EmployeeID,
           ROW_NUMBER() OVER (ORDER BY EmployeeID) AS Position
    FROM   Employee
    WHERE  HireDate <= (SELECT MIN(LoanDate) FROM EquipmentLoan)
) AS staff ON staff.Position = src.Position;

-- Every source name must have received an employee.
DO $$
DECLARE
    v_unmapped INT;
BEGIN
    SELECT COUNT(*)
    INTO   v_unmapped
    FROM (
        SELECT 'Manager' AS SourceRole, ManagerName AS SourceName FROM Warehouse
        UNION
        SELECT 'Borrower', BorrowerName FROM EquipmentLoan
    ) AS s
    WHERE NOT EXISTS (
        SELECT 1
        FROM   migration.StaffMap m
        WHERE  m.SourceRole = s.SourceRole
          AND  m.SourceName = s.SourceName
    );

    IF v_unmapped > 0 THEN
        RAISE EXCEPTION '% source names could not be mapped to an employee', v_unmapped;
    END IF;
END $$;

-- =============================================================================
-- STEP 3: Warehouse.ManagerName  ->  Warehouse.ManagerID
-- New relationship "Manages": AdministrativeStaff 1 : N Warehouse
-- =============================================================================
ALTER TABLE Warehouse ADD COLUMN ManagerID INT;

UPDATE Warehouse w
SET    ManagerID = m.EmployeeID
FROM   migration.StaffMap m
WHERE  m.SourceRole = 'Manager'
  AND  m.SourceName = w.ManagerName;

ALTER TABLE Warehouse ALTER COLUMN ManagerID SET NOT NULL;

ALTER TABLE Warehouse
    ADD CONSTRAINT fk_warehouse_manager FOREIGN KEY (ManagerID)
        REFERENCES AdministrativeStaff (EmployeeID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE;

-- =============================================================================
-- STEP 4: EquipmentLoan.BorrowerName  ->  EquipmentLoan.BorrowerID
-- New relationship "Borrows": Employee 1 : N EquipmentLoan
-- =============================================================================
ALTER TABLE EquipmentLoan ADD COLUMN BorrowerID INT;

UPDATE EquipmentLoan l
SET    BorrowerID = m.EmployeeID
FROM   migration.StaffMap m
WHERE  m.SourceRole = 'Borrower'
  AND  m.SourceName = l.BorrowerName;

ALTER TABLE EquipmentLoan ALTER COLUMN BorrowerID SET NOT NULL;

ALTER TABLE EquipmentLoan
    ADD CONSTRAINT fk_loan_borrower FOREIGN KEY (BorrowerID)
        REFERENCES Employee (EmployeeID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE;

-- =============================================================================
-- STEP 5: Validate the links while the original names still exist
-- =============================================================================
DO $$
DECLARE
    v_bad INT;
BEGIN
    -- Going back through the map must return the original manager name.
    SELECT COUNT(*) INTO v_bad
    FROM   Warehouse w
    LEFT JOIN migration.StaffMap m
           ON m.SourceRole = 'Manager' AND m.EmployeeID = w.ManagerID
    WHERE  m.SourceName IS DISTINCT FROM w.ManagerName;
    IF v_bad > 0 THEN
        RAISE EXCEPTION '% warehouses lost their original manager', v_bad;
    END IF;

    -- Going back through the map must return the original borrower name.
    SELECT COUNT(*) INTO v_bad
    FROM   EquipmentLoan l
    LEFT JOIN migration.StaffMap m
           ON m.SourceRole = 'Borrower' AND m.EmployeeID = l.BorrowerID
    WHERE  m.SourceName IS DISTINCT FROM l.BorrowerName;
    IF v_bad > 0 THEN
        RAISE EXCEPTION '% loans lost their original borrower', v_bad;
    END IF;

    -- Nobody borrows equipment before being hired.
    SELECT COUNT(*) INTO v_bad
    FROM   EquipmentLoan l
    JOIN   Employee e ON e.EmployeeID = l.BorrowerID
    WHERE  l.LoanDate < e.HireDate;
    IF v_bad > 0 THEN
        RAISE EXCEPTION '% loans predate the hire date of their borrower', v_bad;
    END IF;
END $$;

-- =============================================================================
-- STEP 6: Drop the redundant text columns
-- A person's name depends on EmployeeID, not on the warehouse or the loan, so
-- keeping it here would break 3NF. The old values remain in migration.StaffMap.
-- =============================================================================
ALTER TABLE Warehouse     DROP COLUMN ManagerName;
ALTER TABLE EquipmentLoan DROP COLUMN BorrowerName;

-- =============================================================================
-- STEP 7: Indexes on the new foreign keys
-- PostgreSQL does not index foreign keys automatically. These support the joins
-- between the divisions and the RESTRICT check when an employee is deleted.
-- =============================================================================
CREATE INDEX idx_warehouse_managerid ON Warehouse (ManagerID);
CREATE INDEX idx_loan_borrowerid     ON EquipmentLoan (BorrowerID);

-- =============================================================================
-- STEP 8: Document the new columns inside the database
-- =============================================================================
COMMENT ON COLUMN Warehouse.ManagerID IS
    'Administrative employee who manages the warehouse. Replaced ManagerName in Stage C.';
COMMENT ON COLUMN EquipmentLoan.BorrowerID IS
    'Employee who borrowed the equipment. Replaced BorrowerName in Stage C.';
COMMENT ON TABLE migration.StaffMap IS
    'Original Logistics person names and the employee each was mapped to. The mapping is an integration decision: the source names were placeholders.';

-- =============================================================================
-- STEP 9: Row counts after the integration. Any lost or added row cancels it.
-- =============================================================================
UPDATE migration.RowAudit a
SET    RowsAfter = c.Cnt
FROM (
              SELECT 'department' AS TableName, COUNT(*) AS Cnt FROM Department
    UNION ALL SELECT 'employee',            COUNT(*) FROM Employee
    UNION ALL SELECT 'academicstaff',       COUNT(*) FROM AcademicStaff
    UNION ALL SELECT 'administrativestaff', COUNT(*) FROM AdministrativeStaff
    UNION ALL SELECT 'attendancerecord',    COUNT(*) FROM AttendanceRecord
    UNION ALL SELECT 'trainingcourse',      COUNT(*) FROM TrainingCourse
    UNION ALL SELECT 'employee_training',   COUNT(*) FROM Employee_Training
    UNION ALL SELECT 'campusroom',          COUNT(*) FROM CampusRoom
    UNION ALL SELECT 'warehouse',           COUNT(*) FROM Warehouse
    UNION ALL SELECT 'storagezone',         COUNT(*) FROM StorageZone
    UNION ALL SELECT 'supplier',            COUNT(*) FROM Supplier
    UNION ALL SELECT 'catalogitem',         COUNT(*) FROM CatalogItem
    UNION ALL SELECT 'consumableitem',      COUNT(*) FROM ConsumableItem
    UNION ALL SELECT 'fixedassetitem',      COUNT(*) FROM FixedAssetItem
    UNION ALL SELECT 'warehousestock',      COUNT(*) FROM WarehouseStock
    UNION ALL SELECT 'purchaseorder',       COUNT(*) FROM PurchaseOrder
    UNION ALL SELECT 'purchaseorderline',   COUNT(*) FROM PurchaseOrderLine
    UNION ALL SELECT 'equipmentloan',       COUNT(*) FROM EquipmentLoan
) AS c
WHERE c.TableName = a.TableName;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM migration.RowAudit
               WHERE  RowsAfter IS DISTINCT FROM RowsBefore) THEN
        RAISE EXCEPTION 'Row counts changed during the integration';
    END IF;
END $$;

COMMIT;

-- =============================================================================
-- RESULT
-- =============================================================================
SELECT Division, TableName, RowsBefore, RowsAfter,
       RowsAfter - RowsBefore AS Difference
FROM   migration.RowAudit
ORDER  BY Division, TableName;
