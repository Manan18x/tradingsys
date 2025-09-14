-- Run against: CREATE DATABASE Trading; GO; USE Trading; GO;

SET NOCOUNT ON;
-- ============================
-- 1) Tables
-- ============================
CREATE TABLE Items (
    ItemId INT IDENTITY(1,1) PRIMARY KEY,
    Sku NVARCHAR(50) NOT NULL UNIQUE,
    [Name] NVARCHAR(200) NOT NULL,
    [Category] NVARCHAR(100) NULL,
    UnitPrice DECIMAL(12,2) NULL,
    Active BIT NOT NULL DEFAULT 1
);

CREATE TABLE Vendors (
    VendorId INT IDENTITY(1,1) PRIMARY KEY,
    [Name] NVARCHAR(200) NOT NULL,
    City NVARCHAR(100) NULL
);

CREATE TABLE Customers (
    CustomerId INT IDENTITY(1,1) PRIMARY KEY,
    [Name] NVARCHAR(200) NOT NULL,
    City NVARCHAR(100) NULL,
    Segment NVARCHAR(50) NULL
);

CREATE TABLE PurchaseOrders (
    PoId INT IDENTITY(1,1) PRIMARY KEY,
    PoNo NVARCHAR(50) NOT NULL UNIQUE,
    VendorId INT NOT NULL,
    PoDate DATE NOT NULL,
    [Status] NVARCHAR(20) NULL,
    CONSTRAINT FK_PurchaseOrders_Vendors FOREIGN KEY (VendorId) REFERENCES Vendors(VendorId)
);

CREATE TABLE PurchaseOrderLines (
    PoLineId INT IDENTITY(1,1) PRIMARY KEY,
    PoId INT NOT NULL,
    ItemId INT NOT NULL,
    QtyOrdered INT NOT NULL CHECK (QtyOrdered >= 0),
    UnitCost DECIMAL(12,2) NOT NULL CHECK (UnitCost >= 0),
    CONSTRAINT FK_POL_Po FOREIGN KEY (PoId) REFERENCES PurchaseOrders(PoId),
    CONSTRAINT FK_POL_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId)
);

CREATE TABLE Receipts (
    ReceiptId INT IDENTITY(1,1) PRIMARY KEY,
    PoId INT NOT NULL,
    ReceiptDate DATE NOT NULL,
    CONSTRAINT FK_Receipts_PO FOREIGN KEY (PoId) REFERENCES PurchaseOrders(PoId)
);

CREATE TABLE ReceiptLines (
    ReceiptLineId INT IDENTITY(1,1) PRIMARY KEY,
    ReceiptId INT NOT NULL,
    PoLineId INT NOT NULL,
    QtyReceived INT NOT NULL CHECK (QtyReceived >= 0),
    CONSTRAINT FK_RL_Receipt FOREIGN KEY (ReceiptId) REFERENCES Receipts(ReceiptId),
    CONSTRAINT FK_RL_PoLine FOREIGN KEY (PoLineId) REFERENCES PurchaseOrderLines(PoLineId)
);

CREATE TABLE SalesOrders (
    SoId INT IDENTITY(1,1) PRIMARY KEY,
    SoNo NVARCHAR(50) NOT NULL UNIQUE,
    CustomerId INT NOT NULL,
    SoDate DATE NOT NULL,
    [Status] NVARCHAR(20) NULL,
    CONSTRAINT FK_SalesOrders_Customers FOREIGN KEY (CustomerId) REFERENCES Customers(CustomerId)
);

CREATE TABLE SalesOrderLines (
    SoLineId INT IDENTITY(1,1) PRIMARY KEY,
    SoId INT NOT NULL,
    ItemId INT NOT NULL,
    QtyOrdered INT NOT NULL CHECK (QtyOrdered >= 0),
    UnitPrice DECIMAL(12,2) NOT NULL CHECK (UnitPrice >= 0),
    CONSTRAINT FK_SOL_So FOREIGN KEY (SoId) REFERENCES SalesOrders(SoId),
    CONSTRAINT FK_SOL_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId)
);

CREATE TABLE Shipments (
    ShipId INT IDENTITY(1,1) PRIMARY KEY,
    SoId INT NOT NULL,
    ShipDate DATE NOT NULL,
    CONSTRAINT FK_Shipments_So FOREIGN KEY (SoId) REFERENCES SalesOrders(SoId)
);

CREATE TABLE ShipmentLines (
    ShipLineId INT IDENTITY(1,1) PRIMARY KEY,
    ShipId INT NOT NULL,
    SoLineId INT NOT NULL,
    QtyShipped INT NOT NULL CHECK (QtyShipped >= 0),
    CONSTRAINT FK_SL_Ship FOREIGN KEY (ShipId) REFERENCES Shipments(ShipId),
    CONSTRAINT FK_SL_SoLine FOREIGN KEY (SoLineId) REFERENCES SalesOrderLines(SoLineId)
);

CREATE TABLE InventoryLedger (
    LedgerId INT IDENTITY(1,1) PRIMARY KEY,
    ItemId INT NOT NULL,
    TxnType CHAR(1) NOT NULL CHECK (TxnType IN ('R','S','A')), -- R=Receipt, S=Shipment, A=Adjustment
    QtySigned INT NOT NULL, -- positive for receipts/adjustments, negative for shipments
    TxnRef NVARCHAR(100) NULL, -- e.g. 'Receipt:123', 'Ship:45'
    TxnDate DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_IL_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId)
);

CREATE TABLE [Users] (
    UserId INT IDENTITY(1,1) PRIMARY KEY,
    Username NVARCHAR(100) NOT NULL UNIQUE,
    PasswordHash VARBINARY(256) NOT NULL,
    [Role] NVARCHAR(20) NOT NULL
);


