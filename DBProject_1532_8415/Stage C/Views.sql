-- =============================================================================
-- Views.sql
-- Stage C: Two business views over the integrated database, two queries on each
-- Project: DBProject_1532_8415
-- Authors: Yoel Yekutiel, Itai Ben Ami
-- =============================================================================
-- Run after Integrate.sql. Both views use the relationships that were created
-- by the integration: Warehouse.ManagerID and EquipmentLoan.BorrowerID.
-- =============================================================================

-- =============================================================================
-- VIEW 1 (HR division): vw_employee_logistics_profile
-- One row per employee who manages a warehouse or has borrowed equipment.
-- Business need: before this stage HR could not see which college property an
-- employee is responsible for, or how well that employee looks after it.
--
-- Loans and warehouses are aggregated separately BEFORE the join. Joining both
-- tables directly to Employee would multiply the rows and inflate the counts.
-- =============================================================================
CREATE OR REPLACE VIEW vw_employee_logistics_profile AS
WITH LoanStats AS (
    SELECT BorrowerID,
           COUNT(*)                                            AS TotalLoans,
           COUNT(*) FILTER (WHERE ReturnDate > DueDate)        AS LateReturns,
           COUNT(*) FILTER (WHERE ReturnCondition = 'Damaged') AS DamagedReturns,
           MAX(LoanDate)                                       AS LastLoanDate
    FROM   EquipmentLoan
    GROUP  BY BorrowerID
),
ManagerStats AS (
    SELECT ManagerID,
           COUNT(*) AS ManagedWarehouses
    FROM   Warehouse
    GROUP  BY ManagerID
)
SELECT e.EmployeeID,
       e.FirstName || ' ' || e.LastName  AS EmployeeName,
       d.DepartmentName,
       e.EmployeeType,
       e.HireDate,
       COALESCE(ms.ManagedWarehouses, 0) AS ManagedWarehouses,
       COALESCE(ls.TotalLoans, 0)        AS TotalLoans,
       COALESCE(ls.LateReturns, 0)       AS LateReturns,
       COALESCE(ls.DamagedReturns, 0)    AS DamagedReturns,
       ls.LastLoanDate
FROM   Employee   e
JOIN   Department d  ON d.DepartmentID = e.DepartmentID
LEFT JOIN LoanStats    ls ON ls.BorrowerID = e.EmployeeID
LEFT JOIN ManagerStats ms ON ms.ManagerID  = e.EmployeeID
WHERE  ls.BorrowerID IS NOT NULL
   OR  ms.ManagerID  IS NOT NULL;

-- Sample of the view
SELECT *
FROM   vw_employee_logistics_profile
ORDER  BY EmployeeID
LIMIT  10;

-- -----------------------------------------------------------------------------
-- Query 1.1: Which departments return borrowed equipment late most often?
-- Use: HR decides where to hold an equipment-responsibility briefing first.
-- Departments with fewer than 5 borrowers are excluded, because a percentage
-- based on so few people is not meaningful.
-- -----------------------------------------------------------------------------
SELECT DepartmentName,
       COUNT(*)                                             AS Borrowers,
       SUM(TotalLoans)                                      AS Loans,
       SUM(LateReturns)                                     AS LateLoans,
       ROUND(100.0 * SUM(LateReturns) / SUM(TotalLoans), 1) AS LatePct
FROM   vw_employee_logistics_profile
WHERE  TotalLoans > 0
GROUP  BY DepartmentName
HAVING COUNT(*) >= 5
ORDER  BY LatePct DESC, DepartmentName;

-- -----------------------------------------------------------------------------
-- Query 1.2: Which warehouse managers store hazardous items but have never
--            completed the hazardous-materials safety course?
-- Use: HR registers them for the course. Neither division could answer this
-- alone: stock is Logistics data, course completions are HR data.
-- -----------------------------------------------------------------------------
SELECT p.EmployeeID,
       p.EmployeeName,
       p.DepartmentName,
       w.WarehouseName,
       COUNT(*)                AS HazardousItems,
       SUM(ws.CurrentQuantity) AS HazardousUnits
FROM   vw_employee_logistics_profile p
JOIN   Warehouse      w  ON w.ManagerID    = p.EmployeeID
JOIN   WarehouseStock ws ON ws.WarehouseID = w.WarehouseID
JOIN   ConsumableItem ci ON ci.ItemID      = ws.ItemID
WHERE  ci.IsHazardous = 'Y'
  AND  ws.CurrentQuantity > 0
  AND  NOT EXISTS (
           SELECT 1
           FROM   Employee_Training et
           JOIN   TrainingCourse    tc ON tc.CourseID = et.CourseID
           WHERE  et.EmployeeID = p.EmployeeID
             AND  tc.CourseName = 'Laboratory Safety & Hazardous Materials Protocol'
       )
GROUP  BY p.EmployeeID, p.EmployeeName, p.DepartmentName, w.WarehouseName
ORDER  BY HazardousUnits DESC, p.EmployeeID;

