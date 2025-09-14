INSERT INTO [Users] (Username, PasswordHash, [Role])
VALUES
('admin', HASHBYTES('SHA2_256','P@ssw0rd!'), 'Admin'),
('ops', HASHBYTES('SHA2_256','ops12345'), 'Ops');

-- Vendors
INSERT INTO Vendors ([Name], City) VALUES ('Apex Supplies','Mumbai'),('Global Traders','Delhi');

-- Customers (5)
INSERT INTO Customers ([Name], City, Segment) VALUES
('Acme Corp','Mumbai','Enterprise'),
('Beta Retail','Pune','Retail'),
('Gamma Wholesales','Chennai','Wholesale'),
('Delta Outlet','Bengaluru','Retail'),
('Epsilon Online','Kolkata','Ecommerce');

-- Items (~10)
INSERT INTO Items (Sku, [Name], [Category], UnitPrice) VALUES
('ITM001','Widget A','Hardware', 10.00),
('ITM002','Widget B','Hardware', 15.00),
('ITM003','Gadget C','Electronics', 25.00),
('ITM004','Gizmo D','Electronics', 40.00),
('ITM005','Thing E','Household', 7.50),
('ITM006','Thing F','Household', 12.00),
('ITM007','Part G','Components', 5.00),
('ITM008','Part H','Components', 3.50),
('ITM009','Accessory I','Accessories', 2.25),
('ITM010','Accessory J','Accessories', 9.99);

-- Create a PO with lines for some items
INSERT INTO PurchaseOrders (PoNo, VendorId, PoDate, [Status])
VALUES ('PO-1000', 1, '2025-01-10', 'Open'),
       ('PO-1001', 2, '2025-01-12', 'Open');

INSERT INTO PurchaseOrderLines (PoId, ItemId, QtyOrdered, UnitCost)
VALUES
(1, 1, 100, 6.00), -- ITM001
(1, 2, 50, 9.00),
(1, 3, 30, 18.00),
(2, 4, 25, 28.00),
(2, 5, 200, 4.00);

-- Receipt for PO-1000
INSERT INTO Receipts (PoId, ReceiptDate) VALUES (1, '2025-01-15');
INSERT INTO ReceiptLines (ReceiptId, PoLineId, QtyReceived)
VALUES (1, 1, 100), -- ITM001
       (1, 2, 50),
       (1, 3, 30);

-- Receipt for PO-1001 (partial)
INSERT INTO Receipts (PoId, ReceiptDate) VALUES (2, '2025-01-20');
INSERT INTO ReceiptLines (ReceiptId, PoLineId, QtyReceived)
VALUES (2, 4, 25),
       (2, 5, 150);

-- Post the receipts (populate InventoryLedger)
EXEC dbo.usp_PostReceipt @ReceiptId = 1;
EXEC dbo.usp_PostReceipt @ReceiptId = 2;

-- Sales Orders
INSERT INTO SalesOrders (SoNo, CustomerId, SoDate, [Status])
VALUES ('SO-2000', 1, '2025-02-01', 'Open'),
       ('SO-2001', 2, '2025-02-05', 'Open');

INSERT INTO SalesOrderLines (SoId, ItemId, QtyOrdered, UnitPrice)
VALUES (1, 1, 10, 10.00), -- sell 10 of ITM001
       (1, 3, 5, 25.00),
       (2, 2, 20, 15.00);

-- Create shipments for the sales orders
INSERT INTO Shipments (SoId, ShipDate) VALUES (1, '2025-02-02'), (2, '2025-02-06');

INSERT INTO ShipmentLines (ShipId, SoLineId, QtyShipped)
VALUES (1, 1, 10), -- ship 10 of ITM001
       (1, 2, 5),
       (2, 3, 20);

-- Post shipments (this will insert negative ledger entries; will fail if stock insufficient)
EXEC dbo.usp_PostShipment @ShipId = 1;
EXEC dbo.usp_PostShipment @ShipId = 2;

-- Final sanity check: view stock
SELECT i.ItemId, i.Sku, i.[Name], ISNULL(s.OnHand,0) AS OnHand
FROM Items i
LEFT JOIN dbo.vw_StockOnHand s ON i.ItemId = s.ItemId
ORDER BY i.ItemId;

-- Done