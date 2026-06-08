import sqlite3
import os
from flask import Flask, render_template, request, redirect, url_for, flash

app = Flask(__name__)
app.secret_key = 'nutech-ocms-secret'

DB_PATH = os.path.join(os.path.dirname(__file__), 'ocms.db')

# ── DB connection ─────────────────────────────────────────────────────────────
def get_conn():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn

# ── DB init (create tables + seed data if fresh) ─────────────────────────────
def init_db():
    conn = get_conn()
    cur  = conn.cursor()
    cur.executescript("""
        CREATE TABLE IF NOT EXISTS Person (
            person_id   INTEGER PRIMARY KEY,
            full_name   TEXT    NOT NULL,
            email       TEXT    NOT NULL UNIQUE,
            phone       TEXT    NOT NULL,
            dob         TEXT    NOT NULL,
            gender      TEXT    NOT NULL CHECK(gender IN ('M','F','O')),
            person_type TEXT    NOT NULL CHECK(person_type IN ('Student','Instructor'))
        );
        CREATE TABLE IF NOT EXISTS Student (
            person_id       INTEGER PRIMARY KEY,
            enrollment_year INTEGER NOT NULL,
            gpa             REAL    CHECK(gpa BETWEEN 0.0 AND 4.0),
            FOREIGN KEY (person_id) REFERENCES Person(person_id) ON DELETE CASCADE
        );
        CREATE TABLE IF NOT EXISTS Instructor (
            person_id INTEGER PRIMARY KEY,
            bio       TEXT,
            hire_date TEXT NOT NULL,
            salary    REAL NOT NULL CHECK(salary > 0),
            FOREIGN KEY (person_id) REFERENCES Person(person_id) ON DELETE CASCADE
        );
        CREATE TABLE IF NOT EXISTS Category (
            category_id   INTEGER PRIMARY KEY,
            category_name TEXT NOT NULL UNIQUE,
            description   TEXT
        );
        CREATE TABLE IF NOT EXISTS Course (
            course_id   INTEGER PRIMARY KEY,
            course_name TEXT    NOT NULL,
            category_id INTEGER NOT NULL,
            person_id   INTEGER,
            credits     INTEGER NOT NULL CHECK(credits BETWEEN 1 AND 6),
            price       REAL    NOT NULL CHECK(price >= 0),
            level       TEXT    NOT NULL CHECK(level IN ('Beginner','Intermediate','Advanced')),
            is_active   INTEGER NOT NULL DEFAULT 1,
            FOREIGN KEY (category_id) REFERENCES Category(category_id),
            FOREIGN KEY (person_id)   REFERENCES Instructor(person_id) ON DELETE SET NULL
        );
        CREATE TABLE IF NOT EXISTS Enrollment (
            enrollment_id   INTEGER PRIMARY KEY,
            person_id       INTEGER NOT NULL,
            course_id       INTEGER NOT NULL,
            enroll_date     TEXT    NOT NULL,
            completion_date TEXT,
            grade           TEXT    CHECK(grade IN ('A+','A','B+','B','C+','C','D','F')),
            status          TEXT    NOT NULL DEFAULT 'Active'
                            CHECK(status IN ('Active','Completed','Dropped')),
            UNIQUE(person_id, course_id),
            FOREIGN KEY (person_id)  REFERENCES Student(person_id)  ON DELETE CASCADE,
            FOREIGN KEY (course_id)  REFERENCES Course(course_id)   ON DELETE CASCADE
        );
        CREATE TABLE IF NOT EXISTS Payment (
            payment_id     INTEGER PRIMARY KEY,
            enrollment_id  INTEGER NOT NULL,
            amount         REAL    NOT NULL CHECK(amount > 0),
            payment_date   TEXT    NOT NULL,
            payment_method TEXT    NOT NULL,
            payment_status TEXT    NOT NULL DEFAULT 'Pending',
            FOREIGN KEY (enrollment_id) REFERENCES Enrollment(enrollment_id) ON DELETE CASCADE
        );
        CREATE TABLE IF NOT EXISTS Enrollment_Audit (
            audit_id      INTEGER PRIMARY KEY AUTOINCREMENT,
            enrollment_id INTEGER,
            person_id     INTEGER,
            course_id     INTEGER,
            action_type   TEXT NOT NULL,
            action_date   TEXT NOT NULL
        );

        -- Trigger: log INSERT on Enrollment
        CREATE TRIGGER IF NOT EXISTS trg_Enrollment_Insert
        AFTER INSERT ON Enrollment
        BEGIN
            INSERT INTO Enrollment_Audit(enrollment_id, person_id, course_id, action_type, action_date)
            VALUES (NEW.enrollment_id, NEW.person_id, NEW.course_id, 'INSERT', datetime('now'));
        END;

        -- Trigger: log DELETE on Enrollment
        CREATE TRIGGER IF NOT EXISTS trg_Enrollment_Delete
        AFTER DELETE ON Enrollment
        BEGIN
            INSERT INTO Enrollment_Audit(enrollment_id, person_id, course_id, action_type, action_date)
            VALUES (OLD.enrollment_id, OLD.person_id, OLD.course_id, 'DELETE', datetime('now'));
        END;
    """)

    # Seed only if empty
    if cur.execute("SELECT COUNT(*) FROM Person").fetchone()[0] == 0:
        cur.executescript("""
        INSERT INTO Person VALUES
        (1,'Ali Khan','ali.khan@gmail.com','0300-1111111','2002-03-15','M','Student'),
        (2,'Sara Ahmed','sara.ahmed@gmail.com','0301-2222222','2003-07-22','F','Student'),
        (3,'Usman Ali','usman.ali@gmail.com','0302-3333333','2002-11-05','M','Student'),
        (4,'Hina Shah','hina.shah@gmail.com','0303-4444444','2003-01-18','F','Student'),
        (5,'Ahmed Raza','ahmed.raza@gmail.com','0304-5555555','2002-06-30','M','Student'),
        (6,'Fatima Noor','fatima.noor@gmail.com','0305-6666666','2003-09-14','F','Student'),
        (7,'Bilal Hussain','bilal.hussain@gmail.com','0306-7777777','2002-04-25','M','Student'),
        (8,'Ayesha Malik','ayesha.malik@gmail.com','0307-8888888','2003-12-02','F','Student'),
        (9,'Zain Ali','zain.ali@gmail.com','0308-9999999','2002-08-19','M','Student'),
        (10,'Sana Khan','sana.khan@gmail.com','0309-1010101','2003-05-07','F','Student'),
        (11,'Hassan Mirza','hassan.mirza@gmail.com','0310-1111222','2002-02-28','M','Student'),
        (12,'Mariam Tariq','mariam.tariq@gmail.com','0311-2222333','2003-10-11','F','Student'),
        (13,'Danish Iqbal','danish.iqbal@gmail.com','0312-3333444','2002-07-17','M','Student'),
        (14,'Noor Fatima','noor.fatima@gmail.com','0313-4444555','2003-03-23','F','Student'),
        (15,'Laiba Noor','laiba.noor@gmail.com','0314-5555666','2002-12-09','F','Student'),
        (16,'Dr. Smith','smith@edu.com','0320-1000001','1975-04-10','M','Instructor'),
        (17,'Ms. Johnson','johnson@edu.com','0320-1000002','1980-08-15','F','Instructor'),
        (18,'Mr. Khan','mrkhan@edu.com','0320-1000003','1978-11-20','M','Instructor'),
        (19,'Ms. Sara Baig','sara.baig@edu.com','0320-1000004','1985-06-05','F','Instructor'),
        (20,'Mr. Bilal Asad','bilal.asad@edu.com','0320-1000005','1982-01-30','M','Instructor'),
        (21,'Ms. Alina Rauf','alina.rauf@edu.com','0320-1000006','1987-09-12','F','Instructor'),
        (22,'Dr. Ahmed Faraz','ahmed.faraz@edu.com','0320-1000007','1973-03-18','M','Instructor'),
        (23,'Ms. Saba Iqbal','saba.iqbal@edu.com','0320-1000008','1983-07-22','F','Instructor');

        INSERT INTO Student VALUES
        (1,2022,3.80),(2,2022,3.50),(3,2023,3.90),(4,2023,3.70),(5,2022,3.20),
        (6,2023,3.60),(7,2022,3.40),(8,2023,3.85),(9,2022,3.10),(10,2023,3.75),
        (11,2022,3.55),(12,2023,3.95),(13,2022,3.30),(14,2023,3.65),(15,2022,3.45);

        INSERT INTO Instructor VALUES
        (16,'Expert in C++ and Systems Programming','2015-01-10',120000),
        (17,'Python and Data Analysis specialist','2016-03-22',115000),
        (18,'Java and OOP enthusiast','2014-07-05',118000),
        (19,'Graphic Design and UI/UX expert','2017-09-15',110000),
        (20,'Video Production professional','2018-02-28',105000),
        (21,'UI/UX Design and Figma specialist','2019-06-10',108000),
        (22,'Machine Learning and AI researcher','2013-11-20',135000),
        (23,'Web Development and Cloud architect','2016-04-14',125000);

        INSERT INTO Category VALUES
        (1,'Programming','Courses covering various programming languages'),
        (2,'Design','Creative design courses including UI/UX and graphic design'),
        (3,'Data Science','Data analysis, machine learning, and AI courses'),
        (4,'Web Development','Frontend, backend, and full-stack web development'),
        (5,'Cybersecurity','Network security and ethical hacking courses'),
        (6,'Multimedia','Video editing, animation, and production courses');

        INSERT INTO Course VALUES
        (201,'C++ Programming',1,16,3,4500,'Beginner',1),
        (202,'Python Programming',1,17,4,5000,'Intermediate',1),
        (203,'Java Programming',1,18,4,5000,'Intermediate',1),
        (204,'Database Basics',1,18,3,4000,'Beginner',1),
        (205,'Graphic Designing',2,19,2,3500,'Beginner',1),
        (206,'Video Editing',6,20,2,3000,'Beginner',1),
        (207,'UI/UX Design',2,21,3,4500,'Intermediate',1),
        (208,'Machine Learning',3,22,4,7000,'Advanced',1),
        (209,'Web Development',4,23,3,5500,'Intermediate',1),
        (210,'Cyber Security',5,16,4,6000,'Advanced',1),
        (211,'Data Science',3,22,4,6500,'Advanced',1),
        (212,'3D Animation',6,20,3,5000,'Intermediate',1);

        INSERT INTO Enrollment VALUES
        (1,1,201,'2026-01-05',NULL,'A','Completed'),
        (2,2,202,'2026-01-06',NULL,'B+','Completed'),
        (3,3,203,'2026-01-07',NULL,'A','Completed'),
        (4,4,204,'2026-01-08',NULL,'A','Completed'),
        (5,5,205,'2026-01-09',NULL,'B','Completed'),
        (6,6,206,'2026-01-10',NULL,'A','Completed'),
        (7,7,207,'2026-01-11',NULL,'B+','Completed'),
        (8,8,208,'2026-01-12',NULL,'A','Active'),
        (9,9,209,'2026-01-13',NULL,'B','Active'),
        (10,10,210,'2026-01-14',NULL,'A','Active'),
        (11,11,211,'2026-01-15',NULL,'A','Active'),
        (12,12,212,'2026-01-16',NULL,'B+','Active'),
        (13,13,201,'2026-02-01',NULL,'B','Active'),
        (14,14,202,'2026-02-02',NULL,'A','Active'),
        (15,15,203,'2026-02-03',NULL,'B+','Active'),
        (16,1,208,'2026-02-05',NULL,'A','Active'),
        (17,2,210,'2026-02-06',NULL,'B','Active'),
        (18,3,211,'2026-02-07',NULL,'A','Active'),
        (19,4,209,'2026-02-08',NULL,'B+','Active'),
        (20,5,212,'2026-02-09',NULL,'C+','Active');

        INSERT INTO Payment VALUES
        (1,1,4500,'2026-01-05','Credit Card','Completed'),
        (2,2,5000,'2026-01-06','Bank Transfer','Completed'),
        (3,3,5000,'2026-01-07','PayPal','Completed'),
        (4,4,4000,'2026-01-08','Credit Card','Completed'),
        (5,5,3500,'2026-01-09','Cash','Completed'),
        (6,6,3000,'2026-01-10','Bank Transfer','Completed'),
        (7,7,4500,'2026-01-11','PayPal','Completed'),
        (8,8,7000,'2026-01-12','Credit Card','Completed'),
        (9,9,5500,'2026-01-13','Bank Transfer','Completed'),
        (10,10,6000,'2026-01-14','Credit Card','Completed'),
        (11,11,6500,'2026-01-15','PayPal','Completed'),
        (12,12,5000,'2026-01-16','Cash','Completed'),
        (13,13,4500,'2026-02-01','Credit Card','Completed'),
        (14,14,5000,'2026-02-02','Bank Transfer','Completed'),
        (15,15,5000,'2026-02-03','PayPal','Completed'),
        (16,16,7000,'2026-02-05','Credit Card','Completed'),
        (17,17,6000,'2026-02-06','Bank Transfer','Pending'),
        (18,18,6500,'2026-02-07','Credit Card','Completed'),
        (19,19,5500,'2026-02-08','PayPal','Pending'),
        (20,20,5000,'2026-02-09','Cash','Completed');
        """)
    conn.commit()
    conn.close()

