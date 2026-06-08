-- ============================================================
--  ONLINE COURSE MANAGEMENT SYSTEM
--  Course: CS160 Database Systems | NUTECH
--  Instructor: Ms. Saima Yasmeen
-- ============================================================

CREATE DATABASE OnlineCourseDB;
GO
USE OnlineCourseDB;
GO

-- ============================================================
-- TASK 2: DDL - TABLE CREATION WITH CONSTRAINTS
-- ============================================================

-- -----------------------------------------------
-- SUPERTYPE: Person (Generalization/Specialization)
-- -----------------------------------------------
CREATE TABLE Person (
    person_id   INT          PRIMARY KEY,
    full_name   VARCHAR(100) NOT NULL,
    email       VARCHAR(100) NOT NULL UNIQUE,
    phone       VARCHAR(20)  NOT NULL,
    dob         DATE         NOT NULL,
    gender      CHAR(1)      NOT NULL CHECK (gender IN ('M','F','O')),
    person_type VARCHAR(20)  NOT NULL CHECK (person_type IN ('Student','Instructor'))
);

-- -----------------------------------------------
-- SUBTYPE: Student (Specialization of Person)
-- -----------------------------------------------
CREATE TABLE Student (
    person_id       INT         PRIMARY KEY,
    enrollment_year INT         NOT NULL CHECK (enrollment_year >= 2000),
    gpa             DECIMAL(3,2)         CHECK (gpa BETWEEN 0.00 AND 4.00),
    FOREIGN KEY (person_id) REFERENCES Person(person_id)
        ON DELETE CASCADE
);

-- -----------------------------------------------
-- SUBTYPE: Instructor (Specialization of Person)
-- -----------------------------------------------
CREATE TABLE Instructor (
    person_id   INT          PRIMARY KEY,
    bio         VARCHAR(500),
    hire_date   DATE         NOT NULL,
    salary      DECIMAL(10,2) NOT NULL CHECK (salary > 0),
    FOREIGN KEY (person_id) REFERENCES Person(person_id)
        ON DELETE CASCADE
);

-- -----------------------------------------------
-- Category (independent entity)
-- -----------------------------------------------
CREATE TABLE Category (
    category_id   INT          PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description   VARCHAR(300)
);

-- -----------------------------------------------
-- Course
-- -----------------------------------------------
CREATE TABLE Course (
    course_id    INT          PRIMARY KEY,
    course_name  VARCHAR(150) NOT NULL,
    category_id  INT          NOT NULL,
    person_id    INT,                          -- Instructor FK
    credits      INT          NOT NULL CHECK (credits BETWEEN 1 AND 6),
    price        DECIMAL(8,2) NOT NULL CHECK (price >= 0),
    level        VARCHAR(20)  NOT NULL CHECK (level IN ('Beginner','Intermediate','Advanced')),
    is_active    BIT          NOT NULL DEFAULT 1,
    FOREIGN KEY (category_id) REFERENCES Category(category_id),
    FOREIGN KEY (person_id)   REFERENCES Instructor(person_id)
        ON DELETE SET NULL
);

-- -----------------------------------------------
-- Enrollment (Associative/Weak Entity)
-- -----------------------------------------------
CREATE TABLE Enrollment (
    enrollment_id   INT          PRIMARY KEY,
    person_id       INT          NOT NULL,     -- Student FK
    course_id       INT          NOT NULL,
    enroll_date     DATE         NOT NULL,
    completion_date DATE,
    grade           VARCHAR(5)   CHECK (grade IN ('A+','A','B+','B','C+','C','D','F')),
    status          VARCHAR(20)  NOT NULL DEFAULT 'Active'
                                 CHECK (status IN ('Active','Completed','Dropped')),
    CONSTRAINT UQ_Student_Course UNIQUE (person_id, course_id),
    FOREIGN KEY (person_id)  REFERENCES Student(person_id)
        ON DELETE CASCADE,
    FOREIGN KEY (course_id)  REFERENCES Course(course_id)
        ON DELETE CASCADE
);

