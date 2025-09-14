GO
IF OBJECT_ID('dbo.usp_PostReceipt', 'P') IS NOT NULL DROP PROC dbo.usp_PostReceipt;
GO
CREATE PROCEDURE dbo.usp_PostReceipt
    @ReceiptId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        -- Prevent double posting
        IF EXISTS (SELECT 1 FROM InventoryLedger WHERE TxnRef = 'Receipt:' + CAST(@ReceiptId AS NVARCHAR(20)))
        BEGIN
            RAISERROR('Receipt %d already posted', 16, 1, @ReceiptId);
            ROLLBACK TRAN;
            RETURN 2;
        END

        INSERT INTO InventoryLedger (ItemId, TxnType, QtySigned, TxnRef, TxnDate)
        SELECT
            pol.ItemId,
            'R',
            rl.QtyReceived,
            'Receipt:' + CAST(rl.ReceiptId AS NVARCHAR(20)),
            r.ReceiptDate
        FROM ReceiptLines rl
        INNER JOIN Receipts r ON rl.ReceiptId = r.ReceiptId
        INNER JOIN PurchaseOrderLines pol ON rl.PoLineId = pol.PoLineId
        WHERE rl.ReceiptId = @ReceiptId;

        COMMIT TRANSACTION;
        RETURN 0;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR('usp_PostReceipt failed: %s', 16, 1, @ErrMsg);
        RETURN 1;
    END CATCH
END
GO

IF OBJECT_ID('dbo.usp_PostShipment', 'P') IS NOT NULL DROP PROC dbo.usp_PostShipment;
GO
CREATE PROCEDURE dbo.usp_PostShipment
    @ShipId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Prevent double posting
        IF EXISTS (SELECT 1 FROM InventoryLedger WHERE TxnRef = 'Ship:' + CAST(@ShipId AS NVARCHAR(20)))
        BEGIN
            RAISERROR('Shipment %d already posted', 16, 1, @ShipId);
            ROLLBACK TRAN;
            RETURN 2;
        END

        -- Aggregate required qty per Item for this shipment
        ;WITH ToShip AS (
            SELECT
                sol.ItemId,
                SUM(sl.QtyShipped) AS QtyToShip
            FROM ShipmentLines sl
            INNER JOIN SalesOrderLines sol ON sl.SoLineId = sol.SoLineId
            WHERE sl.ShipId = @ShipId
            GROUP BY sol.ItemId
        ),
        CurrStock AS (
            SELECT t.ItemId, ISNULL(SUM(il.QtySigned),0) AS OnHand
            FROM ToShip t
            LEFT JOIN InventoryLedger il ON il.ItemId = t.ItemId
            GROUP BY t.ItemId
        ),
        CheckNeg AS (
            SELECT t.ItemId, t.QtyToShip, ISNULL(s.OnHand,0) AS OnHand, (ISNULL(s.OnHand,0) - t.QtyToShip) AS Projected
            FROM ToShip t
            LEFT JOIN CurrStock s ON s.ItemId = t.ItemId
        )
        SELECT * INTO #CheckNeg FROM CheckNeg;

        IF EXISTS (SELECT 1 FROM #CheckNeg WHERE Projected < 0)
        BEGIN
            DECLARE @msg NVARCHAR(4000) = (SELECT STRING_AGG(CONCAT('ItemId=', ItemId, ' proj=', Projected), '; ') FROM #CheckNeg WHERE Projected < 0);
            RAISERROR('Shipment would create negative stock: %s', 16, 1, @msg);
            DROP TABLE #CheckNeg;
            ROLLBACK TRAN;
            RETURN 3;
        END
        DROP TABLE #CheckNeg;

        -- Insert negative QtySigned entries for each shipment line
        INSERT INTO InventoryLedger (ItemId, TxnType, QtySigned, TxnRef, TxnDate)
        SELECT sol.ItemId, 'S', -sl.QtyShipped, 'Ship:' + CAST(sl.ShipId AS NVARCHAR(20)), s.ShipDate
        FROM ShipmentLines sl
        INNER JOIN SalesOrderLines sol ON sl.SoLineId = sol.SoLineId
        INNER JOIN Shipments s ON sl.ShipId = s.ShipId
        WHERE sl.ShipId = @ShipId;

        COMMIT TRANSACTION;
        RETURN 0;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR('usp_PostShipment failed: %s', 16, 1, @ErrMsg);
        RETURN 1;
    END CATCH
END
GO

IF OBJECT_ID('dbo.usp_TopItemsByMargin','P') IS NOT NULL DROP PROC dbo.usp_TopItemsByMargin;
GO
CREATE PROCEDURE dbo.usp_TopItemsByMargin
    @StartDate DATE,
    @EndDate DATE,
    @TopN INT = 5
AS
BEGIN
    SET NOCOUNT ON;

    /*
      For each shipped line between @StartDate and @EndDate:
        revenue = QtyShipped * SalesOrderLines.UnitPrice
        cost = QtyShipped * last known UnitCost from PurchaseOrderLines where PoDate <= Shipment.ShipDate (TOP 1 by PoDate desc)
        margin = revenue - cost
    */
    SELECT TOP (@TopN)
        i.ItemId,
        i.Sku,
        i.[Name],
        SUM(CASE WHEN sh.ShipDate BETWEEN @StartDate AND @EndDate THEN (sl.QtyShipped * sol.UnitPrice) ELSE 0 END) AS Revenue,
        SUM(CASE WHEN sh.ShipDate BETWEEN @StartDate AND @EndDate THEN (sl.QtyShipped * ISNULL(lastp.UnitCost,0)) ELSE 0 END) AS Cost,
        SUM(CASE WHEN sh.ShipDate BETWEEN @StartDate AND @EndDate THEN (sl.QtyShipped * sol.UnitPrice) - (sl.QtyShipped * ISNULL(lastp.UnitCost,0)) ELSE 0 END) AS Margin
    FROM ShipmentLines sl
    INNER JOIN Shipments sh ON sl.ShipId = sh.ShipId
    INNER JOIN SalesOrderLines sol ON sl.SoLineId = sol.SoLineId
    INNER JOIN Items i ON sol.ItemId = i.ItemId
    OUTER APPLY (
        SELECT TOP (1) pol.UnitCost
        FROM PurchaseOrderLines pol
        INNER JOIN PurchaseOrders p ON pol.PoId = p.PoId
        WHERE pol.ItemId = i.ItemId AND p.PoDate <= sh.ShipDate
        ORDER BY p.PoDate DESC, p.PoId DESC
    ) AS lastp(UnitCost)
    WHERE sh.ShipDate BETWEEN @StartDate AND @EndDate
    GROUP BY i.ItemId, i.Sku, i.[Name]
    ORDER BY Margin DESC;
END
GO