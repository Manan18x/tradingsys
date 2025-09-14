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
CREATE OR ALTER PROCEDURE dbo.usp_RevenueByCategory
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
      ISNULL(i.Category,'(Unspecified)') AS Category,
      SUM(sl.QtyShipped * sol.UnitPrice) AS Revenue
    FROM ShipmentLines sl
    INNER JOIN Shipments sh ON sl.ShipId = sh.ShipId
    INNER JOIN SalesOrderLines sol ON sl.SoLineId = sol.SoLineId
    INNER JOIN SalesOrders so ON sol.SoId = so.SoId
    INNER JOIN Customers c ON so.CustomerId = c.CustomerId
    INNER JOIN Items i ON sol.ItemId = i.ItemId
    WHERE sh.ShipDate BETWEEN @StartDate AND @EndDate
      AND (NOT EXISTS (SELECT 1 FROM @Segments) OR c.Segment IN (SELECT Segment FROM @Segments))
    GROUP BY ISNULL(i.Category,'(Unspecified)')
    ORDER BY Revenue DESC;
END;
GO