-- -----------------------------------------------
-- Payment (Weak Entity — depends on Enrollment)
-- -----------------------------------------------
CREATE TABLE Payment (
    payment_id     INT           PRIMARY KEY,
    enrollment_id  INT           NOT NULL,
    amount         DECIMAL(8,2)  NOT NULL CHECK (amount > 0),
    payment_date   DATE          NOT NULL,
    payment_method VARCHAR(30)   NOT NULL CHECK (payment_method IN ('Credit Card','Bank Transfer','PayPal','Cash')),
    payment_status VARCHAR(20)   NOT NULL DEFAULT 'Pending'
                                  CHECK (payment_status IN ('Pending','Completed','Refunded')),
    FOREIGN KEY (enrollment_id) REFERENCES Enrollment(enrollment_id)
        ON DELETE CASCADE
);

-- -----------------------------------------------
-- Quiz (belongs to Course)
-- -----------------------------------------------
CREATE TABLE Quiz (
    quiz_id     INT          PRIMARY KEY,
    course_id   INT          NOT NULL,
    title       VARCHAR(150) NOT NULL,
    total_marks INT          NOT NULL CHECK (total_marks > 0),
    quiz_date   DATE         NOT NULL,
    FOREIGN KEY (course_id) REFERENCES Course(course_id)
        ON DELETE CASCADE
);

-- -----------------------------------------------
-- QuizAttempt (Associative Entity)
-- -----------------------------------------------
CREATE TABLE QuizAttempt (
    attempt_id    INT          PRIMARY KEY,
    quiz_id       INT          NOT NULL,
    person_id     INT          NOT NULL,       -- Student FK
    marks_scored  INT          NOT NULL CHECK (marks_scored >= 0),
    attempt_date  DATE         NOT NULL,
    FOREIGN KEY (quiz_id)   REFERENCES Quiz(quiz_id)   ON DELETE CASCADE,
    FOREIGN KEY (person_id) REFERENCES Student(person_id)
);

-- -----------------------------------------------
-- Audit Table (for Trigger)
-- -----------------------------------------------
CREATE TABLE Enrollment_Audit (
    audit_id      INT      IDENTITY(1,1) PRIMARY KEY,
    enrollment_id INT,
    person_id     INT,
    course_id     INT,
    action_type   VARCHAR(10)  NOT NULL,   -- 'INSERT' or 'DELETE'
    action_date   DATETIME     NOT NULL DEFAULT GETDATE()
);
GO

-- ============================================================
-- TASK 4: SAMPLE DATA — 15–20 ROWS PER TABLE
-- ============================================================