-- =============================================================================
-- VIEW 2 (Logistics & Procurement division): vw_warehouse_operations
-- One row per warehouse: who runs it, its stock shortages and its purchasing.
-- Business need: an operational picture of each warehouse, with the manager's
-- real name, level and department, which Logistics did not have before.
-- OrderedCost is the sum of PurchaseOrder.TotalCost, without cancelled orders.
-- =============================================================================
CREATE OR REPLACE VIEW vw_warehouse_operations AS
WITH StockStats AS (
    SELECT ws.WarehouseID,
           COUNT(*) AS StockedItems,
           COUNT(*) FILTER (WHERE ws.CurrentQuantity < ci.MinStockThreshold) AS LowStockItems,
           SUM(GREATEST(ci.MinStockThreshold - ws.CurrentQuantity, 0))       AS UnitsMissing
    FROM   WarehouseStock ws
    JOIN   CatalogItem    ci ON ci.ItemID = ws.ItemID
    GROUP  BY ws.WarehouseID
),
OrderStats AS (
    SELECT DestinationWarehouseID AS WarehouseID,
           COUNT(*)       FILTER (WHERE OrderStatus IN ('Pending', 'Approved')) AS OpenOrders,
           SUM(TotalCost) FILTER (WHERE OrderStatus <> 'Cancelled')             AS OrderedCost
    FROM   PurchaseOrder
    GROUP  BY DestinationWarehouseID
)
SELECT w.WarehouseID,
       w.WarehouseName,
       w.BuildingLocation,
       e.FirstName || ' ' || e.LastName AS ManagerName,
       a.ManagementLevel,
       w.PhoneExtension,
       d.DepartmentID                   AS ManagerDepartmentID,
       d.DepartmentName                 AS ManagerDepartment,
       COALESCE(ss.StockedItems, 0)     AS StockedItems,
       COALESCE(ss.LowStockItems, 0)    AS LowStockItems,
       COALESCE(ss.UnitsMissing, 0)     AS UnitsMissing,
       COALESCE(os.OpenOrders, 0)       AS OpenOrders,
       COALESCE(os.OrderedCost, 0)      AS OrderedCost
FROM   Warehouse           w
JOIN   AdministrativeStaff a ON a.EmployeeID   = w.ManagerID
JOIN   Employee            e ON e.EmployeeID   = a.EmployeeID
JOIN   Department          d ON d.DepartmentID = e.DepartmentID
LEFT JOIN StockStats ss ON ss.WarehouseID = w.WarehouseID
LEFT JOIN OrderStats os ON os.WarehouseID = w.WarehouseID;

-- Sample of the view
SELECT *
FROM   vw_warehouse_operations
ORDER  BY WarehouseID
LIMIT  10;

-- -----------------------------------------------------------------------------
-- Query 2.1: Which warehouses are below the minimum stock level and have no
--            open purchase order on the way?
-- Use: the daily call list of the procurement clerk, worst shortage first,
-- with the name and extension of the manager to contact.
-- -----------------------------------------------------------------------------
SELECT WarehouseName,
       BuildingLocation,
       ManagerName,
       PhoneExtension,
       LowStockItems,
       UnitsMissing
FROM   vw_warehouse_operations
WHERE  LowStockItems > 0
  AND  OpenOrders = 0
ORDER  BY UnitsMissing DESC, WarehouseName;

-- -----------------------------------------------------------------------------
-- Query 2.2: How much procurement is each department responsible for per year,
--            relative to its annual budget?
-- Use: shows the procurement manager where purchasing is concentrated. The
-- department is reached through the warehouse manager, so no DepartmentID
-- column had to be added to PurchaseOrder.
-- The orders cover several years while Budget is annual, so the total is divided
-- by the number of years before the two are compared.
-- -----------------------------------------------------------------------------
WITH Period AS (
    SELECT COUNT(DISTINCT EXTRACT(YEAR FROM OrderDate)) AS Years
    FROM   PurchaseOrder
)
SELECT v.ManagerDepartment,
       COUNT(*)                                  AS Warehouses,
       SUM(v.OpenOrders)                         AS OpenOrders,
       SUM(v.OrderedCost)                        AS TotalOrderedCost,
       ROUND(SUM(v.OrderedCost) / p.Years, 2)    AS AvgYearlyCost,
       d.Budget                                  AS AnnualBudget,
       ROUND(100.0 * SUM(v.OrderedCost) / p.Years / d.Budget, 2) AS YearlyCostPct
FROM   vw_warehouse_operations v
JOIN   Department d ON d.DepartmentID = v.ManagerDepartmentID
CROSS  JOIN Period p
GROUP  BY v.ManagerDepartment, d.Budget, p.Years
HAVING SUM(v.OrderedCost) > 0
ORDER  BY TotalOrderedCost DESC
LIMIT  10;
