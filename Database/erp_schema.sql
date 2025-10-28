-- ERP Database Schema for SQL Server
-- Provides a multi-company ERP covering finance, sales, purchasing, inventory,
-- manufacturing, rentals, HR, and linking with general ledger.

/*==============================================================*/
/* Core and Shared Tables                                       */
/*==============================================================*/
CREATE TABLE Companies (
    CompanyId            INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyCode          NVARCHAR(20)   NOT NULL UNIQUE,
    CompanyName          NVARCHAR(200)  NOT NULL,
    CurrencyCode         NVARCHAR(10)   NOT NULL,
    FiscalYearStartMonth TINYINT        NOT NULL DEFAULT 1,
    IsActive             BIT            NOT NULL DEFAULT 1,
    CreatedAt            DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),
    UpdatedAt            DATETIME2      NULL
);

CREATE TABLE Branches (
    BranchId    INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId   INT           NOT NULL,
    BranchCode  NVARCHAR(20)  NOT NULL,
    BranchName  NVARCHAR(200) NOT NULL,
    AddressLine NVARCHAR(400) NULL,
    City        NVARCHAR(100) NULL,
    State       NVARCHAR(100) NULL,
    Country     NVARCHAR(100) NULL,
    PostalCode  NVARCHAR(20)  NULL,
    IsActive    BIT           NOT NULL DEFAULT 1,
    CONSTRAINT UQ_Branch_Company_Code UNIQUE (CompanyId, BranchCode),
    CONSTRAINT FK_Branch_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId)
);

CREATE TABLE Users (
    UserId       INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId    INT           NOT NULL,
    Username     NVARCHAR(100) NOT NULL,
    DisplayName  NVARCHAR(200) NOT NULL,
    Email        NVARCHAR(200) NULL,
    IsActive     BIT           NOT NULL DEFAULT 1,
    CONSTRAINT UQ_User_Company_Username UNIQUE (CompanyId, Username),
    CONSTRAINT FK_User_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId)
);

