-- ============================================================
-- CodeJudge Database Schema
-- Part 1 — SQL DDL
-- All tables with PK, FK, NOT NULL, UNIQUE, CHECK constraints
-- Compatible with: SQLite / PostgreSQL / MySQL (with minor syntax tweaks)
-- ============================================================

PRAGMA foreign_keys = ON;

-- ============================================================
-- 1. batches
-- One row per academic batch/cohort.
-- ============================================================
CREATE TABLE IF NOT EXISTS batches (
    batch_id     VARCHAR(10)  PRIMARY KEY,
    batch_code   VARCHAR(20)  NOT NULL UNIQUE,
    program      VARCHAR(100) NOT NULL,
    start_date   DATE         NOT NULL,
    end_date     DATE         NOT NULL,
    batch_status VARCHAR(20)  NOT NULL DEFAULT 'active',

    CONSTRAINT chk_batch_dates   CHECK (end_date > start_date),
    CONSTRAINT chk_batch_status  CHECK (batch_status IN ('active', 'completed', 'archived'))
);

-- ============================================================
-- 2. courses
-- One row per academic course/subject.
-- ============================================================
CREATE TABLE IF NOT EXISTS courses (
    course_id     VARCHAR(10)  PRIMARY KEY,
    course_code   VARCHAR(20)  NOT NULL UNIQUE,
    course_title  VARCHAR(200) NOT NULL,
    course_status VARCHAR(20)  NOT NULL DEFAULT 'active',
    credit_hours  INTEGER      NOT NULL,

    CONSTRAINT chk_course_status       CHECK (course_status IN ('active', 'archived', 'draft')),
    CONSTRAINT chk_course_credit_hours CHECK (credit_hours > 0)
);

-- ============================================================
-- 3. students
-- One row per student. Central entity of the platform.
-- roll_number and email are candidate keys (alternate keys).
-- ============================================================
CREATE TABLE IF NOT EXISTS students (
    student_id        VARCHAR(10)  PRIMARY KEY,
    roll_number       VARCHAR(20)  NOT NULL UNIQUE,
    full_name         VARCHAR(200) NOT NULL,
    email             VARCHAR(200) NOT NULL UNIQUE,
    batch_id          VARCHAR(10)  NOT NULL,
    admission_date    DATE         NOT NULL,
    enrollment_status VARCHAR(20)  NOT NULL DEFAULT 'active',
    graduation_year   INTEGER,

    CONSTRAINT fk_students_batch
        FOREIGN KEY (batch_id) REFERENCES batches(batch_id),

    CONSTRAINT chk_students_status
        CHECK (enrollment_status IN ('active', 'inactive', 'dropped', 'graduated')),

    CONSTRAINT chk_students_grad_year
        CHECK (graduation_year IS NULL OR graduation_year >= 2000)
);

-- ============================================================
-- 4. enrollments
-- Junction table: Students ↔ Courses (M:N)
-- (student_id, course_id) is a composite candidate key.
-- ============================================================
CREATE TABLE IF NOT EXISTS enrollments (
    enrollment_id     VARCHAR(10)  PRIMARY KEY,
    student_id        VARCHAR(10)  NOT NULL,
    course_id         VARCHAR(10)  NOT NULL,
    enrolled_on       DATE         NOT NULL,
    enrollment_status VARCHAR(20)  NOT NULL DEFAULT 'active',
    final_grade       VARCHAR(5),

    CONSTRAINT fk_enrollments_student
        FOREIGN KEY (student_id) REFERENCES students(student_id),

    CONSTRAINT fk_enrollments_course
        FOREIGN KEY (course_id) REFERENCES courses(course_id),

    CONSTRAINT uq_enrollment_student_course
        UNIQUE (student_id, course_id),

    CONSTRAINT chk_enrollment_status
        CHECK (enrollment_status IN ('active', 'dropped', 'completed'))
);

