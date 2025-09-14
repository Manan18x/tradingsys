CREATE OR ALTER PROCEDURE dbo.usp_StockMovement
    @ItemSku NVARCHAR(50) = NULL,
    @FromDate DATE,
    @ToDate   DATE
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
      i.ItemId,
      i.Sku,
      i.Name AS ItemName,
      il.TxnDate,
      il.TxnType,
      il.QtySigned,
      il.TxnRef,
      SUM(il.QtySigned) OVER (PARTITION BY il.ItemId ORDER BY il.TxnDate, il.LedgerId
                              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS RunningBalance
    FROM InventoryLedger il
    INNER JOIN Items i ON il.ItemId = i.ItemId
    WHERE (@ItemSku IS NULL OR i.Sku = @ItemSku)
      AND il.TxnDate BETWEEN @FromDate AND @ToDate
    ORDER BY i.Sku, il.TxnDate, il.LedgerId;
END;
GO
