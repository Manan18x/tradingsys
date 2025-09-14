CREATE NONCLUSTERED INDEX IX_InventoryLedger_Item_TxnDate
ON InventoryLedger(ItemId, TxnDate)
INCLUDE (QtySigned, TxnRef);

CREATE NONCLUSTERED INDEX IX_ShipmentLines_SoLineId
ON ShipmentLines(SoLineId)
INCLUDE (QtyShipped, ShipId);