-- =============================================================================
-- new_links_test.sql
-- Proves that the two new foreign keys protect the data. Every statement below
-- is expected to FAIL with the error written above it. Each runs on its own and
-- changes nothing. In psql run WITHOUT ON_ERROR_STOP; in pgAdmin run one by one.
-- =============================================================================

-- T1: a loan to an employee who does not exist  -> violates fk_loan_borrower
UPDATE EquipmentLoan SET BorrowerID = 999999 WHERE LoanID = 1;

-- T2: an academic employee as warehouse manager -> violates fk_warehouse_manager
UPDATE Warehouse
SET    ManagerID = (SELECT MIN(EmployeeID) FROM AcademicStaff)
WHERE  WarehouseID = 1;

-- T3: a warehouse without a manager             -> violates NOT NULL
UPDATE Warehouse SET ManagerID = NULL WHERE WarehouseID = 1;

-- T4: deleting an employee who manages a warehouse -> blocked by RESTRICT
DELETE FROM Employee WHERE EmployeeID = 2;