# ── HOME ──────────────────────────────────────────────────────────────────────
@app.route('/')
def index():
    conn = get_conn()
    students    = conn.execute("SELECT COUNT(*) FROM Student").fetchone()[0]
    courses     = conn.execute("SELECT COUNT(*) FROM Course").fetchone()[0]
    enrollments = conn.execute("SELECT COUNT(*) FROM Enrollment").fetchone()[0]
    revenue     = conn.execute(
        "SELECT IFNULL(SUM(amount),0) FROM Payment WHERE payment_status='Completed'"
    ).fetchone()[0]
    conn.close()
    return render_template('index.html',
                           students=students, courses=courses,
                           enrollments=enrollments, revenue=revenue)

# ── STUDENTS ──────────────────────────────────────────────────────────────────
@app.route('/students')
def students():
    conn = get_conn()
    rows = conn.execute("""
        SELECT P.person_id, P.full_name, P.email, P.phone, P.gender,
               S.enrollment_year, S.gpa
        FROM Person P JOIN Student S ON P.person_id = S.person_id
        ORDER BY P.full_name
    """).fetchall()
    conn.close()
    return render_template('students.html', students=rows)

@app.route('/students/add', methods=['GET','POST'])
def add_student():
    if request.method == 'POST':
        f = request.form
        try:
            conn = get_conn()
            pid = conn.execute("SELECT IFNULL(MAX(person_id),0)+1 FROM Person").fetchone()[0]
            conn.execute(
                "INSERT INTO Person VALUES (?,?,?,?,?,?,?)",
                (pid, f['full_name'], f['email'], f['phone'], f['dob'], f['gender'], 'Student')
            )
            conn.execute(
                "INSERT INTO Student VALUES (?,?,?)",
                (pid, int(f['enrollment_year']), float(f['gpa']))
            )
            conn.commit()
            conn.close()
            flash('Student added successfully.', 'success')
            return redirect(url_for('students'))
        except Exception as e:
            flash(f'Error: {e}', 'danger')
    return render_template('student_form.html', action='Add', student=None)

