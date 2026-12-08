-- ООО «Обувь» — модуль 1, SQL Server 2022.
-- Источник: import.7z (4 Excel-файла). Скрипт не удаляет существующие данные.
-- Заказ 7: исходная дата 30.02.2025 некорректна; OrderDate = NULL до уточнения.
-- В заказах указаны ФИО сотрудников; ссылки сохранены по однозначному совпадению ФИО.
-- Пароли из учебного набора сохранены для демонстрационной авторизации.
-- В реальной системе необходимы соль и стойкое хеширование паролей.
-- Photo хранит имя файла из архива; изображения нужно разместить в ресурсах приложения.
-- Исправление: новая база Alsh_Andrey, без удаления старой базы и файлов.
-- Один пакет T-SQL, обычный режим SSMS. При ошибке выполнение прекращается.
USE [master];
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    IF DB_ID(N'Alsh_Andrey') IS NOT NULL
        THROW 50004, N'База Alsh_Andrey уже существует. Она не была изменена.', 1;

    EXEC sys.sp_executesql N'CREATE DATABASE [Alsh_Andrey];';

    IF DB_ID(N'Alsh_Andrey') IS NULL
        THROW 50005, N'База Alsh_Andrey не создана. Импорт отменен.', 1;

    DECLARE @Setup NVARCHAR(MAX) = N'
