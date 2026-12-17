-- ============================================================================
--  Group 7 - Mike's Motorboats
--  (6G4Z0041) Databases - 1CWK100
--
--  Members:
--    Wu Haoze      21909413
--    Xu Shenghan   21909408
--    Mu Quanchao   21909403
--    Hou Zongyu    21909458
--    Liu Bingyan   21909402
--    Liu Tinghe    21909409
--
--  Target DBMS: SQLite (the DBMS used throughout the unit's labs)
--  Run order:   DROP -> CREATE -> INSERT -> SELECT
--  Note: PRAGMA foreign_keys must be ON, otherwise SQLite silently ignores
--        every foreign key declared below.
-- ============================================================================

PRAGMA foreign_keys = ON;

-- ============================================================================
--  1. DROP
--  Children first, so that no foreign key is left dangling mid-script.
-- ============================================================================

DROP TABLE IF EXISTS DeliveryLine;
DROP TABLE IF EXISTS Delivery;
DROP TABLE IF EXISTS OrderLine;
DROP TABLE IF EXISTS PartOrder;
DROP TABLE IF EXISTS MaintenancePart;
DROP TABLE IF EXISTS Maintenance;
DROP TABLE IF EXISTS Rental;
DROP TABLE IF EXISTS Part;
DROP TABLE IF EXISTS Boat;
DROP TABLE IF EXISTS Customer;
DROP TABLE IF EXISTS Supplier;
DROP TABLE IF EXISTS Dealer;
DROP TABLE IF EXISTS Manufacturer;
DROP TABLE IF EXISTS BoatType;

-- ============================================================================
--  2. CREATE
--  Every table carries a primary key (C1). Entity references are enforced by
--  foreign keys. The domain rules from Appendix D are implemented as CHECK
--  constraints and are commented with the rule they satisfy.
-- ============================================================================

-- C3: a boat fits exactly one category and one size. classSize is the code
-- printed on the reservation cards (e.g. 'Std_MBoat'); boatClass and boatSize
-- are carried alongside it so that the two dimensions can be constrained and
-- queried separately.
CREATE TABLE BoatType (
    classSize    TEXT    NOT NULL,
    boatClass    TEXT    NOT NULL,
    boatSize     TEXT    NOT NULL,
    fullDayRate  NUMERIC NOT NULL,
    halfDayRate  NUMERIC NOT NULL,
    CONSTRAINT pk_boattype       PRIMARY KEY (classSize),
    CONSTRAINT uq_boattype_class_size UNIQUE (boatClass, boatSize),
    CONSTRAINT ck_boattype_class CHECK (boatClass IN ('Sailboat', 'Motorboat', 'Rowing boat')),
    CONSTRAINT ck_boattype_size  CHECK (boatSize  IN ('Very Large', 'Large', 'Standard', 'Small')),
    CONSTRAINT ck_boattype_rates CHECK (fullDayRate > 0 AND halfDayRate > 0)
);

-- C2: every email address is unique.
CREATE TABLE Manufacturer (
    manufacturerID        INTEGER NOT NULL,
    manufacturerName      TEXT    NOT NULL,
    manufacturerAddress   TEXT    NOT NULL,
    manufacturerPostcode  TEXT,
    manufacturerTelephone TEXT    NOT NULL,
    manufacturerEmail     TEXT    NOT NULL,
    CONSTRAINT pk_manufacturer    PRIMARY KEY (manufacturerID),
    CONSTRAINT uq_manufacturer_email UNIQUE (manufacturerEmail)
);

CREATE TABLE Dealer (
    dealerID        INTEGER NOT NULL,
    dealerName      TEXT    NOT NULL,
    dealerAddress   TEXT    NOT NULL,
    dealerPostcode  TEXT,
    dealerTelephone TEXT    NOT NULL,
    dealerEmail     TEXT    NOT NULL,
    CONSTRAINT pk_dealer      PRIMARY KEY (dealerID),
    CONSTRAINT uq_dealer_email UNIQUE (dealerEmail)
);

CREATE TABLE Supplier (
    supplierID        INTEGER NOT NULL,
    supplierName      TEXT    NOT NULL,
    supplierAddress   TEXT    NOT NULL,
    supplierPostcode  TEXT,
    supplierTelephone TEXT    NOT NULL,
    supplierEmail     TEXT    NOT NULL,
    CONSTRAINT pk_supplier      PRIMARY KEY (supplierID),
    CONSTRAINT uq_supplier_email UNIQUE (supplierEmail)
);

-- C2: customerEmail is NOT NULL and UNIQUE - a customer record cannot be
-- created without an email address, and no two customers may share one.
CREATE TABLE Customer (
    customerID        INTEGER NOT NULL,
    customerFirstName TEXT    NOT NULL,
    customerLastName  TEXT    NOT NULL,
    customerTelephone TEXT    NOT NULL,
    customerAddress   TEXT    NOT NULL,
    customerPostcode  TEXT,
    customerEmail     TEXT    NOT NULL,
    CONSTRAINT pk_customer      PRIMARY KEY (customerID),
    CONSTRAINT uq_customer_email UNIQUE (customerEmail)
);

-- C3: classSize must exist in BoatType.  C4: manufacturerID is NOT NULL.
-- Disposal is all-or-nothing: a boat is either still in the fleet or has a
-- sale date, a sale price and a dealer.
CREATE TABLE Boat (
    boatID           INTEGER NOT NULL,
    boatModel        TEXT    NOT NULL,
    purchaseDate     TEXT    NOT NULL,
    purchasePrice    NUMERIC NOT NULL,
    lastServiceDate  TEXT,
    saleDate         TEXT,
    salePrice        NUMERIC,
    classSize        TEXT    NOT NULL,
    manufacturerID   INTEGER NOT NULL,
    dealerID         INTEGER,
    CONSTRAINT pk_boat           PRIMARY KEY (boatID),
    CONSTRAINT fk_boat_type      FOREIGN KEY (classSize)      REFERENCES BoatType (classSize),
    CONSTRAINT fk_boat_manuf     FOREIGN KEY (manufacturerID) REFERENCES Manufacturer (manufacturerID),
    CONSTRAINT fk_boat_dealer    FOREIGN KEY (dealerID)       REFERENCES Dealer (dealerID),
    CONSTRAINT ck_boat_price     CHECK (purchasePrice > 0),
    CONSTRAINT ck_boat_disposal  CHECK (
        (saleDate IS NULL     AND salePrice IS NULL     AND dealerID IS NULL) OR
        (saleDate IS NOT NULL AND salePrice IS NOT NULL AND dealerID IS NOT NULL)),
    CONSTRAINT ck_boat_saleprice CHECK (salePrice IS NULL OR salePrice > 0)
);

-- One table holds both reservations and rentals. A row with boatID NULL is a
-- reservation for a class and size; the same row becomes a rental once a boat
-- is allocated. classSize is always known, because the price depends on it.
CREATE TABLE Rental (
    rentalID    INTEGER NOT NULL,
    rentalDate  TEXT    NOT NULL,
    hirePeriod  TEXT    NOT NULL,
    dateDue     TEXT    NOT NULL,
    dateBack    TEXT,
    amountDue   NUMERIC NOT NULL,
    paid        TEXT    NOT NULL DEFAULT 'N',
    customerID  INTEGER NOT NULL,
    classSize   TEXT    NOT NULL,
    boatID      INTEGER,
    CONSTRAINT pk_rental        PRIMARY KEY (rentalID),
    CONSTRAINT fk_rental_cust   FOREIGN KEY (customerID) REFERENCES Customer (customerID),
    CONSTRAINT fk_rental_type   FOREIGN KEY (classSize)  REFERENCES BoatType (classSize),
    CONSTRAINT fk_rental_boat   FOREIGN KEY (boatID)     REFERENCES Boat (boatID),
    CONSTRAINT ck_rental_period CHECK (hirePeriod IN ('HD', 'FD', '2D')),
    CONSTRAINT ck_rental_paid   CHECK (paid IN ('Y', 'N')),
    CONSTRAINT ck_rental_amount CHECK (amountDue >= 0),
    CONSTRAINT ck_rental_dates  CHECK (dateBack IS NULL OR dateBack >= rentalDate)
);

-- Weak entity: a maintenance reference number only means something together
-- with the boat it belongs to. C5: priority defaults to 2, range 1-3.
CREATE TABLE Maintenance (
    boatID             INTEGER NOT NULL,
    maintenanceRefNo   INTEGER NOT NULL,
    maintenanceType    TEXT    NOT NULL,
    faultDate          TEXT,
    faultDescription   TEXT,
    actionTaken        TEXT    NOT NULL,
    actionDate         TEXT    NOT NULL,
    priority           INTEGER NOT NULL DEFAULT 2,
    CONSTRAINT pk_maintenance   PRIMARY KEY (boatID, maintenanceRefNo),
    CONSTRAINT fk_maint_boat    FOREIGN KEY (boatID) REFERENCES Boat (boatID),
    CONSTRAINT ck_maint_type    CHECK (maintenanceType IN ('Service', 'Repair')),
    CONSTRAINT ck_maint_priority CHECK (priority BETWEEN 1 AND 3),
    CONSTRAINT ck_maint_fault   CHECK (
        (maintenanceType = 'Service' AND faultDate IS NULL AND faultDescription IS NULL) OR
        (maintenanceType = 'Repair'  AND faultDate IS NOT NULL AND faultDescription IS NOT NULL))
);

-- A part is always available from the manufacturer of the boat and, for at
-- most one part, from one further trusted supplier, hence both foreign keys.
CREATE TABLE Part (
    partID         INTEGER NOT NULL,
    partName       TEXT    NOT NULL,
    stockQuantity  INTEGER NOT NULL DEFAULT 0,
    unitCost       NUMERIC NOT NULL,
    manufacturerID INTEGER NOT NULL,
    supplierID     INTEGER,
    CONSTRAINT pk_part        PRIMARY KEY (partID),
    CONSTRAINT fk_part_manuf  FOREIGN KEY (manufacturerID) REFERENCES Manufacturer (manufacturerID),
    CONSTRAINT fk_part_supp   FOREIGN KEY (supplierID)     REFERENCES Supplier (supplierID),
    CONSTRAINT ck_part_stock  CHECK (stockQuantity >= 0),
    CONSTRAINT ck_part_cost   CHECK (unitCost > 0)
);

CREATE TABLE PartOrder (
    orderID      INTEGER NOT NULL,
    orderDate    TEXT    NOT NULL,
    orderStatus  TEXT    NOT NULL,
    supplierID   INTEGER NOT NULL,
    CONSTRAINT pk_partorder     PRIMARY KEY (orderID),
    CONSTRAINT fk_order_supp    FOREIGN KEY (supplierID) REFERENCES Supplier (supplierID),
    CONSTRAINT ck_order_status  CHECK (orderStatus IN ('Open', 'Part-delivered', 'Delivered', 'Cancelled'))
);

CREATE TABLE OrderLine (
    orderID           INTEGER NOT NULL,
    partID            INTEGER NOT NULL,
    quantityOrdered   INTEGER NOT NULL,
    quantityReceived  INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT pk_orderline      PRIMARY KEY (orderID, partID),
    CONSTRAINT fk_line_order     FOREIGN KEY (orderID) REFERENCES PartOrder (orderID),
    CONSTRAINT fk_line_part      FOREIGN KEY (partID)  REFERENCES Part (partID),
    CONSTRAINT ck_line_qty       CHECK (quantityOrdered > 0),
    CONSTRAINT ck_line_received  CHECK (quantityReceived >= 0 AND quantityReceived <= quantityOrdered)
);

CREATE TABLE Delivery (
    deliveryID    INTEGER NOT NULL,
    deliveryDate  TEXT    NOT NULL,
    orderID       INTEGER NOT NULL,
    CONSTRAINT pk_delivery     PRIMARY KEY (deliveryID),
    CONSTRAINT fk_delivery_ord FOREIGN KEY (orderID) REFERENCES PartOrder (orderID)
);

-- Partial delivery: one order may arrive in several deliveries, and each
-- delivery records how much of each order line it actually satisfied. The
-- composite key keeps a part from being delivered twice on the same delivery,
-- and the foreign key ties the line to the order line it fulfils.
CREATE TABLE DeliveryLine (
    deliveryID         INTEGER NOT NULL,
    orderID            INTEGER NOT NULL,
    partID             INTEGER NOT NULL,
    quantityDelivered  INTEGER NOT NULL,
    CONSTRAINT pk_deliveryline  PRIMARY KEY (deliveryID, orderID, partID),
    CONSTRAINT fk_dl_delivery   FOREIGN KEY (deliveryID) REFERENCES Delivery (deliveryID),
    CONSTRAINT fk_dl_orderline  FOREIGN KEY (orderID, partID) REFERENCES OrderLine (orderID, partID),
    CONSTRAINT ck_dl_qty        CHECK (quantityDelivered > 0)
);

CREATE TABLE MaintenancePart (
    boatID            INTEGER NOT NULL,
    maintenanceRefNo  INTEGER NOT NULL,
    partID            INTEGER NOT NULL,
    quantityUsed      INTEGER NOT NULL,
    CONSTRAINT pk_maintenancepart PRIMARY KEY (boatID, maintenanceRefNo, partID),
    CONSTRAINT fk_mp_maint FOREIGN KEY (boatID, maintenanceRefNo)
        REFERENCES Maintenance (boatID, maintenanceRefNo),
    CONSTRAINT fk_mp_part  FOREIGN KEY (partID) REFERENCES Part (partID),
    CONSTRAINT ck_mp_qty   CHECK (quantityUsed > 0)
);

--  3. INSERT
--  Parent tables before children.

-- ---- BoatType: the published price list (Appendix C) -----------------------
INSERT INTO BoatType VALUES ('VLrg_SBoat', 'Sailboat',    'Very Large', 240, 170);
INSERT INTO BoatType VALUES ('Lrg_SBoat',  'Sailboat',    'Large',      180, 120);
INSERT INTO BoatType VALUES ('Std_SBoat',  'Sailboat',    'Standard',   160, 100);
INSERT INTO BoatType VALUES ('Sml_SBoat',  'Sailboat',    'Small',      140,  90);
INSERT INTO BoatType VALUES ('VLrg_MBoat', 'Motorboat',   'Very Large', 280, 175);
INSERT INTO BoatType VALUES ('Lrg_MBoat',  'Motorboat',   'Large',      240, 150);
INSERT INTO BoatType VALUES ('Std_MBoat',  'Motorboat',   'Standard',   200, 125);
INSERT INTO BoatType VALUES ('Sml_MBoat',  'Motorboat',   'Small',      170, 110);
INSERT INTO BoatType VALUES ('VLrg_RBoat', 'Rowing boat', 'Very Large', 160, 100);
INSERT INTO BoatType VALUES ('Lrg_RBoat',  'Rowing boat', 'Large',      140,  90);
INSERT INTO BoatType VALUES ('Std_RBoat',  'Rowing boat', 'Standard',   120,  80);
INSERT INTO BoatType VALUES ('Sml_RBoat',  'Rowing boat', 'Small',      110,  70);

-- ---- Manufacturer (Appendix C) ---------------------------------------------
INSERT INTO Manufacturer VALUES (1,  'SuperBoat', 'Unit 7 Centurion Court, Leyland', 'PR25 3UO', '01772459666', 'admin@superboat.co.uk');
INSERT INTO Manufacturer VALUES (2,  'Explorer Boats UK', 'Meadow Lane, Burscough', NULL, '01704807654', 'admin@explorerboats.co.uk');
INSERT INTO Manufacturer VALUES (3,  'The Northwich Boat Company', 'Unit 1 Kings Lock Boatyard Booth Lane, Middlewich', NULL, '01270160160', 'admin@northwichboats.co.uk');
INSERT INTO Manufacturer VALUES (4,  'Collingwood Boat Builders', '29 Townsend Street', NULL, '01513742985', 'admin@collingwoodboats.co.uk');
INSERT INTO Manufacturer VALUES (5,  'Elton Moss Boat Builders', 'Unit 4 Kings Lock Boatyard Booth Lane, Middlewich', NULL, '01270760160', 'admin@eltonmossboats.co.uk');
INSERT INTO Manufacturer VALUES (6,  'Aintree Boat Company Ltd', 'Brookfield Drive, Liverpool', NULL, '01515239000', 'admin@aintreeboats.co.uk');
INSERT INTO Manufacturer VALUES (7,  'Braidbar Boats Ltd', 'Lord Vernons Wharf Lyme Road Higher, Poynton', NULL, '01625873471', 'admin@braidbarboats.co.uk');
INSERT INTO Manufacturer VALUES (8,  'Bourne Boat Builders Ltd', 'Teddesley Road, Penkridge', NULL, '01785714692', 'admin@bourneboats.co.uk');
INSERT INTO Manufacturer VALUES (9,  'Stoke on Trent Boat Building Co Ltd', 'Longport Wharf Station Street, Stoke-on-Trent', NULL, '01782813831', 'admin@stokeboats.co.uk');
INSERT INTO Manufacturer VALUES (10, 'MGM Boats Narrowboat Builders', '27 Mill Lane, Leicester', NULL, '01162640009', 'admin@mgmboats.co.uk');
-- five additional tuples (not in Appendix C)
INSERT INTO Manufacturer VALUES (11, 'Canal Craft Ltd', '12 Wharf Road, Nantwich', 'CW5 5AA', '01270123456', 'admin@canalcraft.co.uk');
INSERT INTO Manufacturer VALUES (12, 'Mersey Marine Works', 'Unit 3 Speke Hall Industrial Estate, Liverpool', 'L24 9HP', '01514445566', 'sales@merseymarine.co.uk');
INSERT INTO Manufacturer VALUES (13, 'Lancaster Boatyard', 'Quay Meadow, Lancaster', 'LA1 1QT', '01524667788', 'info@lancasterboatyard.co.uk');
INSERT INTO Manufacturer VALUES (14, 'Pennine Rowing Boats', '7 Mill Street, Skipton', 'BD23 1DT', '01756889900', 'admin@penninerowers.co.uk');
INSERT INTO Manufacturer VALUES (15, 'Coastal Hulls Ltd', '22 Harbour Way, Whitehaven', 'CA28 7XY', '01946112233', 'hello@coastalhulls.co.uk');

-- ---- Dealer (Appendix C) ---------------------------------------------------
INSERT INTO Dealer VALUES (1,  'Dalis Vannoort', '77 A828, Appin', NULL, '07574137463', 'dvannoort0@salon.com');
INSERT INTO Dealer VALUES (2,  'Joe''s Junk', '15 Back Lane, Buxton', 'BU27 3LP', '07365534221', 'JoesJunk@zdnet.com');
INSERT INTO Dealer VALUES (3,  'Hoebart Kubera', '4 Finedon House, Marine Parade, Littlestone', NULL, '07874051869', 'hkubera2@who.int');
INSERT INTO Dealer VALUES (4,  'Eva Iacomettii', '9 Hartlands, Onslow Road, Newent', NULL, '07880072148', 'eiacomettii3@admin.ch');
INSERT INTO Dealer VALUES (5,  'Alley Pate', '07610 Arizona Alley', NULL, '07822040557', 'apate4@gnu.org');
INSERT INTO Dealer VALUES (6,  'Korrie Legge', '1076 Evesham Road, Astwood Bank', NULL, '07380018233', 'klegge5@reference.com');
INSERT INTO Dealer VALUES (7,  'Minne Hinkens', '53 Balby Road, Balby', NULL, '07978390430', 'mhinkens6@smh.com.au');
INSERT INTO Dealer VALUES (8,  'Inigo MacAllaster', '1910 Farwell Plaza', NULL, '07893419552', 'imacallaster7@blogspot.com');
INSERT INTO Dealer VALUES (9,  'Linell Skeeles', '57 Great Russell Street, London', NULL, '07532931207', 'lskeeles8@goo.gl');
INSERT INTO Dealer VALUES (10, 'Sioux Drogan', '75 Thomas Parsons Square, Ely', NULL, '07417098738', 'sdrogan9@dropbox.com');
-- five additional tuples (not in Appendix C)
INSERT INTO Dealer VALUES (11, 'Preston Boat Traders', '5 Dock Road, Preston', 'PR1 8AB', '01772233445', 'sales@prestonboattraders.co.uk');
INSERT INTO Dealer VALUES (12, 'Lakeland Marine Sales', '18 Bowness Road, Kendal', 'LA9 4QR', '01539445566', 'info@lakelandmarine.co.uk');
INSERT INTO Dealer VALUES (13, 'Chester River Craft', '9 Handbridge, Chester', 'CH4 7JE', '01244556677', 'admin@chesterrivercraft.co.uk');
INSERT INTO Dealer VALUES (14, 'Wirral Boat Exchange', '3 New Ferry Road, Wirral', 'CH62 1AA', '01516778899', 'sales@wirralboatexchange.co.uk');
INSERT INTO Dealer VALUES (15, 'North Wales Boat Brokers', '14 Bangor Road, Llandudno', 'LL30 2YJ', '01492990011', 'admin@nwboatbrokers.co.uk');

-- ---- Supplier (Appendix C lists manufacturers and suppliers together) ------
INSERT INTO Supplier VALUES (1,  'SuperBoat', 'Unit 7 Centurion Court, Leyland', 'PR25 3UO', '01772459666', 'admin@superboat.co.uk');
INSERT INTO Supplier VALUES (2,  'Explorer Boats UK', 'Meadow Lane, Burscough', NULL, '01704807654', 'admin@explorerboats.co.uk');
INSERT INTO Supplier VALUES (3,  'The Northwich Boat Company', 'Unit 1 Kings Lock Boatyard Booth Lane, Middlewich', NULL, '01270160160', 'admin@northwichboats.co.uk');
INSERT INTO Supplier VALUES (4,  'Collingwood Boat Builders', '29 Townsend Street', NULL, '01513742985', 'admin@collingwoodboats.co.uk');
INSERT INTO Supplier VALUES (5,  'Elton Moss Boat Builders', 'Unit 4 Kings Lock Boatyard Booth Lane, Middlewich', NULL, '01270760160', 'admin@eltonmossboats.co.uk');
INSERT INTO Supplier VALUES (6,  'Aintree Boat Company Ltd', 'Brookfield Drive, Liverpool', NULL, '01515239000', 'admin@aintreeboats.co.uk');
INSERT INTO Supplier VALUES (7,  'Braidbar Boats Ltd', 'Lord Vernons Wharf Lyme Road Higher, Poynton', NULL, '01625873471', 'admin@braidbarboats.co.uk');
INSERT INTO Supplier VALUES (8,  'Bourne Boat Builders Ltd', 'Teddesley Road, Penkridge', NULL, '01785714692', 'admin@bourneboats.co.uk');
INSERT INTO Supplier VALUES (9,  'Stoke on Trent Boat Building Co Ltd', 'Longport Wharf Station Street, Stoke-on-Trent', NULL, '01782813831', 'admin@stokeboats.co.uk');
INSERT INTO Supplier VALUES (10, 'MGM Boats Narrowboat Builders', '27 Mill Lane, Leicester', NULL, '01162640009', 'admin@mgmboats.co.uk');
-- five additional tuples (not in Appendix C)
INSERT INTO Supplier VALUES (11, 'Canal Craft Ltd', '12 Wharf Road, Nantwich', 'CW5 5AA', '01270123456', 'admin@canalcraft.co.uk');
INSERT INTO Supplier VALUES (12, 'Mersey Marine Works', 'Unit 3 Speke Hall Industrial Estate, Liverpool', 'L24 9HP', '01514445566', 'sales@merseymarine.co.uk');
INSERT INTO Supplier VALUES (13, 'Lancaster Boatyard', 'Quay Meadow, Lancaster', 'LA1 1QT', '01524667788', 'info@lancasterboatyard.co.uk');
INSERT INTO Supplier VALUES (14, 'Pennine Rowing Boats', '7 Mill Street, Skipton', 'BD23 1DT', '01756889900', 'admin@penninerowers.co.uk');
INSERT INTO Supplier VALUES (15, 'Coastal Hulls Ltd', '22 Harbour Way, Whitehaven', 'CA28 7XY', '01946112233', 'hello@coastalhulls.co.uk');

-- ---- Customer (Appendix C, plus the four customers of Appendix B) ----------
INSERT INTO Customer VALUES (1,  'Dion',     'Brodnecke', '07174826351', '9 Oak Street, Liverpool', NULL, 'dbroes1d@who.int');
INSERT INTO Customer VALUES (2,  'Scarlett', 'Galley',    '03260476982', '886 Northport Parkway, Liverpool', NULL, 'scargr1c@imgur.com');
INSERT INTO Customer VALUES (3,  'Sissy',    'Gadson',    '04924556740', '95 Putney Road, Liverpool', NULL, 'sgadson1b@ucoz.com');
INSERT INTO Customer VALUES (4,  'Tabby',    'Minichi',   '07795213673', '6 Amoth Court, Warrington', NULL, 'minitabc@imgur.com');
INSERT INTO Customer VALUES (5,  'Nellie',   'Greenmon',  '03816078215', '40 Graceland Crossing, Liverpool', NULL, 'nelliegreen12@patch.com');
INSERT INTO Customer VALUES (6,  'Hanny',    'Marsters',  '07075576685', '2 Almo Trail, Liverpool', NULL, 'hmarsters@netlog.com');
INSERT INTO Customer VALUES (7,  'Oswell',   'Aspinell',  '09931348133', '64 Jackson Road, Liverpool', NULL, 'OsAspinell@digg.com');
INSERT INTO Customer VALUES (8,  'Florance', 'Baston',    '07315082134', '40 Magdeline Lane, Warrington', NULL, 'FloBar@dirtg.com');
INSERT INTO Customer VALUES (9,  'Candice',  'Tumilson',  '016398246574', '1 Farragut Parkway, Liverpool', NULL, 'canditum15@bloomberg.com');
INSERT INTO Customer VALUES (10, 'Clair',    'Bavin',     '06245985897', '87 Toban Drive, Liverpool', NULL, 'clairBav@sprog.it');
INSERT INTO Customer VALUES (11, 'John',     'Terry',     '020177222', '54 Posh Row, Chelsea', 'SE10 1NH', 'jterry@example.com');
INSERT INTO Customer VALUES (12, 'Justin',   'Bieber',    '016775641', '21 Grimshaw Lane, LA', 'LABC564', 'jbieber@example.com');
INSERT INTO Customer VALUES (13, 'David',    'Hockney',   '015432641', '21 Boss Street, Newcastle', 'N1 1XY', 'dhockney@example.com');
INSERT INTO Customer VALUES (14, 'David',    'Blaine',    '015432641', '21 Boss Street, Newcastle', 'N1 1XY', 'dblaine@example.com');
-- five additional tuples (not in Appendix C)
INSERT INTO Customer VALUES (15, 'Gareth', 'Pryce',       '07700900111', '12 Heol y Coed, Cardiff',        'CF14 3AB', 'gpryce@example.com');
INSERT INTO Customer VALUES (16, 'Nadia',  'Hussain',     '07700900222', '48 Wilmslow Road, Manchester',   'M14 5TQ',  'nhussain@example.com');
INSERT INTO Customer VALUES (17, 'Colin',  'Wright',      '07700900333', '7 Fishergate, Preston',          'PR1 2AB',  'cwright@example.com');
INSERT INTO Customer VALUES (18, 'Fiona',  'MacLeod',     '07700900444', '23 Great Western Road, Glasgow', 'G4 9AA',   'fiona.macleod@example.com');
INSERT INTO Customer VALUES (19, 'Derek',  'Ollerenshaw', '07700900555', '5 Buxton Road, Stockport',       'SK2 6NB',  'dollerenshaw@example.com');

-- ---- Boat (Appendix C, 23 boats; 1 and 2 sold to dealer 2) -----------------
INSERT INTO Boat VALUES (1,  'Explorer',     '2010-11-22', 3910, '2020-10-22', '2020-01-02', 1500, 'Std_MBoat',  1, 2);
INSERT INTO Boat VALUES (2,  'TurboSail',    '2009-10-12', 3840, '2019-10-08', '2019-10-10', 1600, 'VLrg_SBoat', 2, 2);
INSERT INTO Boat VALUES (3,  'MasterSail',   '2015-10-12', 3240, '2020-10-12', NULL, NULL, 'Lrg_SBoat',  2, NULL);
INSERT INTO Boat VALUES (4,  'SmallSailor',  '2015-11-12', 2040, '2020-10-14', NULL, NULL, 'Sml_SBoat',  3, NULL);
INSERT INTO Boat VALUES (5,  'SmallSailor',  '2015-11-12', 2040, '2020-10-13', NULL, NULL, 'Sml_SBoat',  3, NULL);
INSERT INTO Boat VALUES (6,  'Grande',       '2015-01-14', 5440, '2020-10-15', NULL, NULL, 'Lrg_MBoat',  5, NULL);
INSERT INTO Boat VALUES (7,  'Grande',       '2015-01-14', 5440, '2020-09-13', NULL, NULL, 'Lrg_MBoat',  5, NULL);
INSERT INTO Boat VALUES (8,  'Turbo Mid',    '2015-01-14', 5440, '2020-09-13', NULL, NULL, 'Std_MBoat',  2, NULL);
INSERT INTO Boat VALUES (9,  'RowStream',    '2015-01-12', 440,  '2020-08-10', NULL, NULL, 'Lrg_RBoat',  3, NULL);
INSERT INTO Boat VALUES (10, 'RowerX',       '2015-01-12', 320,  '2020-09-22', NULL, NULL, 'Std_RBoat',  4, NULL);
INSERT INTO Boat VALUES (11, 'Explorer',     '2016-01-10', 3320, '2020-03-03', NULL, NULL, 'Lrg_SBoat',  1, NULL);
INSERT INTO Boat VALUES (12, 'Navigator',    '2016-01-10', 3320, '2020-04-03', NULL, NULL, 'Std_SBoat',  1, NULL);
INSERT INTO Boat VALUES (13, 'Turbo Mid',    '2018-02-14', 4440, '2020-09-14', NULL, NULL, 'Std_MBoat',  2, NULL);
INSERT INTO Boat VALUES (14, 'Turbo Mid',    '2018-02-14', 4440, '2020-09-13', NULL, NULL, 'Std_MBoat',  2, NULL);
INSERT INTO Boat VALUES (15, 'MasterBlaster','2018-01-14', 5440, '2019-10-14', NULL, NULL, 'Lrg_MBoat',  7, NULL);
INSERT INTO Boat VALUES (16, 'HappyRower',   '2018-01-10', 340,  '2020-10-02', NULL, NULL, 'Sml_RBoat',  8, NULL);
INSERT INTO Boat VALUES (17, 'HappyRower',   '2018-01-10', 340,  '2020-10-02', NULL, NULL, 'Sml_RBoat',  8, NULL);
INSERT INTO Boat VALUES (18, 'Streamer',     '2017-01-09', 640,  '2020-10-07', NULL, NULL, 'VLrg_RBoat', 3, NULL);
INSERT INTO Boat VALUES (19, 'Great Row',    '2019-01-19', 650,  '2020-09-12', NULL, NULL, 'VLrg_RBoat', 4, NULL);
INSERT INTO Boat VALUES (20, 'SuperBlaster', '2018-01-14', 7440, '2020-08-07', NULL, NULL, 'VLrg_MBoat', 7, NULL);
INSERT INTO Boat VALUES (21, 'Lizard',       '2017-01-09', 340,  '2020-10-04', NULL, NULL, 'Std_RBoat',  6, NULL);
INSERT INTO Boat VALUES (22, 'Grande',       '2018-02-14', 5440, '2020-09-13', NULL, NULL, 'Lrg_MBoat',  5, NULL);
INSERT INTO Boat VALUES (23, 'MasterSail',   '2015-10-12', 3240, '2020-01-27', NULL, NULL, 'Lrg_SBoat',  2, NULL);
-- five additional tuples (not in Appendix C)
INSERT INTO Boat VALUES (24, 'Voyager',      '2019-03-12', 4200, NULL, NULL, NULL, 'Std_MBoat',  4, NULL);
INSERT INTO Boat VALUES (25, 'Heron',        '2018-06-20', 1980, NULL, NULL, NULL, 'Sml_SBoat',  2, NULL);
INSERT INTO Boat VALUES (26, 'Barge Master', '2017-09-05',  680, NULL, NULL, NULL, 'VLrg_RBoat', 6, NULL);
INSERT INTO Boat VALUES (27, 'Sea Crest',    '2016-11-11', 5100, NULL, NULL, NULL, 'Lrg_MBoat',  5, NULL);
INSERT INTO Boat VALUES (28, 'Dinghy Duo',   '2020-02-02', 1250, NULL, NULL, NULL, 'Sml_MBoat',  8, NULL);

-- ---- Rental: the 26 reservation cards, plus Appendix B's four hires --------
-- A NULL boatID means the card never turned into a hire (a reservation).
-- Rows taken from Appendix B (rent numbers 4734, 4745, 4812, 4875) carry the
-- actual return dates printed on that record.
INSERT INTO Rental VALUES (5341, '2019-10-20', 'FD', '2019-10-20', '2019-10-20', 240, 'N', 4,  'Lrg_MBoat', 6);
INSERT INTO Rental VALUES (5342, '2020-04-27', 'FD', '2020-04-27', '2020-04-27', 180, 'Y', 1,  'Lrg_SBoat', 16);
INSERT INTO Rental VALUES (5343, '2019-12-09', 'FD', '2019-12-09', '2019-12-09', 240, 'Y', 2,  'Lrg_MBoat', 6);
INSERT INTO Rental VALUES (5344, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 280, 'Y', 1,  'Lrg_RBoat', 9);
INSERT INTO Rental VALUES (5345, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 220, 'Y', 2,  'Sml_RBoat', 16);
INSERT INTO Rental VALUES (5346, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 240, 'Y', 4,  'Lrg_MBoat', 6);
INSERT INTO Rental VALUES (5347, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 240, 'Y', 9,  'Lrg_MBoat', 7);
INSERT INTO Rental VALUES (5348, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 240, 'Y', 6,  'Lrg_MBoat', 15);
INSERT INTO Rental VALUES (5349, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 140, 'Y', 7,  'Lrg_RBoat', 9);
INSERT INTO Rental VALUES (5350, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 180, 'Y', 2,  'Lrg_SBoat', 9);
INSERT INTO Rental VALUES (5351, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 180, 'N', 2,  'Lrg_SBoat', 11);
INSERT INTO Rental VALUES (5352, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 110, 'Y', 5,  'Sml_RBoat', 16);
INSERT INTO Rental VALUES (5353, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 110, 'Y', 5,  'Sml_RBoat', 17);
INSERT INTO Rental VALUES (5354, '2020-10-20', '2D', '2020-10-21', '2020-10-21', 400, 'Y', 9,  'Std_MBoat', 14);
INSERT INTO Rental VALUES (5355, '2020-10-20', '2D', '2020-10-21', '2020-10-21', 400, 'Y', 9,  'Std_MBoat', 13);
INSERT INTO Rental VALUES (5356, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 200, 'Y', 1,  'Std_MBoat', 8);
INSERT INTO Rental VALUES (5357, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 200, 'Y', 6,  'Std_MBoat', 1);
INSERT INTO Rental VALUES (5358, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 120, 'Y', 7,  'Std_RBoat', 10);
INSERT INTO Rental VALUES (5359, '2020-10-20', 'FD', '2020-10-20', NULL,         160, 'N', 10, 'Std_SBoat', NULL);
INSERT INTO Rental VALUES (5360, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 280, 'Y', 4,  'VLrg_MBoat', 20);
INSERT INTO Rental VALUES (5361, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 240, 'Y', 8,  'VLrg_SBoat', 2);
INSERT INTO Rental VALUES (5362, '2020-10-20', 'FD', '2020-10-20', NULL,         100, 'N', 3,  'VLrg_RBoat', NULL);
INSERT INTO Rental VALUES (5363, '2020-10-20', 'FD', '2020-10-20', NULL,         100, 'N', 3,  'VLrg_RBoat', NULL);
INSERT INTO Rental VALUES (5364, '2020-10-20', 'FD', '2020-10-20', '2020-10-20', 110, 'Y', 8,  'Sml_SBoat', 4);
INSERT INTO Rental VALUES (5365, '2020-10-20', 'FD', '2020-10-20', NULL,         120, 'N', 3,  'Std_RBoat', NULL);
INSERT INTO Rental VALUES (5366, '2020-10-20', 'HD', '2020-10-20', '2020-10-20',  80, 'Y', 10, 'Std_RBoat', 21);
INSERT INTO Rental VALUES (4734, '2019-05-02', 'HD', '2019-05-02', '2019-05-02', 180, 'N', 11, 'Std_MBoat', 1);
INSERT INTO Rental VALUES (4745, '2019-05-03', 'HD', '2019-05-03', '2019-05-03', 170, 'N', 12, 'Std_MBoat', 1);
INSERT INTO Rental VALUES (4812, '2019-05-04', '2D', '2019-05-05', '2019-05-06', 240, 'N', 13, 'Std_MBoat', 1);
INSERT INTO Rental VALUES (4875, '2019-05-06', 'FD', '2019-05-06', '2019-05-06', 240, 'N', 14, 'Std_MBoat', 1);

-- ---- Rental: the five additional tuples required by the brief --------------
-- 5367 and 5371 were picked up but never returned; 5369 is a reservation that
-- has not yet become a hire; 5368 and 5370 are ordinary completed hires.
INSERT INTO Rental VALUES (5367, '2020-10-19', 'FD', '2020-10-19', NULL,         180, 'Y', 7,  'Lrg_SBoat',  3);
INSERT INTO Rental VALUES (5368, '2020-10-18', 'FD', '2020-10-18', '2020-10-18', 200, 'N', 12, 'Std_MBoat',  13);
INSERT INTO Rental VALUES (5369, '2020-10-21', 'HD', '2020-10-21', NULL,         110, 'N', 5,  'Sml_RBoat',  NULL);
INSERT INTO Rental VALUES (5370, '2019-06-10', 'FD', '2019-06-10', '2019-06-11', 240, 'Y', 6,  'Lrg_MBoat',  22);
INSERT INTO Rental VALUES (5371, '2020-09-28', 'FD', '2020-09-28', NULL,         280, 'N', 9,  'VLrg_MBoat', 20);

-- ---- Maintenance: boat 1's history from Appendix A, plus six jobs ----------
-- Six rather than five because query 2f asks what was repaired on a single
-- day, and one of the additional jobs is placed on that day so the query has
-- something to find.
-- priority is omitted on the first five rows so that the DEFAULT 2 (C5) does
-- the work, which is what the constraint describes.
INSERT INTO Maintenance (boatID, maintenanceRefNo, maintenanceType, faultDate, faultDescription, actionTaken, actionDate)
VALUES (1, 1, 'Repair',  '2015-02-15', 'Chipped propeller',          'Replace propeller', '2015-02-27');
INSERT INTO Maintenance (boatID, maintenanceRefNo, maintenanceType, faultDate, faultDescription, actionTaken, actionDate)
VALUES (1, 2, 'Repair',  '2015-07-10', 'Bilge pumps gone',          'New bilge pumps',   '2015-08-27');
INSERT INTO Maintenance (boatID, maintenanceRefNo, maintenanceType, faultDate, faultDescription, actionTaken, actionDate)
VALUES (1, 3, 'Service', NULL,         NULL,                        'New head pumps',    '2015-08-15');
INSERT INTO Maintenance (boatID, maintenanceRefNo, maintenanceType, faultDate, faultDescription, actionTaken, actionDate)
VALUES (1, 4, 'Service', NULL,         NULL,                        'Normal service',    '2016-03-20');
INSERT INTO Maintenance (boatID, maintenanceRefNo, maintenanceType, faultDate, faultDescription, actionTaken, actionDate)
VALUES (1, 5, 'Repair',  '2016-12-02', 'Cutless bearing worn through', 'Fit new bearing', '2017-01-27');
INSERT INTO Maintenance VALUES (3,  1, 'Service', NULL,         NULL,                          'Normal service',                        '2020-06-15', 2);
INSERT INTO Maintenance VALUES (3,  2, 'Repair',  '2020-09-02', 'Split sail',                 'Replace sail',                          '2020-09-10', 1);
INSERT INTO Maintenance VALUES (4,  1, 'Repair',  '2019-04-18', 'Torn sail',                  'Repair sail',                           '2019-04-25', 3);
INSERT INTO Maintenance VALUES (6,  1, 'Service', NULL,         NULL,                          'Normal service',                        '2020-07-01', 2);
INSERT INTO Maintenance VALUES (20, 1, 'Repair',  '2020-05-12', 'Loose wiring connections',   'Tighten wiring and replace fuel filter', '2020-05-20', 1);
INSERT INTO Maintenance VALUES (16, 1, 'Repair',  '2019-07-07', 'Bent rowlock',               'Replace rowlock',                       '2019-07-08', 2);

-- ---- Part (no parts data was supplied, so these are the extra tuples) ------
INSERT INTO Part VALUES (1, 'Propeller blade', 6,  85.00, 7, 3);
INSERT INTO Part VALUES (2, 'Bilge pump',      4, 120.00, 3, 5);
INSERT INTO Part VALUES (3, 'Cutless bearing', 8,  45.50, 2, 6);
INSERT INTO Part VALUES (4, 'Fuel filter',    20,  12.75, 5, 1);
INSERT INTO Part VALUES (5, 'Impeller',       10,  18.00, 9, 2);

-- ---- PartOrder -------------------------------------------------------------
INSERT INTO PartOrder VALUES (1, '2020-09-01', 'Delivered',      3);
INSERT INTO PartOrder VALUES (2, '2020-09-15', 'Part-delivered', 5);
INSERT INTO PartOrder VALUES (3, '2020-09-20', 'Open',           6);
INSERT INTO PartOrder VALUES (4, '2019-11-05', 'Delivered',      1);
INSERT INTO PartOrder VALUES (5, '2020-01-10', 'Delivered',      2);

-- ---- OrderLine -------------------------------------------------------------
INSERT INTO OrderLine VALUES (1, 1, 4,  4);
INSERT INTO OrderLine VALUES (2, 2, 2,  2);
INSERT INTO OrderLine VALUES (3, 3, 6,  0);
INSERT INTO OrderLine VALUES (4, 4, 10, 10);
INSERT INTO OrderLine VALUES (5, 5, 5,  5);

-- ---- Delivery --------------------------------------------------------------
INSERT INTO Delivery VALUES (1, '2020-09-05', 1);
INSERT INTO Delivery VALUES (2, '2020-09-25', 2);
INSERT INTO Delivery VALUES (3, '2019-11-12', 4);
INSERT INTO Delivery VALUES (4, '2020-01-20', 5);
INSERT INTO Delivery VALUES (5, '2020-10-06', 2);

-- ---- DeliveryLine: order 2 arrived in two instalments (1 + 1 of 2) ---------
INSERT INTO DeliveryLine VALUES (1, 1, 1, 4);
INSERT INTO DeliveryLine VALUES (2, 2, 2, 1);
INSERT INTO DeliveryLine VALUES (3, 4, 4, 10);
INSERT INTO DeliveryLine VALUES (4, 5, 5, 5);
INSERT INTO DeliveryLine VALUES (5, 2, 2, 1);

-- ---- MaintenancePart -------------------------------------------------------
INSERT INTO MaintenancePart VALUES (1, 1, 1, 1);
INSERT INTO MaintenancePart VALUES (1, 2, 2, 2);
INSERT INTO MaintenancePart VALUES (1, 3, 2, 1);
INSERT INTO MaintenancePart VALUES (1, 5, 3, 1);
INSERT INTO MaintenancePart VALUES (20, 1, 4, 1);

-- ============================================================================
--  4. SELECT
--  One query per table, to show that every row has been inserted.

SELECT * FROM BoatType;
SELECT * FROM Manufacturer;
SELECT * FROM Dealer;
SELECT * FROM Supplier;
SELECT * FROM Customer;
SELECT * FROM Boat;
SELECT * FROM Rental;
SELECT * FROM Maintenance;
SELECT * FROM Part;
SELECT * FROM PartOrder;
SELECT * FROM OrderLine;
SELECT * FROM Delivery;
SELECT * FROM DeliveryLine;
SELECT * FROM MaintenancePart;

--  5. QUERIES (Part 3 of the report)
--  One query per student per section. Every query is labelled with its full
--  number and letter, the member's full name and their MMU student ID, as the
--  brief requires. Three sections offer only five questions between them, so
--  two members share one question in sections 3, 4 and 6; this is noted on the
--  query itself.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Q1a — Wu Haoze (21909413)
-- It is 19/10/2020. Return all reservations for 20-21/10/2020, showing the reservation number, customer number, rental date and the class and size of boat. Order by customer ID ascending; the rental date column must be titled “Rental Date”.
-- ----------------------------------------------------------------------------
SELECT r.rentalID                                AS 'Reservation Number',
       r.customerID                             AS 'Customer Number',
       r.rentalDate                             AS 'Rental Date',
       t.boatClass                              AS 'Class',
       t.boatSize                               AS 'Size'
FROM   Rental r
       JOIN BoatType t ON r.classSize = t.classSize
WHERE  r.rentalDate BETWEEN '2020-10-20' AND '2020-10-21'
ORDER  BY r.customerID;

-- ----------------------------------------------------------------------------
-- Q1b — Xu Shenghan (21909408)
-- Return all maintenance jobs completed between 28 April 2016 and 20 October 2020, showing the boat id, fault date, maintenance date, fault description and the action taken. Order by the most recent maintenance job; the fault description column must be titled “Fault Description”.
-- ----------------------------------------------------------------------------
SELECT m.boatID                                   AS 'Boat ID',
       m.faultDate                                AS 'Fault Date',
       m.actionDate                               AS 'Maintenance Date',
       m.faultDescription                         AS 'Fault Description',
       m.actionTaken                              AS 'Action Taken'
FROM   Maintenance m
WHERE  m.actionDate BETWEEN '2016-04-28' AND '2020-10-20'
ORDER  BY m.actionDate DESC;

-- ----------------------------------------------------------------------------
-- Q1c — Mu Quanchao (21909403)
-- Mike wants to send reservation reminders to everyone with a reservation on 19-25/10/2020 who has not paid in advance. Show the reservation number, customer number, rental date and class and size of boat, ordered by customer ID and then rental date.
-- ----------------------------------------------------------------------------
SELECT r.rentalID                                AS 'Reservation Number',
       r.customerID                             AS 'Customer Number',
       r.rentalDate                             AS 'Rental Date',
       t.boatClass                              AS 'Class',
       t.boatSize                               AS 'Size'
FROM   Rental r
       JOIN BoatType t ON r.classSize = t.classSize
WHERE  r.rentalDate BETWEEN '2020-10-19' AND '2020-10-25'
       AND r.paid = 'N'
       AND r.boatID IS NULL
ORDER  BY r.customerID, r.rentalDate;

-- ----------------------------------------------------------------------------
-- Q1d — Hou Zongyu (21909458)
-- Return all reservations for 19-25/10/2020 where the boat was never actually picked up, showing the reservation number, customer number, rental date and class and size of boat.
-- ----------------------------------------------------------------------------
SELECT r.rentalID                                AS 'Reservation Number',
       r.customerID                             AS 'Customer Number',
       r.rentalDate                             AS 'Rental Date',
       t.boatClass                              AS 'Class',
       t.boatSize                               AS 'Size'
FROM   Rental r
       JOIN BoatType t ON r.classSize = t.classSize
WHERE  r.rentalDate BETWEEN '2020-10-19' AND '2020-10-25'
       AND r.boatID IS NULL
ORDER  BY r.customerID, r.rentalDate;

-- ----------------------------------------------------------------------------
-- Q1e — Liu Bingyan (21909402)
-- Return any rentals (reservations that have also been picked up) before 2020 that have never been paid for, showing the reservation number, customer number, rental date and class and size of boat.
-- ----------------------------------------------------------------------------
SELECT r.rentalID                                AS 'Reservation Number',
       r.customerID                             AS 'Customer Number',
       r.rentalDate                             AS 'Rental Date',
       t.boatClass                              AS 'Class',
       t.boatSize                               AS 'Size'
FROM   Rental r
       JOIN BoatType t ON r.classSize = t.classSize
WHERE  r.rentalDate < '2020-01-01'
       AND r.boatID IS NOT NULL
       AND r.paid = 'N'
ORDER  BY r.rentalDate;

-- ----------------------------------------------------------------------------
-- Q1f — Liu Tinghe (21909409)
-- Return everything known about all work done on boat 1, without showing the boat id column, with the most recent maintenance at the top and the fault date titled “Fault Date”.
-- ----------------------------------------------------------------------------
SELECT m.maintenanceType                        AS 'Type',
       m.faultDate                                AS 'Fault Date',
       m.faultDescription                         AS 'Fault Description',
       m.actionTaken                              AS 'Action Taken',
       m.actionDate                               AS 'Action Date',
       m.priority                                 AS 'Priority'
FROM   Maintenance m
WHERE  m.boatID = 1
ORDER  BY m.actionDate DESC;

-- ----------------------------------------------------------------------------
-- Q2a — Wu Haoze (21909413)
-- Find all the normal services in the sample records that took place in 2020, showing the maintenance id and the maintenance action concatenated with a space between them, and the maintenance date.
-- ----------------------------------------------------------------------------
SELECT m.boatID || '-' || m.maintenanceRefNo || ' ' || m.actionTaken AS 'Maintenance ID and Action',
       m.actionDate                                               AS 'Maintenance Date'
FROM   Maintenance m
WHERE  m.maintenanceType = 'Service'
       AND m.actionDate BETWEEN '2020-01-01' AND '2020-12-31';

-- ----------------------------------------------------------------------------
-- Q2b — Xu Shenghan (21909408)
-- Find all boats that contain “Blaster” or “Turbo” in their model name, showing the boat id and model concatenated with a space, the purchase price and the purchase date.
-- ----------------------------------------------------------------------------
SELECT b.boatID || ' ' || b.boatModel          AS 'Boat',
       b.purchasePrice                            AS 'Purchase Price',
       b.purchaseDate                             AS 'Purchase Date'
FROM   Boat b
WHERE  b.boatModel LIKE '%Blaster%'
       OR b.boatModel LIKE '%Turbo%';

-- ----------------------------------------------------------------------------
-- Q2c — Mu Quanchao (21909403)
-- Find all reservations for sail boats in October 2020, showing the reservation id concatenated with the class and size, and the rental date.
-- ----------------------------------------------------------------------------
SELECT r.rentalID || ' ' || t.boatClass || ' ' || t.boatSize AS 'Reservation',
       r.rentalDate                                                  AS 'Rental Date'
FROM   Rental r
       JOIN BoatType t ON r.classSize = t.classSize
WHERE  t.boatClass = 'Sailboat'
       AND r.rentalDate BETWEEN '2020-10-01' AND '2020-10-31';

-- ----------------------------------------------------------------------------
-- Q2d — Hou Zongyu (21909458)
-- Find all maintenance jobs between 01/01/2015 and the end of March 2015 that involved fixing a propeller, showing the boat id, the maintenance id and action concatenated, and the maintenance date.
-- ----------------------------------------------------------------------------
SELECT m.boatID                                              AS 'Boat ID',
       m.boatID || '-' || m.maintenanceRefNo || ' ' || m.actionTaken AS 'Maintenance',
       m.actionDate                                             AS 'Maintenance Date'
FROM   Maintenance m
WHERE  m.actionDate BETWEEN '2015-01-01' AND '2015-03-31'
       AND m.actionTaken LIKE '%propeller%';

-- ----------------------------------------------------------------------------
-- Q2e — Liu Bingyan (21909402)
-- Find all customers whose last name starts with T or A, showing the customer id and the first and last names concatenated with a space.
-- ----------------------------------------------------------------------------
SELECT c.customerID                                  AS 'Customer ID',
       c.customerFirstName || ' ' || c.customerLastName  AS 'Name'
FROM   Customer c
WHERE  c.customerLastName LIKE 'T%'
       OR c.customerLastName LIKE 'A%';

-- ----------------------------------------------------------------------------
-- Q2f — Liu Tinghe (21909409)
-- Return a count of the number of boats that were being fixed on 8/7/2019, not including services.
-- ----------------------------------------------------------------------------
SELECT COUNT(DISTINCT m.boatID) AS 'Boats being fixed on 8/7/2019'
FROM   Maintenance m
WHERE  m.actionDate = '2019-07-08'
       AND m.maintenanceType = 'Repair';

-- ----------------------------------------------------------------------------
-- Q3a — Wu Haoze (21909413)
-- Find the number of rentals not paid for prior to 22/10/2020.
-- ----------------------------------------------------------------------------
SELECT COUNT(*) AS 'Rentals not paid for before 22/10/2020'
FROM   Rental
WHERE  paid = 'N'
       AND rentalDate < '2020-10-22';

-- ----------------------------------------------------------------------------
-- Q3b — Xu Shenghan (21909408)
-- Find the average price paid for a rental in 2020, to two decimal places.
-- ----------------------------------------------------------------------------
SELECT ROUND(AVG(amountDue), 2) AS 'Average price paid per rental in 2020'
FROM   Rental
WHERE  rentalDate BETWEEN '2020-01-01' AND '2020-12-31';

-- ----------------------------------------------------------------------------
-- Q3c — Mu Quanchao (21909403)
-- Work out the number of reservations per week in October 2020, using plain arithmetic rather than an average function.
-- ----------------------------------------------------------------------------
SELECT ROUND(COUNT(*) / (31.0 / 7), 2) AS 'Reservations per week in October 2020'
FROM   Rental
WHERE  rentalDate BETWEEN '2020-10-01' AND '2020-10-31';

-- ----------------------------------------------------------------------------
-- Q3d — Hou Zongyu (21909458)
-- Return the number of motorboats reserved in 2019.
-- ----------------------------------------------------------------------------
SELECT COUNT(*) AS 'Motorboats reserved in 2019'
FROM   Rental r
       JOIN BoatType t ON r.classSize = t.classSize
WHERE  t.boatClass = 'Motorboat'
       AND r.rentalDate BETWEEN '2019-01-01' AND '2019-12-31';

-- ----------------------------------------------------------------------------
-- Q3e — Liu Bingyan (21909402)
-- Find the number of maintenance actions completed in 2015 up to the end of October that involved pumps, searching both upper and lower case.
-- ----------------------------------------------------------------------------
SELECT COUNT(*) AS 'Pump maintenance actions in 2015 to end of October'
FROM   Maintenance
WHERE  actionDate BETWEEN '2015-01-01' AND '2015-10-31'
       AND (LOWER(actionTaken)                    LIKE '%pump%'
            OR LOWER(COALESCE(faultDescription, '')) LIKE '%pump%');

-- ----------------------------------------------------------------------------
-- Q3d — Liu Tinghe (21909409)
-- Return the number of motorboats reserved in 2019. (Worked independently by a second member; the numbers in this section do not divide evenly between six members.)
-- ----------------------------------------------------------------------------
SELECT COUNT(*) AS 'Motorboats reserved in 2019'
FROM   Rental r
       JOIN BoatType t ON r.classSize = t.classSize
WHERE  t.boatClass = 'Motorboat'
       AND r.rentalDate BETWEEN '2019-01-01' AND '2019-12-31';

-- ----------------------------------------------------------------------------
-- Q4a — Wu Haoze (21909413)
-- Find the number of completed boat hires in October 2020 for each class and size combination, with the column titled “Number of completed Boat Hires” and the busiest combinations at the top.
-- ----------------------------------------------------------------------------
SELECT t.boatClass        AS 'Class',
       t.boatSize         AS 'Size',
       COUNT(*)           AS 'Number of completed Boat Hires'
FROM   Rental r
       JOIN BoatType t ON r.classSize = t.classSize
WHERE  r.rentalDate BETWEEN '2020-10-01' AND '2020-10-31'
       AND r.dateBack IS NOT NULL
GROUP  BY t.boatClass, t.boatSize
ORDER  BY COUNT(*) DESC;

-- ----------------------------------------------------------------------------
-- Q4b — Xu Shenghan (21909408)
-- Show the class and size combinations that are most and least popular for reservations in 2020, most popular at the top.
-- ----------------------------------------------------------------------------
SELECT t.boatClass                    AS 'Class',
       t.boatSize                     AS 'Size',
       COUNT(*)                       AS 'Reservations in 2020'
FROM   Rental r
       JOIN BoatType t ON r.classSize = t.classSize
WHERE  r.rentalDate BETWEEN '2020-01-01' AND '2020-12-31'
GROUP  BY t.boatClass, t.boatSize
ORDER  BY COUNT(*) DESC;

-- ----------------------------------------------------------------------------
-- Q4c — Mu Quanchao (21909403)
-- Find the most and least common hire periods for reservations since 2018, with the column titled “Hire Period Length” and the most common period at the top.
-- ----------------------------------------------------------------------------
SELECT hirePeriod                        AS 'Hire Period Length',
       COUNT(*)                            AS 'Reservations since 2018'
FROM   Rental
WHERE  rentalDate >= '2018-01-01'
GROUP  BY hirePeriod
ORDER  BY COUNT(*) DESC;

-- ----------------------------------------------------------------------------
-- Q4d — Hou Zongyu (21909458)
-- Find the most popular prices for completed rentals, most common at the top.
-- ----------------------------------------------------------------------------
SELECT amountDue                AS 'Rental Price',
       COUNT(*)                   AS 'Number of completed rentals'
FROM   Rental
WHERE  dateBack IS NOT NULL
GROUP  BY amountDue
ORDER  BY COUNT(*) DESC;

-- ----------------------------------------------------------------------------
-- Q4e — Liu Bingyan (21909402)
-- Find the class and size combinations of which Mike's Motorboats has the most stock, excluding boats that have already been sold.
-- ----------------------------------------------------------------------------
SELECT t.boatClass      AS 'Class',
       t.boatSize       AS 'Size',
       COUNT(*)         AS 'Boats in stock'
FROM   Boat b
       JOIN BoatType t ON b.classSize = t.classSize
WHERE  b.saleDate IS NULL
GROUP  BY t.boatClass, t.boatSize
ORDER  BY COUNT(*) DESC;

-- ----------------------------------------------------------------------------
-- Q4c — Liu Tinghe (21909409)
-- Find the most and least common hire periods for reservations since 2018. (Worked independently by a second member; section 4 offers five questions for six members.)
-- ----------------------------------------------------------------------------
SELECT hirePeriod                        AS 'Hire Period Length',
       COUNT(*)                            AS 'Reservations since 2018'
FROM   Rental
WHERE  rentalDate >= '2018-01-01'
GROUP  BY hirePeriod
ORDER  BY COUNT(*) DESC;

-- ----------------------------------------------------------------------------
-- Q5a — Wu Haoze (21909413)
-- Return any rentals that have never been paid for, showing the reservation id, rental date, class and size, rental price, customer number and customer first and last names.
-- ----------------------------------------------------------------------------
SELECT r.rentalID                                AS 'Reservation ID',
       r.rentalDate                             AS 'Rental Date',
       t.boatClass || ' ' || t.boatSize         AS 'Class and Size',
       r.amountDue                              AS 'Rental Price',
       c.customerID                             AS 'Customer Number',
       c.customerFirstName                      AS 'First Name',
       c.customerLastName                       AS 'Last Name'
FROM   Rental r
       JOIN BoatType t ON r.classSize  = t.classSize
       JOIN Customer c ON r.customerID = c.customerID
WHERE  r.paid = 'N'
       AND r.boatID IS NOT NULL
ORDER  BY r.rentalID;

-- ----------------------------------------------------------------------------
-- Q5b — Xu Shenghan (21909408)
-- List the boat id, class, size and model of all boats that have never been rented out, each boat once, ordered by boat id.
-- ----------------------------------------------------------------------------
SELECT b.boatID        AS 'Boat ID',
       t.boatClass     AS 'Class',
       t.boatSize      AS 'Size',
       b.boatModel     AS 'Model'
FROM   Boat b
       JOIN BoatType t ON b.classSize = t.classSize
WHERE  b.boatID NOT IN (SELECT boatID FROM Rental WHERE boatID IS NOT NULL)
ORDER  BY b.boatID;

-- ----------------------------------------------------------------------------
-- Q5c — Mu Quanchao (21909403)
-- List the boat id, class, size, model and manufacturer name of all boats, each boat once, ordered by boat id.
-- ----------------------------------------------------------------------------
SELECT b.boatID                AS 'Boat ID',
       t.boatClass             AS 'Class',
       t.boatSize              AS 'Size',
       b.boatModel             AS 'Model',
       m.manufacturerName      AS 'Manufacturer'
FROM   Boat b
       JOIN BoatType t     ON b.classSize      = t.classSize
       JOIN Manufacturer m ON b.manufacturerID = m.manufacturerID
ORDER  BY b.boatID;

-- ----------------------------------------------------------------------------
-- Q5d — Hou Zongyu (21909458)
-- Ignoring the last service date, list the boat id, class, size and model of all boats that have never been maintained, each boat once.
-- ----------------------------------------------------------------------------
SELECT b.boatID        AS 'Boat ID',
       t.boatClass     AS 'Class',
       t.boatSize      AS 'Size',
       b.boatModel     AS 'Model'
FROM   Boat b
       JOIN BoatType t ON b.classSize = t.classSize
WHERE  b.boatID NOT IN (SELECT boatID FROM Maintenance)
ORDER  BY b.boatID;

-- ----------------------------------------------------------------------------
-- Q5e — Liu Bingyan (21909402)
-- Return the reservations for 20/10/2020 with the class and size, the reservation period, the customer id and the customer name, listed in class and size order.
-- ----------------------------------------------------------------------------
SELECT t.boatClass || ' ' || t.boatSize  AS 'Class and Size',
       r.hirePeriod                         AS 'Reservation Period',
       c.customerID                         AS 'Customer ID',
       c.customerFirstName || ' ' || c.customerLastName AS 'Customer Name'
FROM   Rental r
       JOIN BoatType t ON r.classSize  = t.classSize
       JOIN Customer c ON r.customerID = c.customerID
WHERE  r.rentalDate = '2020-10-20'
ORDER  BY t.boatClass, t.boatSize;

-- ----------------------------------------------------------------------------
-- Q5f — Liu Tinghe (21909409)
-- Find the boats that were never returned, omitting any reservations where the boat was never picked up, showing boat id, customer id, customer name and email, rental date and class and size.
-- ----------------------------------------------------------------------------
SELECT b.boatID                                       AS 'Boat ID',
       c.customerID                                    AS 'Customer ID',
       c.customerFirstName || ' ' || c.customerLastName AS 'Customer Name',
       c.customerEmail                                 AS 'Email Address',
       r.rentalDate                                    AS 'Rental Date',
       t.boatClass || ' ' || t.boatSize                AS 'Class and Size'
FROM   Rental r
       JOIN Boat     b ON r.boatID     = b.boatID
       JOIN Customer c ON r.customerID = c.customerID
       JOIN BoatType t ON r.classSize  = t.classSize
WHERE  r.boatID IS NOT NULL
       AND r.dateBack IS NULL;

-- ----------------------------------------------------------------------------
-- Q6a — Wu Haoze (21909413)
-- Find the boats that were never returned, omitting reservations where the boat was never picked up, showing boat id, customer id, customer name and email, rental date, class, size and model.
-- ----------------------------------------------------------------------------
SELECT b.boatID                                       AS 'Boat ID',
       c.customerID                                    AS 'Customer ID',
       c.customerFirstName || ' ' || c.customerLastName AS 'Customer Name',
       c.customerEmail                                 AS 'Email Address',
       r.rentalDate                                    AS 'Rental Date',
       t.boatClass                                     AS 'Class',
       t.boatSize                                      AS 'Size',
       b.boatModel                                     AS 'Model'
FROM   Rental r
       JOIN Boat     b ON r.boatID     = b.boatID
       JOIN Customer c ON r.customerID = c.customerID
       JOIN BoatType t ON r.classSize  = t.classSize
WHERE  r.boatID IS NOT NULL
       AND r.dateBack IS NULL;

-- ----------------------------------------------------------------------------
-- Q6b — Xu Shenghan (21909408)
-- Return the name and email address of anyone who has previously taken a boat out for longer than one day, together with the reservation id, customer first and last names, rental date, boat model, class, size and rental period.
-- ----------------------------------------------------------------------------
SELECT r.rentalID                                       AS 'Reservation ID',
       c.customerFirstName                                 AS 'First Name',
       c.customerLastName                                  AS 'Last Name',
       c.customerEmail                                     AS 'Email Address',
       r.rentalDate                                        AS 'Rental Date',
       b.boatModel                                         AS 'Model',
       t.boatClass                                         AS 'Class',
       t.boatSize                                          AS 'Size',
       r.hirePeriod                                        AS 'Rental Period'
FROM   Rental r
       JOIN Customer c ON r.customerID = c.customerID
       JOIN Boat     b ON r.boatID     = b.boatID
       JOIN BoatType t ON r.classSize  = t.classSize
WHERE  r.hirePeriod = '2D';

-- ----------------------------------------------------------------------------
-- Q6c — Mu Quanchao (21909403)
-- Show the class and size combinations that had the least and most maintenance from 2015 to 2020, excluding services, with the most at the top.
-- ----------------------------------------------------------------------------
SELECT t.boatClass      AS 'Class',
       t.boatSize       AS 'Size',
       COUNT(*)         AS 'Maintenance jobs 2015-2020'
FROM   Maintenance m
       JOIN Boat     b ON m.boatID    = b.boatID
       JOIN BoatType t ON b.classSize = t.classSize
WHERE  m.maintenanceType = 'Repair'
       AND m.actionDate BETWEEN '2015-01-01' AND '2020-12-31'
GROUP  BY t.boatClass, t.boatSize
ORDER  BY COUNT(*) DESC;

-- ----------------------------------------------------------------------------
-- Q6d — Hou Zongyu (21909458)
-- Return the number of maintenance jobs on all sailing boats since 2015, broken down by the size of the sailing boat.
-- ----------------------------------------------------------------------------
SELECT t.boatSize                AS 'Size of sailing boat',
       COUNT(*)                   AS 'Maintenance jobs since 2015'
FROM   Maintenance m
       JOIN Boat     b ON m.boatID    = b.boatID
       JOIN BoatType t ON b.classSize = t.classSize
WHERE  t.boatClass = 'Sailboat'
       AND m.actionDate >= '2015-01-01'
GROUP  BY t.boatSize;

-- ----------------------------------------------------------------------------
-- Q6e — Liu Bingyan (21909402)
-- Find all reservations for boat models containing “Blaster” where the customer's first name starts with T, returning the reservation id, customer's first and last names, telephone number and the boat model.
-- ----------------------------------------------------------------------------
SELECT r.rentalID                                       AS 'Reservation ID',
       c.customerFirstName                                 AS 'First Name',
       c.customerLastName                                  AS 'Last Name',
       c.customerTelephone                                 AS 'Telephone',
       b.boatModel                                         AS 'Model'
FROM   Rental r
       JOIN Customer c ON r.customerID = c.customerID
       JOIN Boat     b ON r.boatID     = b.boatID
WHERE  b.boatModel LIKE '%Blaster%'
       AND c.customerFirstName LIKE 'T%';

-- ----------------------------------------------------------------------------
-- Q6b — Liu Tinghe (21909409)
-- Return the name and email address of anyone who has taken a boat out for longer than one day. (Worked independently by a second member; section 6 offers five questions.)
-- ----------------------------------------------------------------------------
SELECT r.rentalID                                       AS 'Reservation ID',
       c.customerFirstName                                 AS 'First Name',
       c.customerLastName                                  AS 'Last Name',
       c.customerEmail                                     AS 'Email Address',
       r.rentalDate                                        AS 'Rental Date',
       b.boatModel                                         AS 'Model',
       t.boatClass                                         AS 'Class',
       t.boatSize                                          AS 'Size',
       r.hirePeriod                                        AS 'Rental Period'
FROM   Rental r
       JOIN Customer c ON r.customerID = c.customerID
       JOIN Boat     b ON r.boatID     = b.boatID
       JOIN BoatType t ON r.classSize  = t.classSize
WHERE  r.hirePeriod = '2D';

-- ----------------------------------------------------------------------------
-- Q7a — Wu Haoze (21909413)
-- Find the percentage of reservations that were not paid for, not including those not picked up, to two decimal places, listing the answer once.
-- ----------------------------------------------------------------------------
SELECT ROUND(100.0 * SUM(CASE WHEN paid = 'N' THEN 1 ELSE 0 END) / COUNT(*), 2)
       AS 'Percentage of picked-up reservations not paid for'
FROM   Rental
WHERE  boatID IS NOT NULL;

-- ----------------------------------------------------------------------------
-- Q7b — Xu Shenghan (21909408)
-- Find the percentage of reservations that were never picked up and so never converted into rentals, to two decimal places, listing the answer once.
-- ----------------------------------------------------------------------------
SELECT ROUND(100.0 * SUM(CASE WHEN boatID IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
       AS 'Percentage of reservations never picked up'
FROM   Rental;

-- ----------------------------------------------------------------------------
-- Q7c — Mu Quanchao (21909403)
-- Show the reservation id, customer id and rental dates for any customer with rentals from 20-25/10/2020 who has not paid for rentals before 2020, making sure reservations that were never picked up are excluded.
-- ----------------------------------------------------------------------------
SELECT r.rentalID     AS 'Reservation ID',
       r.customerID  AS 'Customer ID',
       r.rentalDate  AS 'Rental Date'
FROM   Rental r
WHERE  r.rentalDate BETWEEN '2020-10-20' AND '2020-10-25'
       AND r.boatID IS NOT NULL
       AND r.customerID IN (SELECT customerID
                            FROM   Rental
                            WHERE  paid = 'N'
                                   AND boatID IS NOT NULL
                                   AND rentalDate < '2020-01-01')
ORDER  BY r.customerID;

-- ----------------------------------------------------------------------------
-- Q7d — Hou Zongyu (21909458)
-- List the boat id, class, size and model of all boats that have not been serviced since 2018, each boat once, working from the maintenance records rather than the last service date.
-- ----------------------------------------------------------------------------
SELECT b.boatID        AS 'Boat ID',
       t.boatClass     AS 'Class',
       t.boatSize      AS 'Size',
       b.boatModel     AS 'Model'
FROM   Boat b
       JOIN BoatType t ON b.classSize = t.classSize
WHERE  b.boatID NOT IN (SELECT boatID
                        FROM   Maintenance
                        WHERE  maintenanceType = 'Service'
                               AND actionDate >= '2018-01-01')
ORDER  BY b.boatID;

-- ----------------------------------------------------------------------------
-- Q7e — Liu Bingyan (21909402)
-- Return the reservation id, customer id, customer first and last names, telephone number and rental dates for reservations from 20-25/10/2020 belonging to customers who, before that period, failed to return a boat, excluding reservations never picked up.
-- ----------------------------------------------------------------------------
SELECT r.rentalID                                       AS 'Reservation ID',
       c.customerID                                        AS 'Customer ID',
       c.customerFirstName                                 AS 'First Name',
       c.customerLastName                                  AS 'Last Name',
       c.customerTelephone                                 AS 'Telephone',
       r.rentalDate                                        AS 'Rental Date'
FROM   Rental r
       JOIN Customer c ON r.customerID = c.customerID
WHERE  r.rentalDate BETWEEN '2020-10-20' AND '2020-10-25'
       AND r.boatID IS NOT NULL
       AND r.customerID IN (SELECT customerID
                            FROM   Rental
                            WHERE  dateBack IS NULL
                                   AND boatID IS NOT NULL
                                   AND rentalDate < '2020-10-20');

-- ----------------------------------------------------------------------------
-- Q7g — Liu Tinghe (21909409)
-- Show how many large sailboats are still available on 20/10/2020: in stock, not reserved and not under maintenance.
-- ----------------------------------------------------------------------------
SELECT (SELECT COUNT(*)
        FROM   Boat b
               JOIN BoatType t ON b.classSize = t.classSize
        WHERE  t.boatClass = 'Sailboat'
               AND t.boatSize  = 'Large'
               AND b.saleDate IS NULL)
     - (SELECT COUNT(*)
        FROM   Rental
        WHERE  rentalDate = '2020-10-20'
               AND classSize = 'Lrg_SBoat')
     - (SELECT COUNT(*)
        FROM   Maintenance m
               JOIN Boat     b ON m.boatID    = b.boatID
               JOIN BoatType t ON b.classSize = t.classSize
        WHERE  m.actionDate = '2020-10-20'
               AND t.boatClass = 'Sailboat'
               AND t.boatSize  = 'Large')
       AS 'Large sailboats available on 20/10/2020';

-- ============================================================================
--  End of script.
-- ============================================================================