@app.route('/students/edit/<int:pid>', methods=['GET','POST'])
def edit_student(pid):
    conn = get_conn()
    if request.method == 'POST':
        f = request.form
        try:
            conn.execute(
                "UPDATE Person SET full_name=?,email=?,phone=?,dob=?,gender=? WHERE person_id=?",
                (f['full_name'], f['email'], f['phone'], f['dob'], f['gender'], pid)
            )
            conn.execute(
                "UPDATE Student SET enrollment_year=?,gpa=? WHERE person_id=?",
                (int(f['enrollment_year']), float(f['gpa']), pid)
            )
            conn.commit()
            conn.close()
            flash('Student updated.', 'success')
            return redirect(url_for('students'))
        except Exception as e:
            flash(f'Error: {e}', 'danger')
    student = conn.execute("""
        SELECT P.person_id, P.full_name, P.email, P.phone, P.dob, P.gender,
               S.enrollment_year, S.gpa
        FROM Person P JOIN Student S ON P.person_id=S.person_id
        WHERE P.person_id=?
    """, (pid,)).fetchone()
    conn.close()
    return render_template('student_form.html', action='Edit', student=student)

@app.route('/students/delete/<int:pid>', methods=['POST'])
def delete_student(pid):
    try:
        conn = get_conn()
        conn.execute("DELETE FROM Person WHERE person_id=?", (pid,))
        conn.commit()
        conn.close()
        flash('Student deleted.', 'success')
    except Exception as e:
        flash(f'Error: {e}', 'danger')
    return redirect(url_for('students'))