-- Person (20 rows: 12 students + 8 instructors)
INSERT INTO Person VALUES
(1,  'Ali Khan',        'ali.khan@gmail.com',       '0300-1111111', '2002-03-15', 'M', 'Student'),
(2,  'Sara Ahmed',      'sara.ahmed@gmail.com',      '0301-2222222', '2003-07-22', 'F', 'Student'),
(3,  'Usman Ali',       'usman.ali@gmail.com',       '0302-3333333', '2002-11-05', 'M', 'Student'),
(4,  'Hina Shah',       'hina.shah@gmail.com',       '0303-4444444', '2003-01-18', 'F', 'Student'),
(5,  'Ahmed Raza',      'ahmed.raza@gmail.com',      '0304-5555555', '2002-06-30', 'M', 'Student'),
(6,  'Fatima Noor',     'fatima.noor@gmail.com',     '0305-6666666', '2003-09-14', 'F', 'Student'),
(7,  'Bilal Hussain',   'bilal.hussain@gmail.com',   '0306-7777777', '2002-04-25', 'M', 'Student'),
(8,  'Ayesha Malik',    'ayesha.malik@gmail.com',    '0307-8888888', '2003-12-02', 'F', 'Student'),
(9,  'Zain Ali',        'zain.ali@gmail.com',         '0308-9999999', '2002-08-19', 'M', 'Student'),
(10, 'Sana Khan',       'sana.khan@gmail.com',        '0309-1010101', '2003-05-07', 'F', 'Student'),
(11, 'Hassan Mirza',    'hassan.mirza@gmail.com',     '0310-1111222', '2002-02-28', 'M', 'Student'),
(12, 'Mariam Tariq',    'mariam.tariq@gmail.com',     '0311-2222333', '2003-10-11', 'F', 'Student'),
(13, 'Danish Iqbal',    'danish.iqbal@gmail.com',     '0312-3333444', '2002-07-17', 'M', 'Student'),
(14, 'Noor Fatima',     'noor.fatima@gmail.com',      '0313-4444555', '2003-03-23', 'F', 'Student'),
(15, 'Laiba Noor',      'laiba.noor@gmail.com',       '0314-5555666', '2002-12-09', 'F', 'Student'),
(16, 'Dr. Smith',       'smith@edu.com',              '0320-1000001', '1975-04-10', 'M', 'Instructor'),
(17, 'Ms. Johnson',     'johnson@edu.com',            '0320-1000002', '1980-08-15', 'F', 'Instructor'),
(18, 'Mr. Khan',        'mrkhan@edu.com',             '0320-1000003', '1978-11-20', 'M', 'Instructor'),
(19, 'Ms. Sara Baig',   'sara.baig@edu.com',          '0320-1000004', '1985-06-05', 'F', 'Instructor'),
(20, 'Mr. Bilal Asad',  'bilal.asad@edu.com',         '0320-1000005', '1982-01-30', 'M', 'Instructor'),
(21, 'Ms. Alina Rauf',  'alina.rauf@edu.com',         '0320-1000006', '1987-09-12', 'F', 'Instructor'),
(22, 'Dr. Ahmed Faraz', 'ahmed.faraz@edu.com',        '0320-1000007', '1973-03-18', 'M', 'Instructor'),
(23, 'Ms. Saba Iqbal',  'saba.iqbal@edu.com',         '0320-1000008', '1983-07-22', 'F', 'Instructor');

-- Student subtypes
INSERT INTO Student VALUES
(1,  2022, 3.80),
(2,  2022, 3.50),
(3,  2023, 3.90),
(4,  2023, 3.70),
(5,  2022, 3.20),
(6,  2023, 3.60),
(7,  2022, 3.40),
(8,  2023, 3.85),
(9,  2022, 3.10),
(10, 2023, 3.75),
(11, 2022, 3.55),
(12, 2023, 3.95),
(13, 2022, 3.30),
(14, 2023, 3.65),
(15, 2022, 3.45);

-- Instructor subtypes
INSERT INTO Instructor VALUES
(16, 'Expert in C++ and Systems Programming',      '2015-01-10', 120000.00),
(17, 'Python and Data Analysis specialist',        '2016-03-22', 115000.00),
(18, 'Java and OOP enthusiast',                    '2014-07-05', 118000.00),
(19, 'Graphic Design and UI/UX expert',            '2017-09-15', 110000.00),
(20, 'Video Production and Editing professional',  '2018-02-28', 105000.00),
(21, 'UI/UX Design and Figma specialist',          '2019-06-10', 108000.00),
(22, 'Machine Learning and AI researcher',         '2013-11-20', 135000.00),
(23, 'Web Development and Cloud architect',        '2016-04-14', 125000.00);

-- Category
INSERT INTO Category VALUES
(1, 'Programming',       'Courses covering various programming languages and paradigms'),
(2, 'Design',            'Creative design courses including UI/UX and graphic design'),
(3, 'Data Science',      'Data analysis, machine learning, and AI courses'),
(4, 'Web Development',   'Frontend, backend, and full-stack web development'),
(5, 'Cybersecurity',     'Network security and ethical hacking courses'),
(6, 'Multimedia',        'Video editing, animation, and production courses');

