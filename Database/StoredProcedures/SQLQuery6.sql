-- ================================================
-- Template generated from Template Explorer using:
-- Create Procedure (New Menu).SQL
--
-- Use the Specify Values for Template Parameters 
-- command (Ctrl-Shift-M) to fill in the parameter 
-- values below.
--
-- This block of comments will not be included in
-- the definition of the procedure.
-- ================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE OR ALTER PROCEDURE dbo.usp_ItemsByCategory_Details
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
      i.Category,
      i.ItemId,
      i.Sku,
      i.Name,
      SUM(sl.QtyShipped * sol.UnitPrice) AS Revenue,
      SUM(sl.QtyShipped * ISNULL(lastp.UnitCost,0)) AS Cost,
      SUM(sl.QtyShipped * sol.UnitPrice) - SUM(sl.QtyShipped * ISNULL(lastp.UnitCost,0)) AS Margin
    FROM ShipmentLines sl
    INNER JOIN Shipments sh ON sl.ShipId = sh.ShipId
    INNER JOIN SalesOrderLines sol ON sl.SoLineId = sol.SoLineId
    INNER JOIN SalesOrders so ON sol.SoId = so.SoId
    INNER JOIN Customers c ON so.CustomerId = c.CustomerId
    INNER JOIN Items i ON sol.ItemId = i.ItemId
    OUTER APPLY (
       SELECT TOP (1) pol.UnitCost
       FROM PurchaseOrderLines pol
       INNER JOIN PurchaseOrders p ON pol.PoId = p.PoId
       WHERE pol.ItemId = sol.ItemId
         AND p.PoDate <= sh.ShipDate
       ORDER BY p.PoDate DESC, p.PoId DESC
    ) lastp(UnitCost)
    WHERE sh.ShipDate BETWEEN @StartDate AND @EndDate
      AND (NOT EXISTS (SELECT 1 FROM @Segments) OR c.Segment IN (SELECT Segment FROM @Segments))
    GROUP BY i.Category, i.ItemId, i.Sku, i.Name
    ORDER BY i.Category, Margin DESC;
END;
GO
