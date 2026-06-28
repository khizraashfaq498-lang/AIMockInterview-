CREATE DATABASE AIMockInterviewSystem;
GO
USE  AIMockInterviewSystem;
CREATE TABLE Users (
    Id           INT IDENTITY(1,1) PRIMARY KEY,
    FullName     NVARCHAR(100) NOT NULL,
    Email        NVARCHAR(150) NOT NULL UNIQUE,
    PasswordHash NVARCHAR(255) NOT NULL,
    CreatedAt    DATETIME DEFAULT GETDATE()
);

CREATE TABLE Attempts (
    Id          INT IDENTITY(1,1) PRIMARY KEY,
    UserId      INT NOT NULL FOREIGN KEY REFERENCES Users(Id) ON DELETE CASCADE,
    Role        NVARCHAR(100) NOT NULL,
    Difficulty  NVARCHAR(20) NOT NULL,
    Module      NVARCHAR(50) NOT NULL,
    IsCompleted BIT DEFAULT 0,
    StartTime   DATETIME DEFAULT GETDATE(),
    CreatedAt   DATETIME DEFAULT GETDATE()
);

CREATE TABLE Questions (
    Id            INT IDENTITY(1,1) PRIMARY KEY,
    AttemptId     INT NOT NULL FOREIGN KEY REFERENCES Attempts(Id) ON DELETE CASCADE,
    QuestionText  NVARCHAR(MAX) NOT NULL,
    QuestionOrder INT NOT NULL,
    CreatedAt     DATETIME DEFAULT GETDATE()
);

CREATE TABLE Answers (
    Id          INT IDENTITY(1,1) PRIMARY KEY,
    QuestionId  INT NOT NULL FOREIGN KEY REFERENCES Questions(Id) ON DELETE CASCADE,
    AnswerText  NVARCHAR(MAX),
    AnswerType  NVARCHAR(10) NOT NULL,
    CreatedAt   DATETIME DEFAULT GETDATE()
);

CREATE TABLE Scores (
    Id         INT IDENTITY(1,1) PRIMARY KEY,
    AnswerId   INT NOT NULL FOREIGN KEY REFERENCES Answers(Id) ON DELETE CASCADE,
    ScoreValue INT NOT NULL,
    CreatedAt  DATETIME DEFAULT GETDATE()
);

CREATE TABLE Feedback (
    Id            INT IDENTITY(1,1) PRIMARY KEY,
    AnswerId      INT NOT NULL FOREIGN KEY REFERENCES Answers(Id) ON DELETE CASCADE,
    FeedbackText  NVARCHAR(MAX),
    MissingPoints NVARCHAR(MAX),
    CreatedAt     DATETIME DEFAULT GETDATE()
);

CREATE TABLE Results (
    Id          INT IDENTITY(1,1) PRIMARY KEY,
    AttemptId   INT NOT NULL FOREIGN KEY REFERENCES Attempts(Id) ON DELETE CASCADE,
    TotalScore  INT NOT NULL,
    Percentage  INT NOT NULL,
    StrongAreas NVARCHAR(MAX),
    WeakAreas   NVARCHAR(MAX),
    Suggestions NVARCHAR(MAX),
    CreatedAt   DATETIME DEFAULT GETDATE()
);

CREATE TABLE Badges (
    Id          INT IDENTITY(1,1) PRIMARY KEY,
    UserId      INT NOT NULL FOREIGN KEY REFERENCES Users(Id) ON DELETE CASCADE,
    BadgeName   NVARCHAR(100) NOT NULL,
    Description NVARCHAR(255),
    CreatedAt   DATETIME DEFAULT GETDATE()
);

CREATE TABLE Streaks (
    Id               INT IDENTITY(1,1) PRIMARY KEY,
    UserId           INT NOT NULL FOREIGN KEY REFERENCES Users(Id) ON DELETE CASCADE,
    CurrentStreak    INT DEFAULT 0,
    LastPracticeDate DATETIME,
    CreatedAt        DATETIME DEFAULT GETDATE()
);

