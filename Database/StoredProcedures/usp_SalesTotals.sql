CREATE OR ALTER PROCEDURE dbo.usp_SalesTotals
    @StartDate DATE,
    @EndDate   DATE,
    @CustomerSegments NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Segments TABLE(Segment NVARCHAR(100));
    IF @CustomerSegments IS NOT NULL AND LTRIM(RTRIM(@CustomerSegments)) <> ''
    BEGIN
        INSERT INTO @Segments (Segment)
        SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(@CustomerSegments, ',');
    END

    SELECT
      SUM(sl.QtyShipped * sol.UnitPrice) AS TotalRevenue,
      SUM(sl.QtyShipped * ISNULL(lastp.UnitCost,0)) AS TotalCost,
      CASE WHEN SUM(sl.QtyShipped * sol.UnitPrice) = 0 THEN 0
           ELSE 100.0 * (SUM(sl.QtyShipped * sol.UnitPrice) - SUM(sl.QtyShipped * ISNULL(lastp.UnitCost,0)))
                / SUM(sl.QtyShipped * sol.UnitPrice)
      END AS GrossMarginPct
    FROM ShipmentLines sl
    INNER JOIN Shipments sh ON sl.ShipId = sh.ShipId
    INNER JOIN SalesOrderLines sol ON sl.SoLineId = sol.SoLineId
    INNER JOIN SalesOrders so ON sol.SoId = so.SoId
    INNER JOIN Customers c ON so.CustomerId = c.CustomerId
    OUTER APPLY (
       SELECT TOP (1) pol.UnitCost
       FROM PurchaseOrderLines pol
       INNER JOIN PurchaseOrders p ON pol.PoId = p.PoId
       WHERE pol.ItemId = sol.ItemId
         AND p.PoDate <= sh.ShipDate
       ORDER BY p.PoDate DESC, p.PoId DESC
    ) AS lastp(UnitCost)
    WHERE sh.ShipDate BETWEEN @StartDate AND @EndDate
      AND (NOT EXISTS (SELECT 1 FROM @Segments) OR c.Segment IN (SELECT Segment FROM @Segments));
END;
