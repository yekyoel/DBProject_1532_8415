-- =============================================================================
-- verify_integration.sql
-- Read-only checks of the integrated database. Run after Integrate.sql and
-- Views.sql. Every line must show PASS.
-- =============================================================================
WITH checks (No, CheckName, Expected, Actual) AS (
    SELECT 1, 'Business tables in schema public', 18,
           (SELECT COUNT(*) FROM information_schema.tables
            WHERE table_schema = 'public' AND table_type = 'BASE TABLE')
    UNION ALL SELECT 2, 'Tables whose row count changed', 0,
           (SELECT COUNT(*) FROM migration.RowAudit WHERE RowsAfter IS DISTINCT FROM RowsBefore)
    UNION ALL SELECT 3, 'Tables without a primary key', 0,
           (SELECT COUNT(*) FROM pg_class c
            WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'r'
              AND NOT EXISTS (SELECT 1 FROM pg_constraint p WHERE p.conrelid = c.oid AND p.contype = 'p'))
    UNION ALL SELECT 4, 'Foreign keys in schema public', 20,
           (SELECT COUNT(*) FROM pg_constraint
            WHERE connamespace = 'public'::regnamespace AND contype = 'f')
    UNION ALL SELECT 5, 'Constraints that are not validated', 0,
           (SELECT COUNT(*) FROM pg_constraint
            WHERE connamespace = 'public'::regnamespace AND NOT convalidated)
    UNION ALL SELECT 6, 'Warehouses whose manager is not administrative staff', 0,
           (SELECT COUNT(*) FROM Warehouse w
            LEFT JOIN AdministrativeStaff a ON a.EmployeeID = w.ManagerID
            WHERE a.EmployeeID IS NULL)
    UNION ALL SELECT 7, 'Loans whose borrower does not exist', 0,
           (SELECT COUNT(*) FROM EquipmentLoan l
            LEFT JOIN Employee e ON e.EmployeeID = l.BorrowerID
            WHERE e.EmployeeID IS NULL)
    UNION ALL SELECT 8, 'Loans that predate the hire date of the borrower', 0,
           (SELECT COUNT(*) FROM EquipmentLoan l
            JOIN Employee e ON e.EmployeeID = l.BorrowerID
            WHERE l.LoanDate < e.HireDate)
    UNION ALL SELECT 9, 'Original manager names kept in StaffMap', 500,
           (SELECT COUNT(*) FROM migration.StaffMap WHERE SourceRole = 'Manager')
    UNION ALL SELECT 10, 'Original borrower names kept in StaffMap', 300,
           (SELECT COUNT(*) FROM migration.StaffMap WHERE SourceRole = 'Borrower')
    UNION ALL SELECT 11, 'Old text columns still present', 0,
           (SELECT COUNT(*) FROM information_schema.columns
            WHERE table_schema = 'public'
              AND table_name IN ('warehouse', 'equipmentloan')
              AND column_name IN ('managername', 'borrowername'))
    UNION ALL SELECT 12, 'Catalog items that are not in exactly one subtype', 0,
           (SELECT COUNT(*) FROM CatalogItem c
            LEFT JOIN ConsumableItem x ON x.ItemID = c.ItemID
            LEFT JOIN FixedAssetItem f ON f.ItemID = c.ItemID
            WHERE (x.ItemID IS NULL) = (f.ItemID IS NULL))
    UNION ALL SELECT 13, 'Employees whose subtype does not match EmployeeType', 0,
           (SELECT COUNT(*) FROM Employee e
            LEFT JOIN AcademicStaff       a ON a.EmployeeID = e.EmployeeID
            LEFT JOIN AdministrativeStaff s ON s.EmployeeID = e.EmployeeID
            WHERE (e.EmployeeType = 'Academic')       <> (a.EmployeeID IS NOT NULL)
               OR (e.EmployeeType = 'Administrative') <> (s.EmployeeID IS NOT NULL))
    UNION ALL SELECT 14, 'Views', 2,
           (SELECT COUNT(*) FROM information_schema.views WHERE table_schema = 'public')
    UNION ALL SELECT 15, 'Loans missing from or duplicated in view 1', 0,
           (SELECT ABS((SELECT COUNT(*) FROM EquipmentLoan)
                     - (SELECT SUM(TotalLoans) FROM vw_employee_logistics_profile))::BIGINT)
    UNION ALL SELECT 16, 'Warehouses missing from or duplicated in view 2', 0,
           (SELECT ABS((SELECT COUNT(*) FROM Warehouse)
                     - (SELECT COUNT(*) FROM vw_warehouse_operations)))
)
SELECT No, CheckName, Expected, Actual,
       CASE WHEN Actual = Expected THEN 'PASS' ELSE 'FAIL' END AS Result
FROM   checks
ORDER  BY No;