-- ============================================================
-- 5. problems
-- Programming problems, each belonging to a course.
-- problem_code is a candidate key (alternate key).
-- ============================================================
CREATE TABLE IF NOT EXISTS problems (
    problem_id   VARCHAR(10)  PRIMARY KEY,
    course_id    VARCHAR(10)  NOT NULL,
    problem_code VARCHAR(30)  NOT NULL UNIQUE,
    title        VARCHAR(300) NOT NULL,
    difficulty   VARCHAR(20)  NOT NULL,
    max_score    INTEGER      NOT NULL,
    created_at   DATETIME     NOT NULL,
    is_active    INTEGER      NOT NULL DEFAULT 1,

    CONSTRAINT fk_problems_course
        FOREIGN KEY (course_id) REFERENCES courses(course_id),

    CONSTRAINT chk_problems_difficulty
        CHECK (difficulty IN ('Easy', 'Medium', 'Hard', 'Very Hard')),

    CONSTRAINT chk_problems_max_score
        CHECK (max_score > 0),

    CONSTRAINT chk_problems_is_active
        CHECK (is_active IN (0, 1))
);

-- ============================================================
-- 6. test_cases
-- Individual test cases for problems.
-- (problem_id, case_no) is a composite candidate key.
-- ============================================================
CREATE TABLE IF NOT EXISTS test_cases (
    test_case_id          VARCHAR(10)  PRIMARY KEY,
    problem_id            VARCHAR(10)  NOT NULL,
    case_no               INTEGER      NOT NULL,
    input_label           VARCHAR(100),
    expected_output_label VARCHAR(100),
    points                INTEGER      NOT NULL DEFAULT 0,
    is_hidden             INTEGER      NOT NULL DEFAULT 0,

    CONSTRAINT fk_test_cases_problem
        FOREIGN KEY (problem_id) REFERENCES problems(problem_id),

    CONSTRAINT uq_test_case_within_problem
        UNIQUE (problem_id, case_no),

    CONSTRAINT chk_test_cases_points
        CHECK (points >= 0),

    CONSTRAINT chk_test_cases_is_hidden
        CHECK (is_hidden IN (0, 1))
);

-- ============================================================
-- 7. contests
-- Timed coding contests linked to a course.
-- ============================================================
CREATE TABLE IF NOT EXISTS contests (
    contest_id     VARCHAR(10)  PRIMARY KEY,
    course_id      VARCHAR(10)  NOT NULL,
    contest_title  VARCHAR(300) NOT NULL,
    start_time     DATETIME     NOT NULL,
    end_time       DATETIME     NOT NULL,
    contest_status VARCHAR(20)  NOT NULL DEFAULT 'draft',

    CONSTRAINT fk_contests_course
        FOREIGN KEY (course_id) REFERENCES courses(course_id),

    CONSTRAINT chk_contests_times
        CHECK (end_time > start_time),

    CONSTRAINT chk_contests_status
        CHECK (contest_status IN ('draft', 'published', 'completed', 'cancelled'))
);

-- ============================================================
-- 8. contest_problems
-- Junction table: Contests ↔ Problems (M:N)
-- (contest_id, problem_id) is the composite primary key.
-- ============================================================
CREATE TABLE IF NOT EXISTS contest_problems (
    contest_id    VARCHAR(10) NOT NULL,
    problem_id    VARCHAR(10) NOT NULL,
    problem_order INTEGER     NOT NULL,

    PRIMARY KEY (contest_id, problem_id),

    CONSTRAINT fk_cp_contest
        FOREIGN KEY (contest_id) REFERENCES contests(contest_id),

    CONSTRAINT fk_cp_problem
        FOREIGN KEY (problem_id) REFERENCES problems(problem_id),

    CONSTRAINT chk_cp_order
        CHECK (problem_order > 0)
);