/*==============================================================*/
/* Finance                                                      */
/*==============================================================*/
CREATE TABLE Accounts (
    AccountId       INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId       INT            NOT NULL,
    AccountNumber   NVARCHAR(50)   NOT NULL,
    AccountName     NVARCHAR(200)  NOT NULL,
    AccountType     NVARCHAR(50)   NOT NULL, -- Asset, Liability, Equity, Revenue, Expense
    ParentAccountId INT            NULL,
    IsPosting       BIT            NOT NULL DEFAULT 1,
    IsActive        BIT            NOT NULL DEFAULT 1,
    CONSTRAINT UQ_Account_Company_Number UNIQUE (CompanyId, AccountNumber),
    CONSTRAINT FK_Account_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Account_Parent FOREIGN KEY (ParentAccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE AnalyticalDimensions (
    DimensionId   INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId     INT           NOT NULL,
    DimensionCode NVARCHAR(20)  NOT NULL,
    DimensionName NVARCHAR(200) NOT NULL,
    CONSTRAINT UQ_Dimension UNIQUE (CompanyId, DimensionCode),
    CONSTRAINT FK_Dimension_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId)
);

CREATE TABLE AnalyticalDimensionValues (
    ValueId     INT           IDENTITY(1,1) PRIMARY KEY,
    DimensionId INT           NOT NULL,
    ValueCode   NVARCHAR(20)  NOT NULL,
    ValueName   NVARCHAR(200) NOT NULL,
    IsActive    BIT           NOT NULL DEFAULT 1,
    CONSTRAINT UQ_DimensionValue UNIQUE (DimensionId, ValueCode),
    CONSTRAINT FK_DimensionValue_Dimension FOREIGN KEY (DimensionId) REFERENCES AnalyticalDimensions(DimensionId)
);

CREATE TABLE Budgets (
    BudgetId         INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId        INT           NOT NULL,
    FiscalYear       SMALLINT      NOT NULL,
    AccountId        INT           NOT NULL,
    BranchId         INT           NULL,
    DimensionValueId INT           NULL,
    Amount           DECIMAL(18,2) NOT NULL,
    CreatedBy        INT           NOT NULL,
    CreatedAt        DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_Budget_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Budget_Account FOREIGN KEY (AccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_Budget_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_Budget_Dimension FOREIGN KEY (DimensionValueId) REFERENCES AnalyticalDimensionValues(ValueId),
    CONSTRAINT FK_Budget_User FOREIGN KEY (CreatedBy) REFERENCES Users(UserId)
);

CREATE TABLE FixedAssets (
    AssetId                          INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId                        INT            NOT NULL,
    AssetCode                        NVARCHAR(50)   NOT NULL,
    AssetName                        NVARCHAR(200)  NOT NULL,
    AssetCategory                    NVARCHAR(100)  NOT NULL,
    AcquisitionDate                  DATE           NOT NULL,
    AcquisitionCost                  DECIMAL(18,2)  NOT NULL,
    UsefulLifeMonths                 INT            NOT NULL,
    ResidualValue                    DECIMAL(18,2)  NOT NULL DEFAULT 0,
    DepreciationAccountId            INT            NOT NULL,
    AccumulatedDepreciationAccountId INT            NOT NULL,
    Status                           NVARCHAR(50)   NOT NULL DEFAULT 'Active',
    CONSTRAINT UQ_FixedAsset UNIQUE (CompanyId, AssetCode),
    CONSTRAINT FK_FixedAsset_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_FixedAsset_DepAccount FOREIGN KEY (DepreciationAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_FixedAsset_AccumAccount FOREIGN KEY (AccumulatedDepreciationAccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE BankAccounts (
    BankAccountId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId     INT            NOT NULL,
    AccountId     INT            NOT NULL,
    BankName      NVARCHAR(200)  NOT NULL,
    AccountNumber NVARCHAR(50)   NOT NULL,
    CurrencyCode  NVARCHAR(10)   NOT NULL,
    IsActive      BIT            NOT NULL DEFAULT 1,
    CONSTRAINT UQ_BankAccount UNIQUE (CompanyId, AccountNumber),
    CONSTRAINT FK_BankAccount_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_BankAccount_Account FOREIGN KEY (AccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE CashRegisters (
    CashRegisterId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId      INT            NOT NULL,
    BranchId       INT            NULL,
    AccountId      INT            NOT NULL,
    RegisterName   NVARCHAR(100)  NOT NULL,
    CurrencyCode   NVARCHAR(10)   NOT NULL,
    CONSTRAINT UQ_CashRegister UNIQUE (CompanyId, RegisterName),
    CONSTRAINT FK_CashRegister_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_CashRegister_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_CashRegister_Account FOREIGN KEY (AccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE Journals (
    JournalId    BIGINT        IDENTITY(1,1) PRIMARY KEY,
    CompanyId    INT           NOT NULL,
    BranchId     INT           NULL,
    JournalDate  DATE          NOT NULL,
    Reference    NVARCHAR(100) NULL,
    SourceModule NVARCHAR(50)  NOT NULL,
    CreatedBy    INT           NOT NULL,
    CreatedAt    DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_Journal_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Journal_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_Journal_User FOREIGN KEY (CreatedBy) REFERENCES Users(UserId)
);

CREATE TABLE JournalLines (
    JournalLineId   BIGINT        IDENTITY(1,1) PRIMARY KEY,
    JournalId       BIGINT        NOT NULL,
    LineNumber      INT           NOT NULL,
    AccountId       INT           NOT NULL,
    Description     NVARCHAR(200) NULL,
    DebitAmount     DECIMAL(18,2) NOT NULL DEFAULT 0,
    CreditAmount    DECIMAL(18,2) NOT NULL DEFAULT 0,
    DimensionValueId INT          NULL,
    BranchId        INT           NULL,
    CONSTRAINT UQ_JournalLine UNIQUE (JournalId, LineNumber),
    CONSTRAINT FK_JournalLine_Journal FOREIGN KEY (JournalId) REFERENCES Journals(JournalId),
    CONSTRAINT FK_JournalLine_Account FOREIGN KEY (AccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_JournalLine_Dimension FOREIGN KEY (DimensionValueId) REFERENCES AnalyticalDimensionValues(ValueId),
    CONSTRAINT FK_JournalLine_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId)
);

/*==============================================================*/
/* Inventory                                                    */
/*==============================================================*/
CREATE TABLE ItemCategories (
    ItemCategoryId        INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId             INT           NOT NULL,
    CategoryCode          NVARCHAR(20)  NOT NULL,
    CategoryName          NVARCHAR(200) NOT NULL,
    ParentCategoryId      INT           NULL,
    InventoryAccountId    INT           NULL,
    CogsAccountId         INT           NULL,
    AdjustmentAccountId   INT           NULL,
    CONSTRAINT UQ_ItemCategory UNIQUE (CompanyId, CategoryCode),
    CONSTRAINT FK_ItemCategory_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_ItemCategory_Parent FOREIGN KEY (ParentCategoryId) REFERENCES ItemCategories(ItemCategoryId),
    CONSTRAINT FK_ItemCategory_InventoryAccount FOREIGN KEY (InventoryAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_ItemCategory_CogsAccount FOREIGN KEY (CogsAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_ItemCategory_AdjustmentAccount FOREIGN KEY (AdjustmentAccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE Items (
    ItemId            INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId         INT            NOT NULL,
    ItemCode          NVARCHAR(50)   NOT NULL,
    ItemName          NVARCHAR(200)  NOT NULL,
    ItemType          NVARCHAR(20)   NOT NULL, -- Inventory, Service, Kit
    ItemCategoryId    INT            NULL,
    BaseUnit          NVARCHAR(20)   NOT NULL,
    PurchaseUnit      NVARCHAR(20)   NULL,
    SalesUnit         NVARCHAR(20)   NULL,
    StandardCost      DECIMAL(18,4)  NOT NULL DEFAULT 0,
    StandardPrice     DECIMAL(18,4)  NOT NULL DEFAULT 0,
    InventoryAccountId INT           NULL,
    CogsAccountId     INT            NULL,
    RevenueAccountId  INT            NULL,
    IsActive          BIT            NOT NULL DEFAULT 1,
    CONSTRAINT UQ_Item UNIQUE (CompanyId, ItemCode),
    CONSTRAINT FK_Item_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Item_Category FOREIGN KEY (ItemCategoryId) REFERENCES ItemCategories(ItemCategoryId),
    CONSTRAINT FK_Item_InventoryAccount FOREIGN KEY (InventoryAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_Item_CogsAccount FOREIGN KEY (CogsAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_Item_RevenueAccount FOREIGN KEY (RevenueAccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE Warehouses (
    WarehouseId   INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId     INT           NOT NULL,
    BranchId      INT           NULL,
    WarehouseCode NVARCHAR(20)  NOT NULL,
    WarehouseName NVARCHAR(200) NOT NULL,
    AddressLine   NVARCHAR(400) NULL,
    IsActive      BIT           NOT NULL DEFAULT 1,
    CONSTRAINT UQ_Warehouse UNIQUE (CompanyId, WarehouseCode),
    CONSTRAINT FK_Warehouse_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Warehouse_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId)
);

CREATE TABLE InventoryBatches (
    InventoryBatchId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId        INT            NOT NULL,
    ItemId           INT            NOT NULL,
    BatchNumber      NVARCHAR(50)   NULL,
    ExpirationDate   DATE           NULL,
    CONSTRAINT UQ_InventoryBatch UNIQUE (CompanyId, ItemId, BatchNumber),
    CONSTRAINT FK_InventoryBatch_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_InventoryBatch_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId)
);

CREATE TABLE InventoryTransactions (
    InventoryTransactionId BIGINT         IDENTITY(1,1) PRIMARY KEY,
    CompanyId              INT            NOT NULL,
    TransactionDate        DATE           NOT NULL,
    WarehouseId            INT            NOT NULL,
    ItemId                 INT            NOT NULL,
    InventoryBatchId       INT            NULL,
    Quantity               DECIMAL(18,4)  NOT NULL,
    UnitCost               DECIMAL(18,4)  NOT NULL,
    SourceModule           NVARCHAR(50)   NOT NULL,
    SourceDocumentType     NVARCHAR(50)   NOT NULL,
    SourceDocumentId       INT            NOT NULL,
    CONSTRAINT FK_InventoryTransaction_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_InventoryTransaction_Warehouse FOREIGN KEY (WarehouseId) REFERENCES Warehouses(WarehouseId),
    CONSTRAINT FK_InventoryTransaction_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId),
    CONSTRAINT FK_InventoryTransaction_Batch FOREIGN KEY (InventoryBatchId) REFERENCES InventoryBatches(InventoryBatchId)
);

CREATE TABLE InventoryTransfers (
    InventoryTransferId      INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId                INT           NOT NULL,
    TransferNumber           NVARCHAR(50)  NOT NULL,
    TransferDate             DATE          NOT NULL,
    SourceWarehouseId        INT           NOT NULL,
    DestinationWarehouseId   INT           NOT NULL,
    Status                   NVARCHAR(50)  NOT NULL DEFAULT 'Draft',
    CONSTRAINT UQ_InventoryTransfer UNIQUE (CompanyId, TransferNumber),
    CONSTRAINT FK_InventoryTransfer_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_InventoryTransfer_SourceWarehouse FOREIGN KEY (SourceWarehouseId) REFERENCES Warehouses(WarehouseId),
    CONSTRAINT FK_InventoryTransfer_DestinationWarehouse FOREIGN KEY (DestinationWarehouseId) REFERENCES Warehouses(WarehouseId)
);

CREATE TABLE InventoryTransferLines (
    InventoryTransferLineId INT            IDENTITY(1,1) PRIMARY KEY,
    InventoryTransferId     INT            NOT NULL,
    LineNumber              INT            NOT NULL,
    ItemId                  INT            NOT NULL,
    Quantity                DECIMAL(18,4)  NOT NULL,
    InventoryBatchId        INT            NULL,
    CONSTRAINT UQ_InventoryTransferLine UNIQUE (InventoryTransferId, LineNumber),
    CONSTRAINT FK_InventoryTransferLine_Transfer FOREIGN KEY (InventoryTransferId) REFERENCES InventoryTransfers(InventoryTransferId),
    CONSTRAINT FK_InventoryTransferLine_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId),
    CONSTRAINT FK_InventoryTransferLine_Batch FOREIGN KEY (InventoryBatchId) REFERENCES InventoryBatches(InventoryBatchId)
);

/*==============================================================*/
/* Business Partners                                            */
/*==============================================================*/
CREATE TABLE Customers (
    CustomerId          INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId           INT           NOT NULL,
    CustomerCode        NVARCHAR(30)  NOT NULL,
    CustomerName        NVARCHAR(200) NOT NULL,
    BranchId            INT           NULL,
    TaxNumber           NVARCHAR(50)  NULL,
    PaymentTerms        NVARCHAR(100) NULL,
    CreditLimit         DECIMAL(18,2) NULL,
    ReceivableAccountId INT           NOT NULL,
    DimensionValueId    INT           NULL,
    IsActive            BIT           NOT NULL DEFAULT 1,
    CONSTRAINT UQ_Customer UNIQUE (CompanyId, CustomerCode),
    CONSTRAINT FK_Customer_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Customer_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_Customer_Account FOREIGN KEY (ReceivableAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_Customer_Dimension FOREIGN KEY (DimensionValueId) REFERENCES AnalyticalDimensionValues(ValueId)
);

CREATE TABLE Vendors (
    VendorId         INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId        INT           NOT NULL,
    VendorCode       NVARCHAR(30)  NOT NULL,
    VendorName       NVARCHAR(200) NOT NULL,
    BranchId         INT           NULL,
    TaxNumber        NVARCHAR(50)  NULL,
    PaymentTerms     NVARCHAR(100) NULL,
    PayableAccountId INT           NOT NULL,
    DimensionValueId INT           NULL,
    IsActive         BIT           NOT NULL DEFAULT 1,
    CONSTRAINT UQ_Vendor UNIQUE (CompanyId, VendorCode),
    CONSTRAINT FK_Vendor_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Vendor_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_Vendor_Account FOREIGN KEY (PayableAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_Vendor_Dimension FOREIGN KEY (DimensionValueId) REFERENCES AnalyticalDimensionValues(ValueId)
);

/*==============================================================*/
/* Sales                                                        */
/*==============================================================*/
CREATE TABLE Salespersons (
    SalespersonId   INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId       INT           NOT NULL,
    SalespersonCode NVARCHAR(20)  NOT NULL,
    SalespersonName NVARCHAR(200) NOT NULL,
    BranchId        INT           NULL,
    Email           NVARCHAR(200) NULL,
    Phone           NVARCHAR(50)  NULL,
    IsActive        BIT           NOT NULL DEFAULT 1,
    CONSTRAINT UQ_Salesperson UNIQUE (CompanyId, SalespersonCode),
    CONSTRAINT FK_Salesperson_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Salesperson_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId)
);

CREATE TABLE CommissionRules (
    CommissionRuleId INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId        INT           NOT NULL,
    RuleName         NVARCHAR(200) NOT NULL,
    CalculationType  NVARCHAR(50)  NOT NULL, -- Percentage, Fixed
    Rate             DECIMAL(18,4) NOT NULL,
    TargetType       NVARCHAR(50)  NOT NULL, -- Invoice, Collection
    IsActive         BIT           NOT NULL DEFAULT 1,
    CONSTRAINT FK_CommissionRule_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId)
);

CREATE TABLE SalespersonCommissionRules (
    SalespersonId    INT NOT NULL,
    CommissionRuleId INT NOT NULL,
    EffectiveDate    DATE NOT NULL,
    ExpirationDate   DATE NULL,
    CONSTRAINT PK_SalespersonCommissionRules PRIMARY KEY (SalespersonId, CommissionRuleId, EffectiveDate),
    CONSTRAINT FK_SCR_Salesperson FOREIGN KEY (SalespersonId) REFERENCES Salespersons(SalespersonId),
    CONSTRAINT FK_SCR_Rule FOREIGN KEY (CommissionRuleId) REFERENCES CommissionRules(CommissionRuleId)
);

CREATE TABLE SalesTargets (
    SalesTargetId INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId     INT           NOT NULL,
    SalespersonId INT           NOT NULL,
    TargetPeriod  NVARCHAR(20)  NOT NULL, -- e.g., 2024-01
    TargetAmount  DECIMAL(18,2) NOT NULL,
    CreatedBy     INT           NOT NULL,
    CreatedAt     DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT UQ_SalesTarget UNIQUE (SalespersonId, TargetPeriod),
    CONSTRAINT FK_SalesTarget_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_SalesTarget_Salesperson FOREIGN KEY (SalespersonId) REFERENCES Salespersons(SalespersonId),
    CONSTRAINT FK_SalesTarget_User FOREIGN KEY (CreatedBy) REFERENCES Users(UserId)
);

CREATE TABLE SalesQuotations (
    QuotationId     INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId       INT            NOT NULL,
    BranchId        INT            NULL,
    QuotationNumber NVARCHAR(50)   NOT NULL,
    CustomerId      INT            NOT NULL,
    SalespersonId   INT            NULL,
    QuotationDate   DATE           NOT NULL,
    ExpirationDate  DATE           NULL,
    CurrencyCode    NVARCHAR(10)   NOT NULL,
    TotalAmount     DECIMAL(18,2)  NOT NULL DEFAULT 0,
    Status          NVARCHAR(50)   NOT NULL DEFAULT 'Draft',
    CONSTRAINT UQ_Quotation UNIQUE (CompanyId, QuotationNumber),
    CONSTRAINT FK_Quotation_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Quotation_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_Quotation_Customer FOREIGN KEY (CustomerId) REFERENCES Customers(CustomerId),
    CONSTRAINT FK_Quotation_Salesperson FOREIGN KEY (SalespersonId) REFERENCES Salespersons(SalespersonId)
);

CREATE TABLE SalesQuotationLines (
    QuotationLineId INT            IDENTITY(1,1) PRIMARY KEY,
    QuotationId     INT            NOT NULL,
    LineNumber      INT            NOT NULL,
    ItemId          INT            NULL,
    Description     NVARCHAR(200)  NOT NULL,
    Quantity        DECIMAL(18,4)  NOT NULL,
    UnitPrice       DECIMAL(18,4)  NOT NULL,
    DiscountPercent DECIMAL(5,2)   NOT NULL DEFAULT 0,
    TaxPercent      DECIMAL(5,2)   NOT NULL DEFAULT 0,
    CONSTRAINT UQ_QuotationLine UNIQUE (QuotationId, LineNumber),
    CONSTRAINT FK_QuotationLine_Quotation FOREIGN KEY (QuotationId) REFERENCES SalesQuotations(QuotationId),
    CONSTRAINT FK_QuotationLine_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId)
);

CREATE TABLE SalesOrders (
    SalesOrderId     INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId        INT            NOT NULL,
    BranchId         INT            NULL,
    OrderNumber      NVARCHAR(50)   NOT NULL,
    CustomerId       INT            NOT NULL,
    SalespersonId    INT            NULL,
    OrderDate        DATE           NOT NULL,
    RequestedDate    DATE           NULL,
    Status           NVARCHAR(50)   NOT NULL DEFAULT 'Draft',
    CurrencyCode     NVARCHAR(10)   NOT NULL,
    TotalAmount      DECIMAL(18,2)  NOT NULL DEFAULT 0,
    IsDropship       BIT            NOT NULL DEFAULT 0,
    DropshipVendorId INT            NULL,
    QuotationId      INT            NULL,
    CONSTRAINT UQ_SalesOrder UNIQUE (CompanyId, OrderNumber),
    CONSTRAINT FK_SalesOrder_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_SalesOrder_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_SalesOrder_Customer FOREIGN KEY (CustomerId) REFERENCES Customers(CustomerId),
    CONSTRAINT FK_SalesOrder_Salesperson FOREIGN KEY (SalespersonId) REFERENCES Salespersons(SalespersonId),
    CONSTRAINT FK_SalesOrder_Vendor FOREIGN KEY (DropshipVendorId) REFERENCES Vendors(VendorId),
    CONSTRAINT FK_SalesOrder_Quotation FOREIGN KEY (QuotationId) REFERENCES SalesQuotations(QuotationId)
);

CREATE TABLE SalesOrderLines (
    SalesOrderLineId   INT            IDENTITY(1,1) PRIMARY KEY,
    SalesOrderId       INT            NOT NULL,
    LineNumber         INT            NOT NULL,
    ItemId             INT            NULL,
    Description        NVARCHAR(200)  NOT NULL,
    Quantity           DECIMAL(18,4)  NOT NULL,
    UnitPrice          DECIMAL(18,4)  NOT NULL,
    DiscountPercent    DECIMAL(5,2)   NOT NULL DEFAULT 0,
    TaxPercent         DECIMAL(5,2)   NOT NULL DEFAULT 0,
    InventoryAccountId INT            NULL,
    RevenueAccountId   INT            NULL,
    CONSTRAINT UQ_SalesOrderLine UNIQUE (SalesOrderId, LineNumber),
    CONSTRAINT FK_SalesOrderLine_Order FOREIGN KEY (SalesOrderId) REFERENCES SalesOrders(SalesOrderId),
    CONSTRAINT FK_SalesOrderLine_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId),
    CONSTRAINT FK_SalesOrderLine_InventoryAccount FOREIGN KEY (InventoryAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_SalesOrderLine_RevenueAccount FOREIGN KEY (RevenueAccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE SalesInvoices (
    SalesInvoiceId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId      INT            NOT NULL,
    BranchId       INT            NULL,
    InvoiceNumber  NVARCHAR(50)   NOT NULL,
    SalesOrderId   INT            NULL,
    CustomerId     INT            NOT NULL,
    InvoiceDate    DATE           NOT NULL,
    DueDate        DATE           NULL,
    CurrencyCode   NVARCHAR(10)   NOT NULL,
    TotalAmount    DECIMAL(18,2)  NOT NULL,
    Status         NVARCHAR(50)   NOT NULL DEFAULT 'Draft',
    IsDropship     BIT            NOT NULL DEFAULT 0,
    CONSTRAINT UQ_SalesInvoice UNIQUE (CompanyId, InvoiceNumber),
    CONSTRAINT FK_SalesInvoice_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_SalesInvoice_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_SalesInvoice_Order FOREIGN KEY (SalesOrderId) REFERENCES SalesOrders(SalesOrderId),
    CONSTRAINT FK_SalesInvoice_Customer FOREIGN KEY (CustomerId) REFERENCES Customers(CustomerId)
);

CREATE TABLE SalesInvoiceLines (
    SalesInvoiceLineId  INT            IDENTITY(1,1) PRIMARY KEY,
    SalesInvoiceId      INT            NOT NULL,
    LineNumber          INT            NOT NULL,
    ItemId              INT            NULL,
    Description         NVARCHAR(200)  NOT NULL,
    Quantity            DECIMAL(18,4)  NOT NULL,
    UnitPrice           DECIMAL(18,4)  NOT NULL,
    DiscountPercent     DECIMAL(5,2)   NOT NULL DEFAULT 0,
    TaxPercent          DECIMAL(5,2)   NOT NULL DEFAULT 0,
    InventoryAccountId  INT            NULL,
    RevenueAccountId    INT            NULL,
    CONSTRAINT UQ_SalesInvoiceLine UNIQUE (SalesInvoiceId, LineNumber),
    CONSTRAINT FK_SalesInvoiceLine_Invoice FOREIGN KEY (SalesInvoiceId) REFERENCES SalesInvoices(SalesInvoiceId),
    CONSTRAINT FK_SalesInvoiceLine_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId),
    CONSTRAINT FK_SalesInvoiceLine_InventoryAccount FOREIGN KEY (InventoryAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_SalesInvoiceLine_RevenueAccount FOREIGN KEY (RevenueAccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE SalesReturns (
    SalesReturnId  INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId      INT            NOT NULL,
    BranchId       INT            NULL,
    ReturnNumber   NVARCHAR(50)   NOT NULL,
    SalesInvoiceId INT            NULL,
    CustomerId     INT            NOT NULL,
    ReturnDate     DATE           NOT NULL,
    TotalAmount    DECIMAL(18,2)  NOT NULL,
    Reason         NVARCHAR(200)  NULL,
    CONSTRAINT UQ_SalesReturn UNIQUE (CompanyId, ReturnNumber),
    CONSTRAINT FK_SalesReturn_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_SalesReturn_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_SalesReturn_Invoice FOREIGN KEY (SalesInvoiceId) REFERENCES SalesInvoices(SalesInvoiceId),
    CONSTRAINT FK_SalesReturn_Customer FOREIGN KEY (CustomerId) REFERENCES Customers(CustomerId)
);

CREATE TABLE CustomerPayments (
    CustomerPaymentId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId         INT            NOT NULL,
    CustomerId        INT            NOT NULL,
    PaymentDate       DATE           NOT NULL,
    PaymentMethod     NVARCHAR(50)   NOT NULL,
    Amount            DECIMAL(18,2)  NOT NULL,
    BankAccountId     INT            NULL,
    CashRegisterId    INT            NULL,
    ReferenceNumber   NVARCHAR(100)  NULL,
    AppliedAmount     DECIMAL(18,2)  NOT NULL DEFAULT 0,
    CONSTRAINT FK_CustomerPayment_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_CustomerPayment_Customer FOREIGN KEY (CustomerId) REFERENCES Customers(CustomerId),
    CONSTRAINT FK_CustomerPayment_Bank FOREIGN KEY (BankAccountId) REFERENCES BankAccounts(BankAccountId),
    CONSTRAINT FK_CustomerPayment_Cash FOREIGN KEY (CashRegisterId) REFERENCES CashRegisters(CashRegisterId)
);

CREATE TABLE CustomerPaymentApplications (
    CustomerPaymentId INT           NOT NULL,
    SalesInvoiceId    INT           NOT NULL,
    AppliedAmount     DECIMAL(18,2) NOT NULL,
    PRIMARY KEY (CustomerPaymentId, SalesInvoiceId),
    CONSTRAINT FK_CustomerPaymentApplication_Payment FOREIGN KEY (CustomerPaymentId) REFERENCES CustomerPayments(CustomerPaymentId),
    CONSTRAINT FK_CustomerPaymentApplication_Invoice FOREIGN KEY (SalesInvoiceId) REFERENCES SalesInvoices(SalesInvoiceId)
);

CREATE TABLE CustomerAllocations (
    CustomerAllocationId INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId            INT           NOT NULL,
    CustomerId           INT           NOT NULL,
    ItemId               INT           NOT NULL,
    WarehouseId          INT           NOT NULL,
    Quantity             DECIMAL(18,4) NOT NULL,
    AllocationDate       DATE          NOT NULL,
    ExpirationDate       DATE          NULL,
    CONSTRAINT UQ_CustomerAllocation UNIQUE (CompanyId, CustomerId, ItemId, WarehouseId, AllocationDate),
    CONSTRAINT FK_CustomerAllocation_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_CustomerAllocation_Customer FOREIGN KEY (CustomerId) REFERENCES Customers(CustomerId),
    CONSTRAINT FK_CustomerAllocation_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId),
    CONSTRAINT FK_CustomerAllocation_Warehouse FOREIGN KEY (WarehouseId) REFERENCES Warehouses(WarehouseId)
);


/*==============================================================*/
/* Purchasing                                                   */
/*==============================================================*/
CREATE TABLE PurchaseOrders (
    PurchaseOrderId   INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId         INT            NOT NULL,
    BranchId          INT            NULL,
    OrderNumber       NVARCHAR(50)   NOT NULL,
    VendorId          INT            NOT NULL,
    OrderDate         DATE           NOT NULL,
    ExpectedDate      DATE           NULL,
    CurrencyCode      NVARCHAR(10)   NOT NULL,
    TotalAmount       DECIMAL(18,2)  NOT NULL DEFAULT 0,
    Status            NVARCHAR(50)   NOT NULL DEFAULT 'Draft',
    IsDropship        BIT            NOT NULL DEFAULT 0,
    DropshipCustomerId INT           NULL,
    SalesOrderId      INT            NULL,
    CONSTRAINT UQ_PurchaseOrder UNIQUE (CompanyId, OrderNumber),
    CONSTRAINT FK_PurchaseOrder_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_PurchaseOrder_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_PurchaseOrder_Vendor FOREIGN KEY (VendorId) REFERENCES Vendors(VendorId),
    CONSTRAINT FK_PurchaseOrder_Customer FOREIGN KEY (DropshipCustomerId) REFERENCES Customers(CustomerId),
    CONSTRAINT FK_PurchaseOrder_SalesOrder FOREIGN KEY (SalesOrderId) REFERENCES SalesOrders(SalesOrderId)
);

CREATE TABLE PurchaseOrderLines (
    PurchaseOrderLineId  INT            IDENTITY(1,1) PRIMARY KEY,
    PurchaseOrderId      INT            NOT NULL,
    LineNumber           INT            NOT NULL,
    ItemId               INT            NULL,
    Description          NVARCHAR(200)  NOT NULL,
    Quantity             DECIMAL(18,4)  NOT NULL,
    UnitCost             DECIMAL(18,4)  NOT NULL,
    TaxPercent           DECIMAL(5,2)   NOT NULL DEFAULT 0,
    InventoryAccountId   INT            NULL,
    ExpenseAccountId     INT            NULL,
    CONSTRAINT UQ_PurchaseOrderLine UNIQUE (PurchaseOrderId, LineNumber),
    CONSTRAINT FK_PurchaseOrderLine_Order FOREIGN KEY (PurchaseOrderId) REFERENCES PurchaseOrders(PurchaseOrderId),
    CONSTRAINT FK_PurchaseOrderLine_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId),
    CONSTRAINT FK_PurchaseOrderLine_InventoryAccount FOREIGN KEY (InventoryAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_PurchaseOrderLine_ExpenseAccount FOREIGN KEY (ExpenseAccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE PurchaseReceipts (
    PurchaseReceiptId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId         INT            NOT NULL,
    BranchId          INT            NULL,
    ReceiptNumber     NVARCHAR(50)   NOT NULL,
    PurchaseOrderId   INT            NULL,
    VendorId          INT            NOT NULL,
    ReceiptDate       DATE           NOT NULL,
    Status            NVARCHAR(50)   NOT NULL DEFAULT 'Draft',
    CONSTRAINT UQ_PurchaseReceipt UNIQUE (CompanyId, ReceiptNumber),
    CONSTRAINT FK_PurchaseReceipt_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_PurchaseReceipt_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_PurchaseReceipt_Order FOREIGN KEY (PurchaseOrderId) REFERENCES PurchaseOrders(PurchaseOrderId),
    CONSTRAINT FK_PurchaseReceipt_Vendor FOREIGN KEY (VendorId) REFERENCES Vendors(VendorId)
);

CREATE TABLE PurchaseReceiptLines (
    PurchaseReceiptLineId INT            IDENTITY(1,1) PRIMARY KEY,
    PurchaseReceiptId     INT            NOT NULL,
    LineNumber            INT            NOT NULL,
    ItemId                INT            NULL,
    Description           NVARCHAR(200)  NOT NULL,
    Quantity              DECIMAL(18,4)  NOT NULL,
    UnitCost              DECIMAL(18,4)  NOT NULL,
    InventoryAccountId    INT            NULL,
    CONSTRAINT UQ_PurchaseReceiptLine UNIQUE (PurchaseReceiptId, LineNumber),
    CONSTRAINT FK_PurchaseReceiptLine_Receipt FOREIGN KEY (PurchaseReceiptId) REFERENCES PurchaseReceipts(PurchaseReceiptId),
    CONSTRAINT FK_PurchaseReceiptLine_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId),
    CONSTRAINT FK_PurchaseReceiptLine_InventoryAccount FOREIGN KEY (InventoryAccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE PurchaseReturns (
    PurchaseReturnId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId        INT            NOT NULL,
    BranchId         INT            NULL,
    ReturnNumber     NVARCHAR(50)   NOT NULL,
    PurchaseReceiptId INT           NULL,
    VendorId         INT            NOT NULL,
    ReturnDate       DATE           NOT NULL,
    TotalAmount      DECIMAL(18,2)  NOT NULL,
    Reason           NVARCHAR(200)  NULL,
    CONSTRAINT UQ_PurchaseReturn UNIQUE (CompanyId, ReturnNumber),
    CONSTRAINT FK_PurchaseReturn_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_PurchaseReturn_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_PurchaseReturn_Receipt FOREIGN KEY (PurchaseReceiptId) REFERENCES PurchaseReceipts(PurchaseReceiptId),
    CONSTRAINT FK_PurchaseReturn_Vendor FOREIGN KEY (VendorId) REFERENCES Vendors(VendorId)
);

CREATE TABLE VendorPayments (
    VendorPaymentId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId       INT            NOT NULL,
    VendorId        INT            NOT NULL,
    PaymentDate     DATE           NOT NULL,
    PaymentMethod   NVARCHAR(50)   NOT NULL,
    Amount          DECIMAL(18,2)  NOT NULL,
    BankAccountId   INT            NULL,
    CashRegisterId  INT            NULL,
    ReferenceNumber NVARCHAR(100)  NULL,
    AppliedAmount   DECIMAL(18,2)  NOT NULL DEFAULT 0,
    CONSTRAINT FK_VendorPayment_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_VendorPayment_Vendor FOREIGN KEY (VendorId) REFERENCES Vendors(VendorId),
    CONSTRAINT FK_VendorPayment_Bank FOREIGN KEY (BankAccountId) REFERENCES BankAccounts(BankAccountId),
    CONSTRAINT FK_VendorPayment_Cash FOREIGN KEY (CashRegisterId) REFERENCES CashRegisters(CashRegisterId)
);

CREATE TABLE VendorPaymentApplications (
    VendorPaymentId   INT           NOT NULL,
    PurchaseReceiptId INT           NOT NULL,
    AppliedAmount     DECIMAL(18,2) NOT NULL,
    PRIMARY KEY (VendorPaymentId, PurchaseReceiptId),
    CONSTRAINT FK_VendorPaymentApplication_Payment FOREIGN KEY (VendorPaymentId) REFERENCES VendorPayments(VendorPaymentId),
    CONSTRAINT FK_VendorPaymentApplication_Receipt FOREIGN KEY (PurchaseReceiptId) REFERENCES PurchaseReceipts(PurchaseReceiptId)
);

/*==============================================================*/
/* Manufacturing                                                */
/*==============================================================*/
CREATE TABLE BillOfMaterials (
    BomId         INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId     INT           NOT NULL,
    ItemId        INT           NOT NULL,
    Revision      NVARCHAR(20)  NOT NULL,
    EffectiveDate DATE          NOT NULL,
    ExpirationDate DATE         NULL,
    CONSTRAINT UQ_BOM UNIQUE (CompanyId, ItemId, Revision),
    CONSTRAINT FK_BOM_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_BOM_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId)
);

CREATE TABLE BillOfMaterialsComponents (
    BomComponentId  INT            IDENTITY(1,1) PRIMARY KEY,
    BomId           INT            NOT NULL,
    LineNumber      INT            NOT NULL,
    ComponentItemId INT            NOT NULL,
    Quantity        DECIMAL(18,4)  NOT NULL,
    ScrapPercent    DECIMAL(5,2)   NOT NULL DEFAULT 0,
    CONSTRAINT UQ_BOMComponent UNIQUE (BomId, LineNumber),
    CONSTRAINT FK_BOMComponent_BOM FOREIGN KEY (BomId) REFERENCES BillOfMaterials(BomId),
    CONSTRAINT FK_BOMComponent_ComponentItem FOREIGN KEY (ComponentItemId) REFERENCES Items(ItemId)
);

CREATE TABLE WorkCenters (
    WorkCenterId   INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId      INT           NOT NULL,
    WorkCenterCode NVARCHAR(20)  NOT NULL,
    WorkCenterName NVARCHAR(200) NOT NULL,
    LaborRate      DECIMAL(18,4) NOT NULL,
    OverheadRate   DECIMAL(18,4) NOT NULL,
    CONSTRAINT UQ_WorkCenter UNIQUE (CompanyId, WorkCenterCode),
    CONSTRAINT FK_WorkCenter_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId)
);

CREATE TABLE ProductionOrders (
    ProductionOrderId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId         INT            NOT NULL,
    OrderNumber       NVARCHAR(50)   NOT NULL,
    BranchId          INT            NULL,
    ItemId            INT            NOT NULL,
    Quantity          DECIMAL(18,4)  NOT NULL,
    PlannedStartDate  DATE           NOT NULL,
    PlannedEndDate    DATE           NULL,
    Status            NVARCHAR(50)   NOT NULL DEFAULT 'Planned',
    WarehouseId       INT            NULL,
    BomId             INT            NULL,
    CONSTRAINT UQ_ProductionOrder UNIQUE (CompanyId, OrderNumber),
    CONSTRAINT FK_ProductionOrder_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_ProductionOrder_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_ProductionOrder_Item FOREIGN KEY (ItemId) REFERENCES Items(ItemId),
    CONSTRAINT FK_ProductionOrder_Warehouse FOREIGN KEY (WarehouseId) REFERENCES Warehouses(WarehouseId),
    CONSTRAINT FK_ProductionOrder_BOM FOREIGN KEY (BomId) REFERENCES BillOfMaterials(BomId)
);

CREATE TABLE ProductionOrderOperations (
    ProductionOrderOperationId INT           IDENTITY(1,1) PRIMARY KEY,
    ProductionOrderId          INT           NOT NULL,
    OperationNumber            INT           NOT NULL,
    WorkCenterId               INT           NULL,
    Description                NVARCHAR(200) NOT NULL,
    SetupTimeMinutes           INT           NOT NULL DEFAULT 0,
    RunTimeMinutes             INT           NOT NULL DEFAULT 0,
    LaborAccountId             INT           NULL,
    OverheadAccountId          INT           NULL,
    CONSTRAINT UQ_ProductionOrderOperation UNIQUE (ProductionOrderId, OperationNumber),
    CONSTRAINT FK_ProductionOrderOperation_Order FOREIGN KEY (ProductionOrderId) REFERENCES ProductionOrders(ProductionOrderId),
    CONSTRAINT FK_ProductionOrderOperation_WorkCenter FOREIGN KEY (WorkCenterId) REFERENCES WorkCenters(WorkCenterId),
    CONSTRAINT FK_ProductionOrderOperation_LaborAccount FOREIGN KEY (LaborAccountId) REFERENCES Accounts(AccountId),
    CONSTRAINT FK_ProductionOrderOperation_OverheadAccount FOREIGN KEY (OverheadAccountId) REFERENCES Accounts(AccountId)
);

/*==============================================================*/
/* Rentals                                                      */
/*==============================================================*/
CREATE TABLE Buildings (
    BuildingId   INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId    INT           NOT NULL,
    BuildingCode NVARCHAR(20)  NOT NULL,
    BuildingName NVARCHAR(200) NOT NULL,
    AddressLine  NVARCHAR(400) NULL,
    City         NVARCHAR(100) NULL,
    State        NVARCHAR(100) NULL,
    Country      NVARCHAR(100) NULL,
    PostalCode   NVARCHAR(20)  NULL,
    CONSTRAINT UQ_Building UNIQUE (CompanyId, BuildingCode),
    CONSTRAINT FK_Building_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId)
);

CREATE TABLE Offices (
    OfficeId     INT           IDENTITY(1,1) PRIMARY KEY,
    BuildingId   INT           NOT NULL,
    OfficeCode   NVARCHAR(20)  NOT NULL,
    FloorNumber  INT           NULL,
    AreaSqm      DECIMAL(18,2) NULL,
    RentFee      DECIMAL(18,2) NOT NULL,
    CurrencyCode NVARCHAR(10)  NOT NULL,
    CONSTRAINT UQ_Office UNIQUE (BuildingId, OfficeCode),
    CONSTRAINT FK_Office_Building FOREIGN KEY (BuildingId) REFERENCES Buildings(BuildingId)
);

CREATE TABLE RentalContracts (
    RentalContractId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId        INT            NOT NULL,
    ContractNumber   NVARCHAR(50)   NOT NULL,
    CustomerId       INT            NOT NULL,
    OfficeId         INT            NOT NULL,
    StartDate        DATE           NOT NULL,
    EndDate          DATE           NULL,
    PaymentFrequency NVARCHAR(20)   NOT NULL,
    SecurityDeposit  DECIMAL(18,2)  NULL,
    Status           NVARCHAR(50)   NOT NULL DEFAULT 'Active',
    CONSTRAINT UQ_RentalContract UNIQUE (CompanyId, ContractNumber),
    CONSTRAINT FK_RentalContract_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_RentalContract_Customer FOREIGN KEY (CustomerId) REFERENCES Customers(CustomerId),
    CONSTRAINT FK_RentalContract_Office FOREIGN KEY (OfficeId) REFERENCES Offices(OfficeId)
);

CREATE TABLE RentalInvoices (
    RentalInvoiceId INT            IDENTITY(1,1) PRIMARY KEY,
    RentalContractId INT           NOT NULL,
    InvoiceNumber    NVARCHAR(50)  NOT NULL,
    InvoiceDate      DATE          NOT NULL,
    DueDate          DATE          NULL,
    Amount           DECIMAL(18,2) NOT NULL,
    Status           NVARCHAR(50)  NOT NULL DEFAULT 'Draft',
    CONSTRAINT UQ_RentalInvoice UNIQUE (RentalContractId, InvoiceNumber),
    CONSTRAINT FK_RentalInvoice_Contract FOREIGN KEY (RentalContractId) REFERENCES RentalContracts(RentalContractId)
);

CREATE TABLE RentalPayments (
    RentalPaymentId INT            IDENTITY(1,1) PRIMARY KEY,
    RentalInvoiceId INT            NOT NULL,
    PaymentDate     DATE           NOT NULL,
    Amount          DECIMAL(18,2)  NOT NULL,
    PaymentMethod   NVARCHAR(50)   NOT NULL,
    BankAccountId   INT            NULL,
    CashRegisterId  INT            NULL,
    CONSTRAINT FK_RentalPayment_Invoice FOREIGN KEY (RentalInvoiceId) REFERENCES RentalInvoices(RentalInvoiceId),
    CONSTRAINT FK_RentalPayment_Bank FOREIGN KEY (BankAccountId) REFERENCES BankAccounts(BankAccountId),
    CONSTRAINT FK_RentalPayment_Cash FOREIGN KEY (CashRegisterId) REFERENCES CashRegisters(CashRegisterId)
);

/*==============================================================*/
/* Human Resources                                              */
/*==============================================================*/
CREATE TABLE Employees (
    EmployeeId      INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId       INT            NOT NULL,
    EmployeeCode    NVARCHAR(20)   NOT NULL,
    FirstName       NVARCHAR(100)  NOT NULL,
    LastName        NVARCHAR(100)  NOT NULL,
    BranchId        INT            NULL,
    Department      NVARCHAR(100)  NULL,
    Position        NVARCHAR(100)  NULL,
    HireDate        DATE           NOT NULL,
    TerminationDate DATE           NULL,
    PayrollAccountId INT           NULL,
    CONSTRAINT UQ_Employee UNIQUE (CompanyId, EmployeeCode),
    CONSTRAINT FK_Employee_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_Employee_Branch FOREIGN KEY (BranchId) REFERENCES Branches(BranchId),
    CONSTRAINT FK_Employee_PayrollAccount FOREIGN KEY (PayrollAccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE AttendanceRecords (
    AttendanceRecordId INT            IDENTITY(1,1) PRIMARY KEY,
    EmployeeId         INT            NOT NULL,
    AttendanceDate     DATE           NOT NULL,
    CheckInTime        DATETIME2      NULL,
    CheckOutTime       DATETIME2      NULL,
    Status             NVARCHAR(50)   NOT NULL DEFAULT 'Present',
    CONSTRAINT UQ_Attendance UNIQUE (EmployeeId, AttendanceDate),
    CONSTRAINT FK_Attendance_Employee FOREIGN KEY (EmployeeId) REFERENCES Employees(EmployeeId)
);

CREATE TABLE PayrollPeriods (
    PayrollPeriodId INT            IDENTITY(1,1) PRIMARY KEY,
    CompanyId       INT            NOT NULL,
    PeriodCode      NVARCHAR(20)   NOT NULL,
    StartDate       DATE           NOT NULL,
    EndDate         DATE           NOT NULL,
    Status          NVARCHAR(50)   NOT NULL DEFAULT 'Open',
    CONSTRAINT UQ_PayrollPeriod UNIQUE (CompanyId, PeriodCode),
    CONSTRAINT FK_PayrollPeriod_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId)
);

CREATE TABLE PayrollRuns (
    PayrollRunId    INT            IDENTITY(1,1) PRIMARY KEY,
    PayrollPeriodId INT            NOT NULL,
    RunDate         DATE           NOT NULL,
    Status          NVARCHAR(50)   NOT NULL DEFAULT 'Draft',
    CONSTRAINT FK_PayrollRun_Period FOREIGN KEY (PayrollPeriodId) REFERENCES PayrollPeriods(PayrollPeriodId)
);

CREATE TABLE PayrollEntries (
    PayrollEntryId   INT            IDENTITY(1,1) PRIMARY KEY,
    PayrollRunId     INT            NOT NULL,
    EmployeeId       INT            NOT NULL,
    EarningsAmount   DECIMAL(18,2)  NOT NULL DEFAULT 0,
    DeductionsAmount DECIMAL(18,2)  NOT NULL DEFAULT 0,
    NetPayAmount     DECIMAL(18,2)  NOT NULL,
    PaymentDate      DATE           NULL,
    BankAccountId    INT            NULL,
    CashRegisterId   INT            NULL,
    CONSTRAINT UQ_PayrollEntry UNIQUE (PayrollRunId, EmployeeId),
    CONSTRAINT FK_PayrollEntry_Run FOREIGN KEY (PayrollRunId) REFERENCES PayrollRuns(PayrollRunId),
    CONSTRAINT FK_PayrollEntry_Employee FOREIGN KEY (EmployeeId) REFERENCES Employees(EmployeeId),
    CONSTRAINT FK_PayrollEntry_Bank FOREIGN KEY (BankAccountId) REFERENCES BankAccounts(BankAccountId),
    CONSTRAINT FK_PayrollEntry_Cash FOREIGN KEY (CashRegisterId) REFERENCES CashRegisters(CashRegisterId)
);

CREATE TABLE EmployeeLeaves (
    EmployeeLeaveId INT           IDENTITY(1,1) PRIMARY KEY,
    EmployeeId      INT           NOT NULL,
    LeaveType       NVARCHAR(50)  NOT NULL,
    StartDate       DATE          NOT NULL,
    EndDate         DATE          NOT NULL,
    ApprovalStatus  NVARCHAR(50)  NOT NULL DEFAULT 'Pending',
    ApprovedBy      INT           NULL,
    CONSTRAINT FK_EmployeeLeave_Employee FOREIGN KEY (EmployeeId) REFERENCES Employees(EmployeeId),
    CONSTRAINT FK_EmployeeLeave_Approver FOREIGN KEY (ApprovedBy) REFERENCES Users(UserId)
);

CREATE TABLE EmployeePermissions (
    EmployeePermissionId INT           IDENTITY(1,1) PRIMARY KEY,
    EmployeeId           INT           NOT NULL,
    PermissionType       NVARCHAR(50)  NOT NULL,
    RequestDate          DATE          NOT NULL,
    Status               NVARCHAR(50)  NOT NULL DEFAULT 'Pending',
    ApprovedBy           INT           NULL,
    CONSTRAINT FK_EmployeePermission_Employee FOREIGN KEY (EmployeeId) REFERENCES Employees(EmployeeId),
    CONSTRAINT FK_EmployeePermission_Approver FOREIGN KEY (ApprovedBy) REFERENCES Users(UserId)
);

/*==============================================================*/
/* Linking Tables for Finance Integration                        */
/*==============================================================*/
CREATE TABLE ModuleAccountMappings (
    ModuleAccountMappingId INT           IDENTITY(1,1) PRIMARY KEY,
    CompanyId              INT           NOT NULL,
    ModuleName             NVARCHAR(50)  NOT NULL,
    MappingKey             NVARCHAR(100) NOT NULL,
    AccountId              INT           NOT NULL,
    CONSTRAINT UQ_ModuleAccountMapping UNIQUE (CompanyId, ModuleName, MappingKey),
    CONSTRAINT FK_ModuleAccountMapping_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_ModuleAccountMapping_Account FOREIGN KEY (AccountId) REFERENCES Accounts(AccountId)
);

CREATE TABLE DocumentJournalLinks (
    DocumentJournalLinkId BIGINT        IDENTITY(1,1) PRIMARY KEY,
    CompanyId             INT           NOT NULL,
    SourceModule          NVARCHAR(50)  NOT NULL,
    SourceDocumentType    NVARCHAR(50)  NOT NULL,
    SourceDocumentId      INT           NOT NULL,
    JournalId             BIGINT        NOT NULL,
    CONSTRAINT UQ_DocumentJournalLink UNIQUE (CompanyId, SourceModule, SourceDocumentType, SourceDocumentId),
    CONSTRAINT FK_DocumentJournalLink_Company FOREIGN KEY (CompanyId) REFERENCES Companies(CompanyId),
    CONSTRAINT FK_DocumentJournalLink_Journal FOREIGN KEY (JournalId) REFERENCES Journals(JournalId)
);

GO
