USE [Alsh_Andrey];
GO
IF COL_LENGTH('dbo.Products', 'ProductID') IS NULL
BEGIN
    ALTER TABLE dbo.Products ADD ProductID INT IDENTITY(1,1) NOT NULL;
END;
GO
IF COLUMNPROPERTY(OBJECT_ID('dbo.Products'), 'ProductID', 'IsIdentity') <> 1
    THROW 50001, N'ProductID уже существует, но не является IDENTITY. Не меняйте данные автоматически. Требуется отдельная миграция.', 1;
GO
