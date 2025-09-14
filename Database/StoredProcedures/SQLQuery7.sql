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
