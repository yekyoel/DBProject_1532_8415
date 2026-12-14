-- =============================================================================
-- external_queries_adapted.sql
-- Five Stage B queries of the Logistics division (DBProject_0837_0199) used the
-- columns ManagerName and BorrowerName, which were replaced by foreign keys in
-- Integrate.sql. These are the adapted versions. The only change is that the
-- name now comes from Employee. Their other seven queries run unchanged.
-- =============================================================================

-- Q2a: stock below the minimum threshold (JOIN)
SELECT
    w.WarehouseID,
    w.WarehouseName,
    w.BuildingLocation,
    e.FirstName || ' ' || e.LastName AS ManagerName,
    ci.ItemID,
    ci.ItemName,
    ci.ItemCategory,
    ws.CurrentQuantity,
    ci.MinStockThreshold,
    (ci.MinStockThreshold - ws.CurrentQuantity) AS ShortageAmount,
    ws.LastCountDate,
    EXTRACT(YEAR  FROM ws.LastCountDate)  AS CountYear,
    EXTRACT(MONTH FROM ws.LastCountDate)  AS CountMonth,
    EXTRACT(DAY   FROM ws.LastCountDate)  AS CountDay
FROM WarehouseStock ws
JOIN Warehouse   w  ON w.WarehouseID = ws.WarehouseID
JOIN Employee    e  ON e.EmployeeID  = w.ManagerID
JOIN CatalogItem ci ON ci.ItemID     = ws.ItemID
WHERE ws.CurrentQuantity < ci.MinStockThreshold
ORDER BY ShortageAmount DESC, w.WarehouseName;

-- Q2b: the same question with correlated sub-queries
SELECT
    w.WarehouseID,
    w.WarehouseName,
    w.BuildingLocation,
    (SELECT e.FirstName || ' ' || e.LastName FROM Employee e WHERE e.EmployeeID = w.ManagerID) AS ManagerName,
    ws.ItemID,
    (SELECT ci.ItemName        FROM CatalogItem ci WHERE ci.ItemID = ws.ItemID) AS ItemName,
    (SELECT ci.ItemCategory    FROM CatalogItem ci WHERE ci.ItemID = ws.ItemID) AS ItemCategory,
    ws.CurrentQuantity,
    (SELECT ci.MinStockThreshold FROM CatalogItem ci WHERE ci.ItemID = ws.ItemID) AS MinStockThreshold,
    ws.LastCountDate,
    EXTRACT(YEAR  FROM ws.LastCountDate) AS CountYear,
    EXTRACT(MONTH FROM ws.LastCountDate) AS CountMonth
FROM WarehouseStock ws
JOIN Warehouse w ON w.WarehouseID = ws.WarehouseID
WHERE ws.CurrentQuantity < (
    SELECT ci.MinStockThreshold
    FROM   CatalogItem ci
    WHERE  ci.ItemID = ws.ItemID
)
ORDER BY (
    (SELECT ci.MinStockThreshold FROM CatalogItem ci WHERE ci.ItemID = ws.ItemID)
    - ws.CurrentQuantity
) DESC;

-- Q3a: overdue loans (JOIN)
SELECT
    el.LoanID,
    e.FirstName || ' ' || e.LastName AS BorrowerName,
    ci.ItemName,
    fa.Manufacturer,
    fa.ModelName,
    el.SerialNumber,
    cr.BuildingName,
    cr.RoomNumber,
    cr.RoomType,
    el.LoanDate,
    el.DueDate,
    EXTRACT(YEAR  FROM el.LoanDate) AS LoanYear,
    EXTRACT(MONTH FROM el.LoanDate) AS LoanMonth,
    EXTRACT(DAY   FROM el.LoanDate) AS LoanDay,
    (CURRENT_DATE - el.DueDate)     AS DaysOverdue
FROM EquipmentLoan el
JOIN Employee       e  ON e.EmployeeID = el.BorrowerID
JOIN FixedAssetItem fa ON fa.ItemID  = el.ItemID
JOIN CatalogItem    ci ON ci.ItemID  = fa.ItemID
JOIN CampusRoom     cr ON cr.RoomID  = el.RoomID
WHERE el.ReturnDate      IS NULL
  AND el.ReturnCondition = 'InLoan'
  AND el.DueDate         < CURRENT_DATE
ORDER BY DaysOverdue DESC;

-- Q3b: overdue loans (IN)
SELECT
    el.LoanID,
    (SELECT e.FirstName || ' ' || e.LastName FROM Employee e WHERE e.EmployeeID = el.BorrowerID) AS BorrowerName,
    el.SerialNumber,
    el.LoanDate,
    el.DueDate,
    EXTRACT(YEAR  FROM el.DueDate)  AS DueYear,
    EXTRACT(MONTH FROM el.DueDate)  AS DueMonth,
    (CURRENT_DATE - el.DueDate)     AS DaysOverdue,
    (SELECT ci.ItemName
     FROM   CatalogItem ci
     JOIN   FixedAssetItem fa2 ON fa2.ItemID = ci.ItemID
     WHERE  fa2.ItemID = el.ItemID)   AS ItemName,
    (SELECT cr.BuildingName || ' Room ' || cr.RoomNumber
     FROM   CampusRoom cr
     WHERE  cr.RoomID = el.RoomID)    AS Location
FROM EquipmentLoan el
WHERE el.LoanID IN (
    SELECT lsub.LoanID
    FROM   EquipmentLoan lsub
    WHERE  lsub.ReturnDate      IS NULL
      AND  lsub.ReturnCondition = 'InLoan'
      AND  lsub.DueDate         < CURRENT_DATE
)
ORDER BY DaysOverdue DESC;

-- Q5: warehouses ranked by damaged returns
SELECT
    w.WarehouseID,
    w.WarehouseName,
    e.FirstName || ' ' || e.LastName AS ManagerName,
    COUNT(el.LoanID)                              AS TotalDamagedReturns,
    MIN(el.ReturnDate)                            AS EarliestDamagedReturn,
    MAX(el.ReturnDate)                            AS LatestDamagedReturn,
    EXTRACT(YEAR FROM MAX(el.ReturnDate))         AS LastDmgYear,
    ROUND(AVG(el.DueDate - el.LoanDate), 1)      AS AvgLoanDurationDays
FROM EquipmentLoan el
JOIN Warehouse w ON w.WarehouseID = el.WarehouseID
JOIN Employee  e ON e.EmployeeID  = w.ManagerID
WHERE el.ReturnCondition = 'Damaged'
GROUP BY w.WarehouseID, w.WarehouseName, e.FirstName, e.LastName
HAVING COUNT(el.LoanID) > 0
ORDER BY TotalDamagedReturns DESC;