CREATE TABLE Progress (
    Id                  INT IDENTITY(1,1) PRIMARY KEY,
    UserId              INT NOT NULL FOREIGN KEY REFERENCES Users(Id) ON DELETE CASCADE,
    Module              NVARCHAR(50) NOT NULL,
    AverageScore        FLOAT DEFAULT 0,
    TotalAttempts       INT DEFAULT 0,
    ReadinessPercentage FLOAT DEFAULT 0,
    CreatedAt           DATETIME DEFAULT GETDATE()
);

CREATE TABLE VoiceLogs (
    Id         INT IDENTITY(1,1) PRIMARY KEY,
    AnswerId   INT NOT NULL FOREIGN KEY REFERENCES Answers(Id) ON DELETE CASCADE,
    Transcript NVARCHAR(MAX),
    CreatedAt  DATETIME DEFAULT GETDATE()
);
select* from users;
select * from attempts;
select * from VoiceLogs;
select* from progress;
USE AIMockInterviewSystem;

CREATE TABLE ResumeAnalysis (
    Id              INT IDENTITY(1,1) PRIMARY KEY,
    UserId          INT NOT NULL FOREIGN KEY REFERENCES Users(Id) ON DELETE CASCADE,
    ResumeText      NVARCHAR(MAX),
    JobDescription  NVARCHAR(MAX),
    Role            NVARCHAR(100),
    MatchScore      INT,
    MatchedKeywords NVARCHAR(MAX),
    MissingKeywords NVARCHAR(MAX),
    Suggestions     NVARCHAR(MAX),
    CreatedAt       DATETIME DEFAULT GETDATE()
);
CREATE TABLE StudyPlans (
    Id INT IDENTITY(1,1) PRIMARY KEY,

    UserId INT NOT NULL,
    CONSTRAINT FK_StudyPlans_Users
        FOREIGN KEY (UserId)
        REFERENCES Users(Id)
        ON DELETE CASCADE,

    Role NVARCHAR(100) NOT NULL,
    Topics NVARCHAR(MAX) NOT NULL,
    DurationDays INT NOT NULL,

    PlanJson NVARCHAR(MAX) NOT NULL,

    CreatedAt DATETIME DEFAULT GETDATE()
);


USE AIMockInterviewSystem;
GO
---------------------------------------------------
-- 🔷 VIEWS
---------------------------------------------------

CREATE VIEW vw_UserPerformance AS
SELECT 
    u.Id AS UserId,
    u.FullName,
    COUNT(a.Id) AS TotalAttempts,
    ISNULL(AVG(r.Percentage), 0) AS AvgScore,
    ISNULL(p.ReadinessPercentage, 0) AS Readiness
FROM Users u
LEFT JOIN Attempts a ON u.Id = a.UserId
LEFT JOIN Results r ON a.Id = r.AttemptId
LEFT JOIN Progress p ON u.Id = p.UserId
GROUP BY u.Id, u.FullName, p.ReadinessPercentage;
GO


CREATE VIEW vw_StudyPlanSummary AS
SELECT 
    sp.Id,
    sp.UserId,
    u.FullName,
    sp.Role,
    sp.DurationDays,
    sp.CreatedAt
FROM StudyPlans sp
JOIN Users u ON u.Id = sp.UserId;
GO


---------------------------------------------------
-- 🔷 FUNCTIONS
---------------------------------------------------

CREATE FUNCTION fn_GetUserAvgScore (@UserId INT)
RETURNS FLOAT
AS
BEGIN
    DECLARE @avg FLOAT;

    SELECT @avg = ISNULL(AVG(r.Percentage), 0)
    FROM Results r
    JOIN Attempts a ON r.AttemptId = a.Id
    WHERE a.UserId = @UserId;

    RETURN @avg;
END;
GO


CREATE FUNCTION fn_GetTotalAttempts (@UserId INT)
RETURNS INT
AS
BEGIN
    DECLARE @count INT;

    SELECT @count = COUNT(*)
    FROM Attempts
    WHERE UserId = @UserId;

    RETURN @count;
END;
GO