# ── COURSES ───────────────────────────────────────────────────────────────────
@app.route('/courses')
def courses():
    conn = get_conn()
    rows = conn.execute("""
        SELECT C.course_id, C.course_name, Cat.category_name,
               PI.full_name, C.credits, C.price, C.level,
               CASE C.is_active WHEN 1 THEN 'Active' ELSE 'Inactive' END
        FROM Course C
        JOIN Category Cat ON C.category_id = Cat.category_id
        LEFT JOIN Instructor I  ON C.person_id  = I.person_id
        LEFT JOIN Person PI     ON I.person_id  = PI.person_id
        ORDER BY C.course_name
    """).fetchall()
    conn.close()
    return render_template('courses.html', courses=rows)

@app.route('/courses/add', methods=['GET','POST'])
def add_course():
    conn = get_conn()
    categories  = conn.execute("SELECT category_id, category_name FROM Category").fetchall()
    instructors = conn.execute(
        "SELECT I.person_id, P.full_name FROM Instructor I JOIN Person P ON I.person_id=P.person_id"
    ).fetchall()
    if request.method == 'POST':
        f = request.form
        try:
            cid = conn.execute("SELECT IFNULL(MAX(course_id),200)+1 FROM Course").fetchone()[0]
            conn.execute(
                "INSERT INTO Course VALUES (?,?,?,?,?,?,?,1)",
                (cid, f['course_name'], int(f['category_id']), int(f['person_id']),
                 int(f['credits']), float(f['price']), f['level'])
            )
            conn.commit()
            conn.close()
            flash('Course added.', 'success')
            return redirect(url_for('courses'))
        except Exception as e:
            flash(f'Error: {e}', 'danger')
    conn.close()
    return render_template('course_form.html', action='Add', course=None,
                           categories=categories, instructors=instructors)

