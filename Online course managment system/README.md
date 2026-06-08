# Online Course Management System
**NUTECH — CS160 Database Systems | Semester 2**

A full-stack database project featuring a relational database and a Flask web application for CRUD operations.

---

## Project Structure

```
├── OnlineCourseManagementSystem.sql   # Full DB schema, data, queries, views, triggers
├── app/
│   ├── app.py                         # Flask application
│   ├── requirements.txt
│   └── templates/
│       ├── base.html
│       ├── index.html
│       ├── students.html
│       ├── student_form.html
│       ├── courses.html
│       ├── course_form.html
│       ├── enrollments.html
│       ├── enrollment_form.html
│       └── reports.html
└── README.md
```

---

## Database Setup

**Requirements:** SQL Server (any edition) + SSMS

1. Open SSMS and connect to your SQL Server instance.
2. Open `OnlineCourseManagementSystem.sql`.
3. Run the entire script — it creates the database, all tables, inserts sample data, and sets up views and triggers.

---

## Web Application Setup

**Requirements:** Python 3.10+ (no extra drivers needed — uses built-in SQLite)

### 1. Install Flask
```bash
cd app
pip install -r requirements.txt
```

### 2. Run the app
```bash
python3 app.py
```
Open your browser at **http://127.0.0.1:5000**

On first run, `app.py` automatically creates `ocms.db` (SQLite database) and seeds all sample data. No manual DB setup needed.

---

## Features

| Module | Operations |
|---|---|
| Students | Create, Read, Update, Delete |
| Courses | Create, Read, Delete |
| Enrollments | Create, Read, Delete |
| Reports | Revenue summary, enrollment view (read from DB Views) |

---

## Database Overview

| Component | Details |
|---|---|
| Tables | Person, Student, Instructor, Category, Course, Enrollment, Payment, Quiz, QuizAttempt, Enrollment_Audit |
| Constraints | NOT NULL, UNIQUE, CHECK, FK with CASCADE / SET NULL |
| Generalization | Person → Student / Instructor (supertype/subtype) |
| Views | vw_StudentEnrollmentDashboard, vw_CourseRevenueSummary |
| Triggers | trg_Enrollment_Insert, trg_Enrollment_Delete, trg_Update_Student_GPA |
| Queries | Multi-table joins (4–6 tables), aggregations, 5 subqueries (IN, EXISTS, ANY, correlated, nested) |

---

## Instructor Collaboration
GitHub handle to add as collaborator: **saimayasmeen4**

---

## How app.py Works

The app is built with **Flask** (a lightweight Python web framework) and uses **SQLite** via Python's built-in `sqlite3` module — no external database server required.

### Startup — `init_db()`
When you run `python3 app.py`, the first thing that executes is `init_db()`. This function:
- Creates the SQLite file `ocms.db` if it doesn't exist
- Runs `CREATE TABLE IF NOT EXISTS` for every table (Person, Student, Instructor, Category, Course, Enrollment, Payment, Enrollment_Audit)
- Creates two **triggers** directly in SQLite — one logs every INSERT on Enrollment, another logs every DELETE, both writing to `Enrollment_Audit`
- Checks if the database is empty, and if so, seeds all 15+ rows per table automatically

This means the app is fully self-contained — clone and run, no setup steps.

### Database Connection — `get_conn()`
```python
def get_conn():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row   # lets you access columns by name
    conn.execute("PRAGMA foreign_keys = ON")  # enforces FK constraints
    return conn
```
Every route calls this to get a fresh connection, uses it, then closes it. `PRAGMA foreign_keys = ON` is required in SQLite to activate cascade deletes.

### Routes and CRUD
Each module (Students, Courses, Enrollments) follows the same pattern:

| Route | Method | What it does |
|---|---|---|
| `/students` | GET | Reads all students via JOIN on Person + Student |
| `/students/add` | GET | Renders the blank form |
| `/students/add` | POST | Inserts into Person then Student, redirects |
| `/students/edit/<id>` | GET/POST | Fetches existing row, updates on submit |
| `/students/delete/<id>` | POST | Deletes from Person (cascades to Student + Enrollment) |

Courses and Enrollments follow the same GET/POST pattern without the edit route.

### Reports Page
Instead of using SQL Server views (which are defined in the `.sql` file for the report), the reports route runs equivalent aggregation queries directly in SQLite:
- Groups enrollments by course, sums payments, counts students
- Joins across Enrollment → Payment → Course → Category
- Results are passed to `reports.html` and rendered in tables

### Templates
All HTML pages extend `base.html` which contains the sidebar navigation and Bootstrap layout. Each page uses Jinja2 templating (`{{ variable }}`, `{% for %}`, `{% if %}`) to render data passed from the route functions. Flash messages (`flash()`) display success/error feedback after any CRUD operation.