-- Course (12 courses)
INSERT INTO Course VALUES
(201, 'C++ Programming',      1, 16, 3, 4500.00, 'Beginner',      1),
(202, 'Python Programming',   1, 17, 4, 5000.00, 'Intermediate',  1),
(203, 'Java Programming',     1, 18, 4, 5000.00, 'Intermediate',  1),
(204, 'Database Basics',      1, 18, 3, 4000.00, 'Beginner',      1),
(205, 'Graphic Designing',    2, 19, 2, 3500.00, 'Beginner',      1),
(206, 'Video Editing',        6, 20, 2, 3000.00, 'Beginner',      1),
(207, 'UI/UX Design',         2, 21, 3, 4500.00, 'Intermediate',  1),
(208, 'Machine Learning',     3, 22, 4, 7000.00, 'Advanced',      1),
(209, 'Web Development',      4, 23, 3, 5500.00, 'Intermediate',  1),
(210, 'Cyber Security',       5, 16, 4, 6000.00, 'Advanced',      1),
(211, 'Data Science',         3, 22, 4, 6500.00, 'Advanced',      1),
(212, '3D Animation',         6, 20, 3, 5000.00, 'Intermediate',  1);

-- Enrollment (20 rows)
INSERT INTO Enrollment VALUES
(1,  1,  201, '2026-01-05', NULL,         'A',  'Completed'),
(2,  2,  202, '2026-01-06', NULL,         'B+', 'Completed'),
(3,  3,  203, '2026-01-07', NULL,         'A',  'Completed'),
(4,  4,  204, '2026-01-08', NULL,         'A',  'Completed'),
(5,  5,  205, '2026-01-09', NULL,         'B',  'Completed'),
(6,  6,  206, '2026-01-10', NULL,         'A',  'Completed'),
(7,  7,  207, '2026-01-11', NULL,         'B+', 'Completed'),
(8,  8,  208, '2026-01-12', NULL,         'A',  'Active'),
(9,  9,  209, '2026-01-13', NULL,         'B',  'Active'),
(10, 10, 210, '2026-01-14', NULL,         'A',  'Active'),
(11, 11, 211, '2026-01-15', NULL,         'A',  'Active'),
(12, 12, 212, '2026-01-16', NULL,         'B+', 'Active'),
(13, 13, 201, '2026-02-01', NULL,         'B',  'Active'),
(14, 14, 202, '2026-02-02', NULL,         'A',  'Active'),
(15, 15, 203, '2026-02-03', NULL,         'B+', 'Active'),
(16, 1,  208, '2026-02-05', NULL,         'A',  'Active'),
(17, 2,  210, '2026-02-06', NULL,         'B',  'Active'),
(18, 3,  211, '2026-02-07', NULL,         'A',  'Active'),
(19, 4,  209, '2026-02-08', NULL,         'B+', 'Active'),
(20, 5,  212, '2026-02-09', NULL,         'C+', 'Active');

-- Payment (20 rows — one per enrollment)
INSERT INTO Payment VALUES
(1,  1,  4500.00, '2026-01-05', 'Credit Card',    'Completed'),
(2,  2,  5000.00, '2026-01-06', 'Bank Transfer',  'Completed'),
(3,  3,  5000.00, '2026-01-07', 'PayPal',         'Completed'),
(4,  4,  4000.00, '2026-01-08', 'Credit Card',    'Completed'),
(5,  5,  3500.00, '2026-01-09', 'Cash',           'Completed'),
(6,  6,  3000.00, '2026-01-10', 'Bank Transfer',  'Completed'),
(7,  7,  4500.00, '2026-01-11', 'PayPal',         'Completed'),
(8,  8,  7000.00, '2026-01-12', 'Credit Card',    'Completed'),
(9,  9,  5500.00, '2026-01-13', 'Bank Transfer',  'Completed'),
(10, 10, 6000.00, '2026-01-14', 'Credit Card',    'Completed'),
(11, 11, 6500.00, '2026-01-15', 'PayPal',         'Completed'),
(12, 12, 5000.00, '2026-01-16', 'Cash',           'Completed'),
(13, 13, 4500.00, '2026-02-01', 'Credit Card',    'Completed'),
(14, 14, 5000.00, '2026-02-02', 'Bank Transfer',  'Completed'),
(15, 15, 5000.00, '2026-02-03', 'PayPal',         'Completed'),
(16, 16, 7000.00, '2026-02-05', 'Credit Card',    'Completed'),
(17, 17, 6000.00, '2026-02-06', 'Bank Transfer',  'Pending'),
(18, 18, 6500.00, '2026-02-07', 'Credit Card',    'Completed'),
(19, 19, 5500.00, '2026-02-08', 'PayPal',         'Pending'),
(20, 20, 5000.00, '2026-02-09', 'Cash',           'Completed');