---------------------------------------------------
-- 🔷 STORED PROCEDURES
---------------------------------------------------

CREATE PROCEDURE sp_SaveResult
    @AttemptId INT,
    @TotalScore INT,
    @Percentage INT,
    @StrongAreas NVARCHAR(MAX),
    @WeakAreas NVARCHAR(MAX),
    @Suggestions NVARCHAR(MAX)
AS
BEGIN
    INSERT INTO Results
    (AttemptId, TotalScore, Percentage, StrongAreas, WeakAreas, Suggestions, CreatedAt)
    VALUES
    (@AttemptId, @TotalScore, @Percentage, @StrongAreas, @WeakAreas, @Suggestions, GETDATE());
END;
GO

EXEC sp_SaveResult 
    @AttemptId = 1,
    @TotalScore = 10,
    @Percentage = 80,
    @StrongAreas = 'test',
    @WeakAreas = 'test',
    @Suggestions = 'test';


CREATE PROCEDURE sp_GetUserDashboard
    @UserId INT
AS
BEGIN
    SELECT 
        u.FullName,
        dbo.fn_GetUserAvgScore(@UserId) AS AvgScore,
        dbo.fn_GetTotalAttempts(@UserId) AS TotalAttempts,
        p.ReadinessPercentage
    FROM Users u
    LEFT JOIN Progress p ON u.Id = p.UserId
    WHERE u.Id = @UserId;
END;
GO


CREATE PROCEDURE sp_CompleteAttempt
    @AttemptId INT,
    @TotalScore INT,
    @Percentage INT,
    @StrongAreas NVARCHAR(MAX),
    @WeakAreas NVARCHAR(MAX),
    @Suggestions NVARCHAR(MAX)
AS
BEGIN
    BEGIN TRANSACTION;

    BEGIN TRY

        INSERT INTO Results
        VALUES (@AttemptId, @TotalScore, @Percentage, @StrongAreas, @WeakAreas, @Suggestions, GETDATE());

        UPDATE Attempts
        SET IsCompleted = 1
        WHERE Id = @AttemptId;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
    END CATCH
END;
GO


---------------------------------------------------
-- 🔷 TRIGGERS
---------------------------------------------------

CREATE TRIGGER trg_UpdateProgress
ON Results
AFTER INSERT
AS
BEGIN
    DECLARE @UserId INT;

    SELECT @UserId = a.UserId
    FROM inserted i
    JOIN Attempts a ON i.AttemptId = a.Id;

    UPDATE Progress
    SET 
        TotalAttempts = TotalAttempts + 1,
        AverageScore = (
            SELECT AVG(CAST(r.Percentage AS FLOAT))
            FROM Results r
            JOIN Attempts a ON r.AttemptId = a.Id
            WHERE a.UserId = @UserId
        )
    WHERE UserId = @UserId;
END;
GO


INSERT INTO Streaks (UserId, CurrentStreak, LastPracticeDate)
SELECT Id, 0, NULL FROM Users;

CREATE TRIGGER trg_UpdateStreak
ON Attempts
AFTER INSERT
AS
BEGIN
    DECLARE @UserId INT;

    SELECT @UserId = UserId FROM inserted;

    UPDATE Streaks
    SET 
        CurrentStreak = CurrentStreak + 1,
        LastPracticeDate = GETDATE()
    WHERE UserId = @UserId;
END;
GO