USE [Alsh_Andrey];
IF DB_NAME() <> N''Alsh_Andrey''
    THROW 50003, N''Неверная база данных. Выполнение остановлено.'', 1;
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM sys.tables WHERE schema_id = SCHEMA_ID(N''dbo'') AND name IN (N''Roles'', N''Users'', N''Categories'', N''Manufacturers'', N''Suppliers'', N''Units'', N''Products'', N''PickupPoints'', N''OrderStatuses'', N''Orders'', N''OrderItems''))
        THROW 50001, N''Таблицы уже существуют. Используйте пустую базу данных.'', 1;

    CREATE TABLE dbo.[Roles] (
        [RoleID] INT IDENTITY(1,1) NOT NULL,
        [RoleName] NVARCHAR(60) NOT NULL,
        CONSTRAINT [PK_Roles] PRIMARY KEY ([RoleID]),
        CONSTRAINT [UQ_Roles_RoleName] UNIQUE ([RoleName])
    );

    CREATE TABLE dbo.[Users] (
        [UserID] INT IDENTITY(1,1) NOT NULL,
        [RoleID] INT NOT NULL,
        [FullName] NVARCHAR(150) NOT NULL,
        [Login] NVARCHAR(150) NOT NULL,
        [Password] NVARCHAR(100) NOT NULL,
        CONSTRAINT [PK_Users] PRIMARY KEY ([UserID]),
        CONSTRAINT [UQ_Users_Login] UNIQUE ([Login]),
        CONSTRAINT [FK_Users_Roles] FOREIGN KEY ([RoleID]) REFERENCES dbo.[Roles] ([RoleID])
    );

    CREATE TABLE dbo.[Categories] (
        [CategoryID] INT IDENTITY(1,1) NOT NULL,
        [CategoryName] NVARCHAR(100) NOT NULL,
        CONSTRAINT [PK_Categories] PRIMARY KEY ([CategoryID]),
        CONSTRAINT [UQ_Categories_CategoryName] UNIQUE ([CategoryName])
    );

    CREATE TABLE dbo.[Manufacturers] (
        [ManufacturerID] INT IDENTITY(1,1) NOT NULL,
        [ManufacturerName] NVARCHAR(100) NOT NULL,
        CONSTRAINT [PK_Manufacturers] PRIMARY KEY ([ManufacturerID]),
        CONSTRAINT [UQ_Manufacturers_ManufacturerName] UNIQUE ([ManufacturerName])
    );

    CREATE TABLE dbo.[Suppliers] (
        [SupplierID] INT IDENTITY(1,1) NOT NULL,
        [SupplierName] NVARCHAR(100) NOT NULL,
        CONSTRAINT [PK_Suppliers] PRIMARY KEY ([SupplierID]),
        CONSTRAINT [UQ_Suppliers_SupplierName] UNIQUE ([SupplierName])
    );

    CREATE TABLE dbo.[Units] (
        [UnitID] INT IDENTITY(1,1) NOT NULL,
        [UnitName] NVARCHAR(20) NOT NULL,
        CONSTRAINT [PK_Units] PRIMARY KEY ([UnitID]),
        CONSTRAINT [UQ_Units_UnitName] UNIQUE ([UnitName])
    );

    CREATE TABLE dbo.[Products] (
        [ProductID] INT IDENTITY(1,1) NOT NULL,
        [Article] NVARCHAR(20) NOT NULL,
        [ProductName] NVARCHAR(100) NOT NULL,
        [UnitID] INT NOT NULL,
        [Price] DECIMAL(12,2) NOT NULL,
        [SupplierID] INT NOT NULL,
        [ManufacturerID] INT NOT NULL,
        [CategoryID] INT NOT NULL,
        [Discount] DECIMAL(5,2) NOT NULL,
        [StockQuantity] INT NOT NULL,
        [Description] NVARCHAR(1000) NOT NULL,
        [Photo] NVARCHAR(255) NULL,
        CONSTRAINT [PK_Products] PRIMARY KEY ([Article]),
        CONSTRAINT [FK_Products_Units] FOREIGN KEY ([UnitID]) REFERENCES dbo.[Units] ([UnitID]),
        CONSTRAINT [FK_Products_Suppliers] FOREIGN KEY ([SupplierID]) REFERENCES dbo.[Suppliers] ([SupplierID]),
        CONSTRAINT [FK_Products_Manufacturers] FOREIGN KEY ([ManufacturerID]) REFERENCES dbo.[Manufacturers] ([ManufacturerID]),
        CONSTRAINT [FK_Products_Categories] FOREIGN KEY ([CategoryID]) REFERENCES dbo.[Categories] ([CategoryID]),
        CONSTRAINT [CK_Products_1] CHECK (Price >= 0),
        CONSTRAINT [CK_Products_2] CHECK (Discount BETWEEN 0 AND 100),
        CONSTRAINT [CK_Products_3] CHECK (StockQuantity >= 0)
    );

    CREATE TABLE dbo.[PickupPoints] (
        [PickupPointID] INT IDENTITY(1,1) NOT NULL,
        [Address] NVARCHAR(250) NOT NULL,
        CONSTRAINT [PK_PickupPoints] PRIMARY KEY ([PickupPointID])
    );

    CREATE TABLE dbo.[OrderStatuses] (
        [StatusID] INT IDENTITY(1,1) NOT NULL,
        [StatusName] NVARCHAR(60) NOT NULL,
        CONSTRAINT [PK_OrderStatuses] PRIMARY KEY ([StatusID]),
        CONSTRAINT [UQ_OrderStatuses_StatusName] UNIQUE ([StatusName])
    );

    CREATE TABLE dbo.[Orders] (
        [OrderID] INT IDENTITY(1,1) NOT NULL,
        [OrderDate] DATE NULL,
        [DeliveryDate] DATE NOT NULL,
        [PickupPointID] INT NOT NULL,
        [UserID] INT NOT NULL,
        [PickupCode] INT NOT NULL,
        [StatusID] INT NOT NULL,
        CONSTRAINT [PK_Orders] PRIMARY KEY ([OrderID]),
        CONSTRAINT [FK_Orders_PickupPoints] FOREIGN KEY ([PickupPointID]) REFERENCES dbo.[PickupPoints] ([PickupPointID]),
        CONSTRAINT [FK_Orders_Users] FOREIGN KEY ([UserID]) REFERENCES dbo.[Users] ([UserID]),
        CONSTRAINT [FK_Orders_OrderStatuses] FOREIGN KEY ([StatusID]) REFERENCES dbo.[OrderStatuses] ([StatusID]),
        CONSTRAINT [CK_Orders_1] CHECK (PickupCode > 0),
        CONSTRAINT [CK_Orders_2] CHECK (OrderDate IS NULL OR DeliveryDate >= OrderDate)
    );

    CREATE TABLE dbo.[OrderItems] (
        [OrderID] INT NOT NULL,
        [Article] NVARCHAR(20) NOT NULL,
        [Quantity] INT NOT NULL,
        CONSTRAINT [PK_OrderItems] PRIMARY KEY ([OrderID], [Article]),
        CONSTRAINT [FK_OrderItems_Orders] FOREIGN KEY ([OrderID]) REFERENCES dbo.[Orders] ([OrderID]) ON DELETE CASCADE,
        CONSTRAINT [FK_OrderItems_Products] FOREIGN KEY ([Article]) REFERENCES dbo.[Products] ([Article]),
        CONSTRAINT [CK_OrderItems_1] CHECK (Quantity > 0)
    );

    -- Roles: 3 записей
    SET IDENTITY_INSERT dbo.[Roles] ON;
    INSERT INTO dbo.[Roles] ([RoleID], [RoleName]) VALUES
        (1, N''Администратор''),
        (2, N''Менеджер''),
        (3, N''Авторизированный клиент'');
    SET IDENTITY_INSERT dbo.[Roles] OFF;

    -- Users: 10 записей
    SET IDENTITY_INSERT dbo.[Users] ON;
    INSERT INTO dbo.[Users] ([UserID], [RoleID], [FullName], [Login], [Password]) VALUES
        (1, 1, N''Никифорова Весения Николаевна'', N''94d5ous@gmail.com'', N''uzWC67''),
        (2, 1, N''Сазонов Руслан Германович'', N''uth4iz@mail.com'', N''2L6KZG''),
        (3, 1, N''Одинцов Серафим Артёмович'', N''yzls62@outlook.com'', N''JlFRCZ''),
        (4, 2, N''Степанов Михаил Артёмович'', N''1diph5e@tutanota.com'', N''8ntwUp''),
        (5, 2, N''Ворсин Петр Евгеньевич'', N''tjde7c@yahoo.com'', N''YOyhfR''),
        (6, 2, N''Старикова Елена Павловна'', N''wpmrc3do@tutanota.com'', N''RSbvHv''),
        (7, 3, N''Михайлюк Анна Вячеславовна'', N''5d4zbu@tutanota.com'', N''rwVDh9''),
        (8, 3, N''Ситдикова Елена Анатольевна'', N''ptec8ym@yahoo.com'', N''LdNyos''),
        (9, 3, N''Ворсин Петр Евгеньевич'', N''1qz4kw@mail.com'', N''gynQMT''),
        (10, 3, N''Старикова Елена Павловна'', N''4np6se@mail.com'', N''AtnDjr'');
    SET IDENTITY_INSERT dbo.[Users] OFF;

    -- Categories: 2 записей
    SET IDENTITY_INSERT dbo.[Categories] ON;
    INSERT INTO dbo.[Categories] ([CategoryID], [CategoryName]) VALUES
        (1, N''Женская обувь''),
        (2, N''Мужская обувь'');
    SET IDENTITY_INSERT dbo.[Categories] OFF;

    -- Manufacturers: 6 записей
    SET IDENTITY_INSERT dbo.[Manufacturers] ON;
    INSERT INTO dbo.[Manufacturers] ([ManufacturerID], [ManufacturerName]) VALUES
        (1, N''Kari''),
        (2, N''Marco Tozzi''),
        (3, N''Рос''),
        (4, N''Rieker''),
        (5, N''Alessio Nesca''),
        (6, N''CROSBY'');
    SET IDENTITY_INSERT dbo.[Manufacturers] OFF;

    -- Suppliers: 2 записей
    SET IDENTITY_INSERT dbo.[Suppliers] ON;
    INSERT INTO dbo.[Suppliers] ([SupplierID], [SupplierName]) VALUES
        (1, N''Kari''),
        (2, N''Обувь для вас'');
    SET IDENTITY_INSERT dbo.[Suppliers] OFF;

    -- Units: 1 записей
    SET IDENTITY_INSERT dbo.[Units] ON;
    INSERT INTO dbo.[Units] ([UnitID], [UnitName]) VALUES
        (1, N''шт.'');
    SET IDENTITY_INSERT dbo.[Units] OFF;

    -- Products: 30 записей
    INSERT INTO dbo.[Products] ([Article], [ProductName], [UnitID], [Price], [SupplierID], [ManufacturerID], [CategoryID], [Discount], [StockQuantity], [Description], [Photo]) VALUES
        (N''А112Т4'', N''Ботинки'', 1, 4990, 1, 1, 1, 3, 6, N''Женские Ботинки демисезонные kari'', N''1.jpg''),
        (N''F635R4'', N''Ботинки'', 1, 3244, 2, 2, 1, 2, 13, N''Ботинки Marco Tozzi женские демисезонные, размер 39, цвет бежевый'', N''2.jpg''),
        (N''H782T5'', N''Туфли'', 1, 4499, 1, 1, 2, 4, 5, N''Туфли kari мужские классика MYZ21AW-450A, размер 43, цвет: черный'', N''3.jpg''),
        (N''G783F5'', N''Ботинки'', 1, 5900, 1, 3, 2, 2, 8, N''Мужские ботинки Рос-Обувь кожаные с натуральным мехом'', N''4.jpg''),
        (N''J384T6'', N''Ботинки'', 1, 3800, 2, 4, 2, 2, 16, N''B3430/14 Полуботинки мужские Rieker'', N''5.jpg''),
        (N''D572U8'', N''Кроссовки'', 1, 4100, 2, 3, 2, 3, 6, N''129615-4 Кроссовки мужские'', N''6.jpg''),
        (N''F572H7'', N''Туфли'', 1, 2700, 1, 2, 1, 2, 14, N''Туфли Marco Tozzi женские летние, размер 39, цвет черный'', N''7.jpg''),
        (N''D329H3'', N''Полуботинки'', 1, 1890, 2, 5, 1, 4, 4, N''Полуботинки Alessio Nesca женские 3-30797-47, размер 37, цвет: бордовый'', N''8.jpg''),
        (N''B320R5'', N''Туфли'', 1, 4300, 1, 4, 1, 2, 6, N''Туфли Rieker женские демисезонные, размер 41, цвет коричневый'', N''9.jpg''),
        (N''G432E4'', N''Туфли'', 1, 2800, 1, 1, 1, 3, 15, N''Туфли kari женские TR-YR-413017, размер 37, цвет: черный'', N''10.jpg''),
        (N''S213E3'', N''Полуботинки'', 1, 2156, 2, 6, 2, 3, 6, N''407700/01-01 Полуботинки мужские CROSBY'', NULL),
        (N''E482R4'', N''Полуботинки'', 1, 1800, 1, 1, 1, 2, 14, N''Полуботинки kari женские MYZ20S-149, размер 41, цвет: черный'', NULL),
        (N''S634B5'', N''Кеды'', 1, 5500, 2, 6, 2, 3, 0, N''Кеды Caprice мужские демисезонные, размер 42, цвет черный'', NULL),
        (N''K345R4'', N''Полуботинки'', 1, 2100, 2, 6, 2, 2, 3, N''407700/01-02 Полуботинки мужские CROSBY'', NULL),
        (N''O754F4'', N''Туфли'', 1, 5400, 2, 4, 1, 4, 18, N''Туфли женские демисезонные Rieker артикул 55073-68/37'', NULL),
        (N''G531F4'', N''Ботинки'', 1, 6600, 1, 1, 1, 12, 9, N''Ботинки женские зимние ROMER арт. 893167-01 Черный'', NULL),
        (N''J542F5'', N''Тапочки'', 1, 500, 1, 1, 2, 13, 0, N''Тапочки мужские Арт.70701-55-67син р.41'', NULL),
        (N''B431R5'', N''Ботинки'', 1, 2700, 2, 4, 2, 2, 5, N''Мужские кожаные ботинки/мужские ботинки'', NULL),
        (N''P764G4'', N''Туфли'', 1, 6800, 1, 6, 1, 15, 15, N''Туфли женские, ARGO, размер 38'', NULL),
        (N''C436G5'', N''Ботинки'', 1, 10200, 1, 5, 1, 15, 9, N''Ботинки женские, ARGO, размер 40'', NULL),
        (N''F427R5'', N''Ботинки'', 1, 11800, 2, 4, 1, 15, 11, N''Ботинки на молнии с декоративной пряжкой FRAU'', NULL),
        (N''N457T5'', N''Полуботинки'', 1, 4600, 1, 6, 1, 3, 13, N''Полуботинки Ботинки черные зимние, мех'', NULL),
        (N''D364R4'', N''Туфли'', 1, 12400, 1, 1, 1, 16, 5, N''Туфли Luiza Belly женские Kate-lazo черные из натуральной замши'', NULL),
        (N''S326R5'', N''Тапочки'', 1, 9900, 2, 6, 2, 17, 15, N''Мужские кожаные тапочки "Профиль С.Дали" '', NULL),
        (N''L754R4'', N''Полуботинки'', 1, 1700, 1, 1, 1, 2, 7, N''Полуботинки kari женские WB2020SS-26, размер 38, цвет: черный'', NULL),
        (N''M542T5'', N''Кроссовки'', 1, 2800, 2, 4, 2, 18, 3, N''Кроссовки мужские TOFA'', NULL),
        (N''D268G5'', N''Туфли'', 1, 4399, 2, 4, 1, 3, 12, N''Туфли Rieker женские демисезонные, размер 36, цвет коричневый'', NULL),
        (N''T324F5'', N''Сапоги'', 1, 4699, 1, 6, 1, 2, 5, N''Сапоги замша Цвет: синий'', NULL),
        (N''K358H6'', N''Тапочки'', 1, 599, 1, 4, 2, 20, 2, N''Тапочки мужские син р.41'', NULL),
        (N''H535R5'', N''Ботинки'', 1, 2300, 2, 4, 1, 2, 7, N''Женские Ботинки демисезонные'', NULL);

    -- PickupPoints: 36 записей
    SET IDENTITY_INSERT dbo.[PickupPoints] ON;
    INSERT INTO dbo.[PickupPoints] ([PickupPointID], [Address]) VALUES
        (1, N''420151, г. Лесной, ул. Вишневая, 32''),
        (2, N''125061, г. Лесной, ул. Подгорная, 8''),
        (3, N''630370, г. Лесной, ул. Шоссейная, 24''),
        (4, N''400562, г. Лесной, ул. Зеленая, 32''),
        (5, N''614510, г. Лесной, ул. Маяковского, 47''),
        (6, N''410542, г. Лесной, ул. Светлая, 46''),
        (7, N''620839, г. Лесной, ул. Цветочная, 8''),
        (8, N''443890, г. Лесной, ул. Коммунистическая, 1''),
        (9, N''603379, г. Лесной, ул. Спортивная, 46''),
        (10, N''603721, г. Лесной, ул. Гоголя, 41''),
        (11, N''410172, г. Лесной, ул. Северная, 13''),
        (12, N''614611, г. Лесной, ул. Молодежная, 50''),
        (13, N''454311, г.Лесной, ул. Новая, 19''),
        (14, N''660007, г.Лесной, ул. Октябрьская, 19''),
        (15, N''603036, г. Лесной, ул. Садовая, 4''),
        (16, N''394060, г.Лесной, ул. Фрунзе, 43''),
        (17, N''410661, г. Лесной, ул. Школьная, 50''),
        (18, N''625590, г. Лесной, ул. Коммунистическая, 20''),
        (19, N''625683, г. Лесной, ул. 8 Марта''),
        (20, N''450983, г.Лесной, ул. Комсомольская, 26''),
        (21, N''394782, г. Лесной, ул. Чехова, 3''),
        (22, N''603002, г. Лесной, ул. Дзержинского, 28''),
        (23, N''450558, г. Лесной, ул. Набережная, 30''),
        (24, N''344288, г. Лесной, ул. Чехова, 1''),
        (25, N''614164, г.Лесной,  ул. Степная, 30''),
        (26, N''394242, г. Лесной, ул. Коммунистическая, 43''),
        (27, N''660540, г. Лесной, ул. Солнечная, 25''),
        (28, N''125837, г. Лесной, ул. Шоссейная, 40''),
        (29, N''125703, г. Лесной, ул. Партизанская, 49''),
        (30, N''625283, г. Лесной, ул. Победы, 46''),
        (31, N''614753, г. Лесной, ул. Полевая, 35''),
        (32, N''426030, г. Лесной, ул. Маяковского, 44''),
        (33, N''450375, г. Лесной ул. Клубная, 44''),
        (34, N''625560, г. Лесной, ул. Некрасова, 12''),
        (35, N''630201, г. Лесной, ул. Комсомольская, 17''),
        (36, N''190949, г. Лесной, ул. Мичурина, 26'');
    SET IDENTITY_INSERT dbo.[PickupPoints] OFF;

    -- OrderStatuses: 2 записей
    SET IDENTITY_INSERT dbo.[OrderStatuses] ON;
    INSERT INTO dbo.[OrderStatuses] ([StatusID], [StatusName]) VALUES
        (1, N''Завершен''),
        (2, N''Новый'');
    SET IDENTITY_INSERT dbo.[OrderStatuses] OFF;

    -- Orders: 10 записей
    SET IDENTITY_INSERT dbo.[Orders] ON;
    INSERT INTO dbo.[Orders] ([OrderID], [OrderDate], [DeliveryDate], [PickupPointID], [UserID], [PickupCode], [StatusID]) VALUES
        (1, ''20250227'', ''20250420'', 1, 4, 901, 1),
        (2, ''20220928'', ''20250421'', 11, 1, 902, 1),
        (3, ''20250321'', ''20250422'', 2, 2, 903, 1),
        (4, ''20250220'', ''20250423'', 11, 3, 904, 1),
        (5, ''20250317'', ''20250424'', 2, 4, 905, 1),
        (6, ''20250301'', ''20250425'', 15, 1, 906, 1),
        (7, NULL, ''20250426'', 3, 2, 907, 1) /* исходная дата: 30.02.2025 */,
        (8, ''20250331'', ''20250427'', 19, 3, 908, 2),
        (9, ''20250402'', ''20250428'', 5, 4, 909, 2),
        (10, ''20250403'', ''20250429'', 19, 4, 910, 2);
    SET IDENTITY_INSERT dbo.[Orders] OFF;

    -- OrderItems: 20 записей
    INSERT INTO dbo.[OrderItems] ([OrderID], [Article], [Quantity]) VALUES
        (1, N''А112Т4'', 2),
        (1, N''F635R4'', 2),
        (2, N''H782T5'', 1),
        (2, N''G783F5'', 1),
        (3, N''J384T6'', 10),
        (3, N''D572U8'', 10),
        (4, N''F572H7'', 5),
        (4, N''D329H3'', 4),
        (5, N''А112Т4'', 2),
        (5, N''F635R4'', 2),
        (6, N''H782T5'', 1),
        (6, N''G783F5'', 1),
        (7, N''J384T6'', 10),
        (7, N''D572U8'', 10),
        (8, N''F572H7'', 5),
        (8, N''D329H3'', 4),
        (9, N''B320R5'', 5),
        (9, N''G432E4'', 1),
        (10, N''S213E3'', 5),
        (10, N''E482R4'', 5);

    CREATE INDEX [IX_Users_RoleID] ON dbo.[Users] ([RoleID]);
    CREATE INDEX [IX_Products_UnitID] ON dbo.[Products] ([UnitID]);
    CREATE INDEX [IX_Products_SupplierID] ON dbo.[Products] ([SupplierID]);
    CREATE INDEX [IX_Products_ManufacturerID] ON dbo.[Products] ([ManufacturerID]);
    CREATE INDEX [IX_Products_CategoryID] ON dbo.[Products] ([CategoryID]);
    CREATE INDEX [IX_Orders_PickupPointID] ON dbo.[Orders] ([PickupPointID]);
    CREATE INDEX [IX_Orders_UserID] ON dbo.[Orders] ([UserID]);
    CREATE INDEX [IX_Orders_StatusID] ON dbo.[Orders] ([StatusID]);
    CREATE INDEX [IX_OrderItems_Article] ON dbo.[OrderItems] ([Article]);

    IF (SELECT COUNT(*) FROM dbo.[Roles]) <> 3 THROW 50002, N''Ошибка количества записей: Roles.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[Users]) <> 10 THROW 50002, N''Ошибка количества записей: Users.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[Categories]) <> 2 THROW 50002, N''Ошибка количества записей: Categories.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[Manufacturers]) <> 6 THROW 50002, N''Ошибка количества записей: Manufacturers.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[Suppliers]) <> 2 THROW 50002, N''Ошибка количества записей: Suppliers.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[Units]) <> 1 THROW 50002, N''Ошибка количества записей: Units.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[Products]) <> 30 THROW 50002, N''Ошибка количества записей: Products.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[PickupPoints]) <> 36 THROW 50002, N''Ошибка количества записей: PickupPoints.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[OrderStatuses]) <> 2 THROW 50002, N''Ошибка количества записей: OrderStatuses.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[Orders]) <> 10 THROW 50002, N''Ошибка количества записей: Orders.'', 1;
    IF (SELECT COUNT(*) FROM dbo.[OrderItems]) <> 20 THROW 50002, N''Ошибка количества записей: OrderItems.'', 1;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
-- Контроль импортированных данных.

SELECT N''Roles'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[Roles]
UNION ALL
SELECT N''Users'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[Users]
UNION ALL
SELECT N''Categories'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[Categories]
UNION ALL
SELECT N''Manufacturers'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[Manufacturers]
UNION ALL
SELECT N''Suppliers'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[Suppliers]
UNION ALL
SELECT N''Units'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[Units]
UNION ALL
SELECT N''Products'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[Products]
UNION ALL
SELECT N''PickupPoints'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[PickupPoints]
UNION ALL
SELECT N''OrderStatuses'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[OrderStatuses]
UNION ALL
SELECT N''Orders'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[Orders]
UNION ALL
SELECT N''OrderItems'' AS [TableName], COUNT(*) AS [RowCount] FROM dbo.[OrderItems];
';
    EXEC sys.sp_executesql @Setup;
    PRINT N'Готово: база Alsh_Andrey создана, импортировано 122 записи.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