-- Quiz (15 rows)
INSERT INTO Quiz VALUES
(1,  201, 'C++ Basics Quiz',         20, '2026-02-10'),
(2,  201, 'Pointers & Memory Quiz',  25, '2026-03-10'),
(3,  202, 'Python Fundamentals',     20, '2026-02-12'),
(4,  202, 'OOP in Python',           30, '2026-03-12'),
(5,  203, 'Java Basics',             20, '2026-02-14'),
(6,  204, 'SQL Queries Quiz',        25, '2026-02-15'),
(7,  205, 'Color Theory Quiz',       15, '2026-02-16'),
(8,  207, 'Wireframing Quiz',        20, '2026-02-18'),
(9,  208, 'ML Algorithms Quiz',      30, '2026-02-20'),
(10, 209, 'HTML & CSS Quiz',         20, '2026-02-22'),
(11, 210, 'Network Security Quiz',   25, '2026-02-24'),
(12, 211, 'Data Analysis Quiz',      30, '2026-02-26'),
(13, 212, '3D Modelling Quiz',       20, '2026-02-28'),
(14, 206, 'Video Cuts & Transitions',15, '2026-03-01'),
(15, 208, 'Neural Networks Quiz',    35, '2026-03-15');

-- QuizAttempt (20 rows)
INSERT INTO QuizAttempt VALUES
(1,  1,  1,  18, '2026-02-10'),
(2,  2,  1,  22, '2026-03-10'),
(3,  3,  2,  17, '2026-02-12'),
(4,  4,  2,  28, '2026-03-12'),
(5,  5,  3,  19, '2026-02-14'),
(6,  6,  4,  23, '2026-02-15'),
(7,  7,  5,  13, '2026-02-16'),
(8,  8,  8,  19, '2026-02-18'),
(9,  9,  9,  27, '2026-02-20'),
(10, 10, 9,  21, '2026-02-22'),
(11, 11, 10, 24, '2026-02-24'),
(12, 12, 11, 17, '2026-02-26'),
(13, 13, 12, 28, '2026-02-28'),
(14, 14, 13, 14, '2026-03-01'),
(15, 15, 14, 32, '2026-03-15'),
(16, 1,  1,  20, '2026-02-11'),
(17, 3,  1,  16, '2026-02-10'),
(18, 6,  2,  24, '2026-03-11'),
(19, 8,  9,  25, '2026-02-21'),
(20, 11, 9,  29, '2026-02-20');
GO

-- ============================================================
-- TASK 3A: MULTI-TABLE JOINS (3+ tables)
-- ============================================================

-- Join 1: Full enrollment report (Student + Enrollment + Course + Instructor + Category)
SELECT
    P.full_name          AS student_name,
    P.email              AS student_email,
    C.course_name,
    Cat.category_name,
    PI.full_name         AS instructor_name,
    E.enroll_date,
    E.grade,
    E.status
FROM Enrollment E
JOIN Student  S   ON E.person_id    = S.person_id
JOIN Person   P   ON S.person_id    = P.person_id
JOIN Course   C   ON E.course_id    = C.course_id
JOIN Category Cat ON C.category_id  = Cat.category_id
JOIN Instructor I  ON C.person_id   = I.person_id
JOIN Person   PI  ON I.person_id    = PI.person_id;

-- Join 2: Payment details with student and course info (4 tables)
SELECT
    P.full_name     AS student_name,
    C.course_name,
    Pay.amount,
    Pay.payment_date,
    Pay.payment_method,
    Pay.payment_status
FROM Payment Pay
JOIN Enrollment E ON Pay.enrollment_id = E.enrollment_id
JOIN Student S    ON E.person_id       = S.person_id
JOIN Person P     ON S.person_id       = P.person_id
JOIN Course C     ON E.course_id       = C.course_id;

-- Join 3: Quiz attempt results with student, quiz, and course (4 tables)
SELECT
    P.full_name          AS student_name,
    C.course_name,
    Q.title              AS quiz_title,
    Q.total_marks,
    QA.marks_scored,
    QA.attempt_date,
    CAST(QA.marks_scored * 100.0 / Q.total_marks AS DECIMAL(5,2)) AS percentage