-- ============================================================
-- 9. submissions
-- Every code submission by a student for a problem.
-- contest_id is nullable (NULL = practice submission).
-- ============================================================
CREATE TABLE IF NOT EXISTS submissions (
    submission_id VARCHAR(15)  PRIMARY KEY,
    student_id    VARCHAR(10)  NOT NULL,
    problem_id    VARCHAR(10)  NOT NULL,
    contest_id    VARCHAR(10),
    language      VARCHAR(30)  NOT NULL,
    submitted_at  DATETIME     NOT NULL,
    status        VARCHAR(30)  NOT NULL,
    score         INTEGER      NOT NULL DEFAULT 0,
    runtime_ms    INTEGER,

    CONSTRAINT fk_submissions_student
        FOREIGN KEY (student_id) REFERENCES students(student_id),

    CONSTRAINT fk_submissions_problem
        FOREIGN KEY (problem_id) REFERENCES problems(problem_id),

    CONSTRAINT fk_submissions_contest
        FOREIGN KEY (contest_id) REFERENCES contests(contest_id),

    CONSTRAINT chk_submissions_status
        CHECK (status IN ('Accepted', 'Wrong Answer', 'Runtime Error',
                          'Compilation Error', 'Time Limit Exceeded')),

    CONSTRAINT chk_submissions_score
        CHECK (score >= 0),

    CONSTRAINT chk_submissions_runtime
        CHECK (runtime_ms IS NULL OR runtime_ms >= 0)
);

-- ============================================================
-- 10. test_results
-- Per-test-case result for each submission.
-- (submission_id, test_case_id) is a composite candidate key.
-- ============================================================
CREATE TABLE IF NOT EXISTS test_results (
    result_id      VARCHAR(10)  PRIMARY KEY,
    submission_id  VARCHAR(15)  NOT NULL,
    test_case_id   VARCHAR(10)  NOT NULL,
    result_status  VARCHAR(30)  NOT NULL,
    runtime_ms     INTEGER,
    memory_kb      INTEGER,
    awarded_points INTEGER      NOT NULL DEFAULT 0,

    CONSTRAINT fk_test_results_submission
        FOREIGN KEY (submission_id) REFERENCES submissions(submission_id),

    CONSTRAINT fk_test_results_test_case
        FOREIGN KEY (test_case_id) REFERENCES test_cases(test_case_id),

    CONSTRAINT uq_test_result_per_submission
        UNIQUE (submission_id, test_case_id),

    CONSTRAINT chk_test_results_awarded_points
        CHECK (awarded_points >= 0)
);

-- ============================================================
-- 11. sessions
-- Individual class sessions (lecture / lab / tutorial).
-- ============================================================
CREATE TABLE IF NOT EXISTS sessions (
    session_id    VARCHAR(10)  PRIMARY KEY,
    course_id     VARCHAR(10)  NOT NULL,
    session_title VARCHAR(200) NOT NULL,
    session_date  DATE         NOT NULL,
    session_type  VARCHAR(20)  NOT NULL,

    CONSTRAINT fk_sessions_course
        FOREIGN KEY (course_id) REFERENCES courses(course_id),

    CONSTRAINT chk_sessions_type
        CHECK (session_type IN ('lecture', 'lab', 'tutorial'))
);

-- ============================================================
-- 12. attendance
-- Attendance record per student per session.
-- (session_id, student_id) is a composite candidate key.
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance (
    attendance_id     VARCHAR(10)  PRIMARY KEY,
    session_id        VARCHAR(10)  NOT NULL,
    student_id        VARCHAR(10)  NOT NULL,
    attendance_status VARCHAR(20)  NOT NULL,
    marked_at         DATETIME     NOT NULL,

    CONSTRAINT fk_attendance_session
        FOREIGN KEY (session_id) REFERENCES sessions(session_id),

    CONSTRAINT fk_attendance_student
        FOREIGN KEY (student_id) REFERENCES students(student_id),

    CONSTRAINT uq_attendance_per_session
        UNIQUE (session_id, student_id),

    CONSTRAINT chk_attendance_status
        CHECK (attendance_status IN ('present', 'absent', 'excused'))
);