@app.route('/courses/delete/<int:cid>', methods=['POST'])
def delete_course(cid):
    try:
        conn = get_conn()
        conn.execute("DELETE FROM Course WHERE course_id=?", (cid,))
        conn.commit()
        conn.close()
        flash('Course deleted.', 'success')
    except Exception as e:
        flash(f'Error: {e}', 'danger')
    return redirect(url_for('courses'))

# ── ENROLLMENTS ───────────────────────────────────────────────────────────────
@app.route('/enrollments')
def enrollments():
    conn = get_conn()
    rows = conn.execute("""
        SELECT E.enrollment_id, P.full_name, C.course_name,
               E.enroll_date, E.grade, E.status
        FROM Enrollment E
        JOIN Student S ON E.person_id = S.person_id
        JOIN Person  P ON S.person_id = P.person_id
        JOIN Course  C ON E.course_id = C.course_id
        ORDER BY E.enrollment_id
    """).fetchall()
    conn.close()
    return render_template('enrollments.html', enrollments=rows)

@app.route('/enrollments/add', methods=['GET','POST'])
def add_enrollment():
    conn = get_conn()
    students_list = conn.execute(
        "SELECT S.person_id, P.full_name FROM Student S JOIN Person P ON S.person_id=P.person_id"
    ).fetchall()
    courses_list = conn.execute(
        "SELECT course_id, course_name FROM Course WHERE is_active=1"
    ).fetchall()
    if request.method == 'POST':
        f = request.form
        try:
            eid = conn.execute("SELECT IFNULL(MAX(enrollment_id),0)+1 FROM Enrollment").fetchone()[0]
            conn.execute(
                "INSERT INTO Enrollment(enrollment_id,person_id,course_id,enroll_date,grade,status) VALUES(?,?,?,?,?,?)",
                (eid, int(f['person_id']), int(f['course_id']),
                 f['enroll_date'], f['grade'] or None, f['status'])
            )
            conn.commit()
            conn.close()
            flash('Enrollment added.', 'success')
            return redirect(url_for('enrollments'))
        except Exception as e:
            flash(f'Error: {e}', 'danger')
    conn.close()
    return render_template('enrollment_form.html',
                           students=students_list, courses=courses_list)

@app.route('/enrollments/delete/<int:eid>', methods=['POST'])
def delete_enrollment(eid):
    try:
        conn = get_conn()
        conn.execute("DELETE FROM Enrollment WHERE enrollment_id=?", (eid,))
        conn.commit()
        conn.close()
        flash('Enrollment deleted.', 'success')
    except Exception as e:
        flash(f'Error: {e}', 'danger')
    return redirect(url_for('enrollments'))

# ── REPORTS ───────────────────────────────────────────────────────────────────
@app.route('/reports')
def reports():
    conn = get_conn()
    revenue_data = conn.execute("""
        SELECT C.course_name, C.level, Cat.category_name,
               COUNT(E.enrollment_id) AS total_enrollments,
               IFNULL(SUM(Pay.amount),0) AS total_revenue,
               IFNULL(AVG(Pay.amount),0) AS avg_payment
        FROM Course C
        JOIN Category Cat ON C.category_id   = Cat.category_id
        LEFT JOIN Enrollment E   ON C.course_id     = E.course_id
        LEFT JOIN Payment    Pay ON E.enrollment_id = Pay.enrollment_id
                                AND Pay.payment_status = 'Completed'
        GROUP BY C.course_id
        ORDER BY total_revenue DESC
    """).fetchall()
    enrollments_data = conn.execute("""
        SELECT P.full_name, C.course_name, E.grade, E.status
        FROM Enrollment E
        JOIN Student S ON E.person_id = S.person_id
        JOIN Person  P ON S.person_id = P.person_id
        JOIN Course  C ON E.course_id = C.course_id
        ORDER BY P.full_name
        LIMIT 10
    """).fetchall()
    conn.close()
    return render_template('reports.html',
                           revenue_data=revenue_data,
                           enrollments_data=enrollments_data)

if __name__ == '__main__':
    init_db()
    app.run(debug=True)