FROM QuizAttempt QA
JOIN Quiz    Q  ON QA.quiz_id   = Q.quiz_id
JOIN Course  C  ON Q.course_id  = C.course_id
JOIN Student S  ON QA.person_id = S.person_id
JOIN Person  P  ON S.person_id  = P.person_id;

-- ============================================================
-- TASK 3B: AGGREGATION WITH GROUP BY AND HAVING
-- ============================================================

-- Agg 1: Total revenue per course, only courses earning > 10,000
SELECT
    C.course_name,
    COUNT(E.enrollment_id)  AS total_enrollments,
    SUM(Pay.amount)         AS total_revenue,
    AVG(Pay.amount)         AS avg_payment,
    MIN(Pay.amount)         AS min_payment,
    MAX(Pay.amount)         AS max_payment
FROM Course C
JOIN Enrollment E ON C.course_id      = E.course_id
JOIN Payment  Pay ON E.enrollment_id  = Pay.enrollment_id
WHERE Pay.payment_status = 'Completed'
GROUP BY C.course_name
HAVING SUM(Pay.amount) > 10000
ORDER BY total_revenue DESC;

-- Agg 2: Average GPA of students per enrollment year, only years with avg GPA >= 3.5
SELECT
    S.enrollment_year,
    COUNT(S.person_id)      AS student_count,
    AVG(S.gpa)              AS avg_gpa,
    MAX(S.gpa)              AS highest_gpa,
    MIN(S.gpa)              AS lowest_gpa
FROM Student S
GROUP BY S.enrollment_year
HAVING AVG(S.gpa) >= 3.5
ORDER BY avg_gpa DESC;

-- Agg 3: Number of courses per category and average course price
SELECT
    Cat.category_name,
    COUNT(C.course_id)   AS course_count,
    AVG(C.price)         AS avg_price,
    SUM(C.credits)       AS total_credits
FROM Category Cat
JOIN Course C ON Cat.category_id = C.category_id
GROUP BY Cat.category_name
HAVING COUNT(C.course_id) >= 1
ORDER BY course_count DESC;

-- ============================================================
-- TASK 3C: NESTED SUBQUERIES
-- ============================================================

-- Subquery 1 (IN): Students who scored grade 'A' in ANY course
SELECT full_name, email
FROM Person
WHERE person_id IN (
    SELECT person_id
    FROM Enrollment
    WHERE grade = 'A'
);

-- Subquery 2 (EXISTS correlated): Courses that have at least one completed payment
SELECT course_name, price, level
FROM Course C
WHERE EXISTS (
    SELECT 1
    FROM Enrollment E
    JOIN Payment P ON E.enrollment_id = P.enrollment_id
    WHERE E.course_id = C.course_id
      AND P.payment_status = 'Completed'
);

-- Subquery 3 (ANY): Students whose GPA is higher than ANY instructor's salary / 40000
-- (demonstrates ANY with a scalar comparison)
SELECT full_name
FROM Person P
JOIN Student S ON P.person_id = S.person_id
WHERE S.gpa > ANY (
    SELECT salary / 40000.0
    FROM Instructor
);

-- Subquery 4 (correlated EXISTS): Instructors who have taught more than 1 course
SELECT PI.full_name AS instructor_name, I.hire_date
FROM Instructor I
JOIN Person PI ON I.person_id = PI.person_id
WHERE EXISTS (
    SELECT 1
    FROM Course C1
    WHERE C1.person_id = I.person_id
    HAVING COUNT(*) >= 1
);

-- Subquery 5 (nested IN): Students enrolled in Advanced-level courses
SELECT full_name
FROM Person
WHERE person_id IN (
    SELECT person_id
    FROM Enrollment
    WHERE course_id IN (
        SELECT course_id
        FROM Course
        WHERE level = 'Advanced'
    )
);

-- ============================================================
-- TASK 3D: VIEWS
-- ============================================================

