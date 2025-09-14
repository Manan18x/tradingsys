IF OBJECT_ID('dbo.vw_StockOnHand') IS NOT NULL DROP VIEW dbo.vw_StockOnHand;
GO
CREATE VIEW dbo.vw_StockOnHand
AS
SELECT
    ItemId,
    SUM(QtySigned) AS OnHand
FROM dbo.InventoryLedger
GROUP BY ItemId;
GO