-- ============================================================
-- 13. regrade_requests
-- Student requests to re-evaluate a submission.
-- ============================================================
CREATE TABLE IF NOT EXISTS regrade_requests (
    request_id     VARCHAR(10)  PRIMARY KEY,
    submission_id  VARCHAR(15)  NOT NULL,
    student_id     VARCHAR(10)  NOT NULL,
    requested_at   DATETIME     NOT NULL,
    reason         TEXT,
    request_status VARCHAR(20)  NOT NULL DEFAULT 'open',
    resolved_at    DATETIME,

    CONSTRAINT fk_regrade_submission
        FOREIGN KEY (submission_id) REFERENCES submissions(submission_id),

    CONSTRAINT fk_regrade_student
        FOREIGN KEY (student_id) REFERENCES students(student_id),

    CONSTRAINT chk_regrade_status
        CHECK (request_status IN ('open', 'approved', 'closed', 'rejected'))
);

-- ============================================================
-- 14. plagiarism_flags
-- Similarity detection flags between two submissions.
-- Both submission columns reference the submissions table.
-- ============================================================
CREATE TABLE IF NOT EXISTS plagiarism_flags (
    flag_id               VARCHAR(10)  PRIMARY KEY,
    submission_id         VARCHAR(15)  NOT NULL,
    matched_submission_id VARCHAR(15)  NOT NULL,
    similarity_score      DECIMAL(5,2) NOT NULL,
    flag_status           VARCHAR(20)  NOT NULL DEFAULT 'new',
    created_at            DATETIME     NOT NULL,

    CONSTRAINT fk_pf_submission
        FOREIGN KEY (submission_id) REFERENCES submissions(submission_id),

    CONSTRAINT fk_pf_matched_submission
        FOREIGN KEY (matched_submission_id) REFERENCES submissions(submission_id),

    CONSTRAINT chk_pf_similarity
        CHECK (similarity_score BETWEEN 0 AND 100),

    CONSTRAINT chk_pf_status
        CHECK (flag_status IN ('new', 'confirmed', 'cleared')),

    CONSTRAINT chk_pf_not_self
        CHECK (submission_id != matched_submission_id)
);

-- ============================================================
-- 15. raw_student_import  (Staging Table)
-- Pre-validation imports. Intentionally no FK constraints.
-- batch_code is used (not batch_id) until validated.
-- ============================================================
CREATE TABLE IF NOT EXISTS raw_student_import (
    raw_row_id     VARCHAR(10)  PRIMARY KEY,
    roll_number    VARCHAR(20),
    full_name      VARCHAR(200),
    email          VARCHAR(200),
    batch_code     VARCHAR(20),
    admission_date DATE,
    import_status  VARCHAR(20)  NOT NULL DEFAULT 'new',
    import_notes   TEXT,

    CONSTRAINT chk_rsi_status
        CHECK (import_status IN ('new', 'validated', 'rejected'))
);

-- ============================================================
-- 16. operation_requests  (Admin Audit Log)
-- Administrative change requests — no FK constraints.
-- target_table / target_record_id are free-text references.
-- ============================================================
CREATE TABLE IF NOT EXISTS operation_requests (
    operation_id      VARCHAR(10)  PRIMARY KEY,
    requested_by      VARCHAR(200) NOT NULL,
    operation_type    VARCHAR(20)  NOT NULL,
    target_table      VARCHAR(100) NOT NULL,
    target_record_id  VARCHAR(50),
    requested_at      DATETIME     NOT NULL,
    reason            TEXT,
    approval_status   VARCHAR(20)  NOT NULL DEFAULT 'pending',
    executed_at       DATETIME,

    CONSTRAINT chk_op_type
        CHECK (operation_type IN ('INSERT', 'UPDATE', 'DELETE', 'DROP', 'MERGE')),

    CONSTRAINT chk_op_approval
        CHECK (approval_status IN ('pending', 'approved', 'rejected'))
);

-- ============================================================
-- END OF SCHEMA
-- ============================================================