-- View 1: Full student enrollment dashboard
CREATE VIEW vw_StudentEnrollmentDashboard AS
SELECT
    P.person_id,
    P.full_name          AS student_name,
    P.email,
    S.enrollment_year,
    S.gpa,
    C.course_name,
    Cat.category_name,
    PI.full_name         AS instructor_name,
    E.enroll_date,
    E.grade,
    E.status             AS enrollment_status
FROM Enrollment E
JOIN Student  S   ON E.person_id   = S.person_id
JOIN Person   P   ON S.person_id   = P.person_id
JOIN Course   C   ON E.course_id   = C.course_id
JOIN Category Cat ON C.category_id = Cat.category_id
JOIN Instructor I  ON C.person_id  = I.person_id
JOIN Person   PI  ON I.person_id   = PI.person_id;
GO

SELECT * FROM vw_StudentEnrollmentDashboard;
GO

-- View 2: Revenue and performance summary per course
CREATE VIEW vw_CourseRevenueSummary AS
SELECT
    C.course_id,
    C.course_name,
    C.level,
    C.price             AS listed_price,
    Cat.category_name,
    COUNT(E.enrollment_id)                                      AS total_enrollments,
    SUM(Pay.amount)                                             AS total_revenue,
    AVG(CAST(CASE E.grade
        WHEN 'A+'THEN 4.0 WHEN 'A' THEN 4.0
        WHEN 'B+'THEN 3.5 WHEN 'B' THEN 3.0
        WHEN 'C+'THEN 2.5 WHEN 'C' THEN 2.0
        WHEN 'D' THEN 1.0 WHEN 'F' THEN 0.0
        ELSE NULL END AS FLOAT))                                AS avg_grade_points
FROM Course C
JOIN Category   Cat ON C.category_id   = Cat.category_id
JOIN Enrollment E   ON C.course_id     = E.course_id
JOIN Payment  Pay   ON E.enrollment_id = Pay.enrollment_id
GROUP BY C.course_id, C.course_name, C.level, C.price, Cat.category_name;
GO

SELECT * FROM vw_CourseRevenueSummary;
GO

-- ============================================================
-- TASK 3E: TRIGGERS
-- ============================================================

-- Trigger 1: Log every INSERT on Enrollment into audit table
CREATE TRIGGER trg_Enrollment_Insert
ON Enrollment
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Enrollment_Audit (enrollment_id, person_id, course_id, action_type, action_date)
    SELECT enrollment_id, person_id, course_id, 'INSERT', GETDATE()
    FROM inserted;
END;
GO

-- Trigger 2: Log every DELETE on Enrollment into audit table
CREATE TRIGGER trg_Enrollment_Delete
ON Enrollment
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Enrollment_Audit (enrollment_id, person_id, course_id, action_type, action_date)
    SELECT enrollment_id, person_id, course_id, 'DELETE', GETDATE()
    FROM deleted;
END;
GO

-- Trigger 3: Auto-update student GPA when a new grade is assigned in Enrollment
CREATE TRIGGER trg_Update_Student_GPA
ON Enrollment
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Recalculate GPA for any student whose grade changed
    UPDATE Student
    SET gpa = (
        SELECT AVG(CAST(CASE E.grade
            WHEN 'A+'THEN 4.0 WHEN 'A' THEN 4.0
            WHEN 'B+'THEN 3.5 WHEN 'B' THEN 3.0
            WHEN 'C+'THEN 2.5 WHEN 'C' THEN 2.0
            WHEN 'D' THEN 1.0 WHEN 'F' THEN 0.0
            ELSE NULL END AS FLOAT))
        FROM Enrollment E
        WHERE E.person_id = Student.person_id
          AND E.grade IS NOT NULL
    )
    WHERE person_id IN (SELECT person_id FROM inserted);
END;
GO

-- ============================================================
-- VERIFICATION SELECTS
-- ============================================================
SELECT * FROM Person;
SELECT * FROM Student;
SELECT * FROM Instructor;
SELECT * FROM Category;
SELECT * FROM Course;
SELECT * FROM Enrollment;
SELECT * FROM Payment;
SELECT * FROM Quiz;
SELECT * FROM QuizAttempt;
SELECT * FROM Enrollment_Audit;