CREATE TRIGGER trg_AwardBadges
ON Results
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @UserId INT;
    DECLARE @AttemptId INT;
    DECLARE @Attempts INT;
    DECLARE @Avg FLOAT;

    -- Get inserted attempt
    SELECT TOP 1 @AttemptId = AttemptId FROM inserted;

    -- Get user
    SELECT @UserId = UserId 
    FROM Attempts 
    WHERE Id = @AttemptId;

    -- Total attempts
    SELECT @Attempts = COUNT(*) 
    FROM Attempts 
    WHERE UserId = @UserId;

    -- Average score
    SELECT @Avg = ISNULL(AVG(CAST(Percentage AS FLOAT)), 0)
    FROM Results r
    JOIN Attempts a ON r.AttemptId = a.Id
    WHERE a.UserId = @UserId;

    -- LIMIT
    IF @Attempts > 10
        RETURN;

    -- BADGES (SAFE INSERTS)

    IF @Attempts = 1
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM Badges WHERE UserId=@UserId AND BadgeName='First Interview')
        INSERT INTO Badges (UserId, BadgeName, Description)
        VALUES (@UserId, 'First Interview', 'Completed first attempt');
    END

    IF @Attempts = 2
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM Badges WHERE UserId=@UserId AND BadgeName='Quick Starter')
        INSERT INTO Badges (UserId, BadgeName, Description)
        VALUES (@UserId, 'Quick Starter', '2 attempts completed');
    END

    IF @Attempts = 5
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM Badges WHERE UserId=@UserId AND BadgeName='5 Days Streak')
        INSERT INTO Badges (UserId, BadgeName, Description)
        VALUES (@UserId, '5 Days Streak', 'Consistency achieved');
    END

    IF @Attempts = 6 AND @Avg >= 60
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM Badges WHERE UserId=@UserId AND BadgeName='Good Communicator')
        INSERT INTO Badges (UserId, BadgeName, Description)
        VALUES (@UserId, 'Good Communicator', 'Good communication skills');
    END

    IF @Attempts = 7 AND @Avg >= 65
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM Badges WHERE UserId=@UserId AND BadgeName='HR Champion')
        INSERT INTO Badges (UserId, BadgeName, Description)
        VALUES (@UserId, 'HR Champion', 'Strong HR performance');
    END

    IF @Attempts = 8 AND @Avg >= 70
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM Badges WHERE UserId=@UserId AND BadgeName='Pitch Perfect')
        INSERT INTO Badges (UserId, BadgeName, Description)
        VALUES (@UserId, 'Pitch Perfect', 'Excellent pitch skills');
    END

    IF @Attempts = 9 AND @Avg >= 75
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM Badges WHERE UserId=@UserId AND BadgeName='Scenario Master')
        INSERT INTO Badges (UserId, BadgeName, Description)
        VALUES (@UserId, 'Scenario Master', 'Strong scenario handling');
    END

    IF @Attempts = 10 AND @Avg >= 80
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM Badges WHERE UserId=@UserId AND BadgeName='Top 10')
        INSERT INTO Badges (UserId, BadgeName, Description)
        VALUES (@UserId, 'Top 10', 'Elite performance');
    END
END;
GO
GO
---------------------------------------------------
-- 🔷 INDEXES
---------------------------------------------------

CREATE INDEX IX_Attempts_UserId ON Attempts(UserId);
GO

CREATE INDEX IX_Results_AttemptId ON Results(AttemptId);
GO

CREATE INDEX IX_StudyPlans_UserId ON StudyPlans(UserId);
GO

CREATE INDEX IX_Answers_QuestionId ON Answers(QuestionId);
GO


---------------------------------------------------
-- 🔷 TRANSACTION EXAMPLE (SAFE RESULT INSERT)
---------------------------------------------------

CREATE PROCEDURE sp_InsertResultTransaction
    @AttemptId INT,
    @TotalScore INT,
    @Percentage INT
AS
BEGIN
    BEGIN TRANSACTION;

    BEGIN TRY

        INSERT INTO Results (AttemptId, TotalScore, Percentage, CreatedAt)
        VALUES (@AttemptId, @TotalScore, @Percentage, GETDATE());

        UPDATE Attempts
        SET IsCompleted = 1
        WHERE Id = @AttemptId;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
    END CATCH
END;
GO



USE AIMockInterviewSystem;



SELECT * FROM Users;
SELECT * FROM Attempts;
SELECT * FROM Questions;
SELECT * FROM Answers;
SELECT * FROM Scores;
SELECT * FROM Feedback;
SELECT * FROM Results;
SELECT * FROM Progress;
SELECT * FROM Streaks;
SELECT * FROM ResumeAnalysis;
SELECT * FROM StudyPlans;
select * from badges;