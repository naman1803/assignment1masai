-- Part 3 Task 1: Row Count and Import Validation
-- SQLite version for raw tables imported by load_sqlite_raw.py.

-- 1. Row count of each table.
SELECT 'attendance' AS table_name, COUNT(*) AS row_count FROM attendance
UNION ALL SELECT 'batches', COUNT(*) FROM batches
UNION ALL SELECT 'contest_problems', COUNT(*) FROM contest_problems
UNION ALL SELECT 'contests', COUNT(*) FROM contests
UNION ALL SELECT 'courses', COUNT(*) FROM courses
UNION ALL SELECT 'enrollments', COUNT(*) FROM enrollments
UNION ALL SELECT 'operation_requests', COUNT(*) FROM operation_requests
UNION ALL SELECT 'plagiarism_flags', COUNT(*) FROM plagiarism_flags
UNION ALL SELECT 'problems', COUNT(*) FROM problems
UNION ALL SELECT 'raw_student_import', COUNT(*) FROM raw_student_import
UNION ALL SELECT 'regrade_requests', COUNT(*) FROM regrade_requests
UNION ALL SELECT 'sessions', COUNT(*) FROM sessions
UNION ALL SELECT 'students', COUNT(*) FROM students
UNION ALL SELECT 'submissions', COUNT(*) FROM submissions
UNION ALL SELECT 'test_cases', COUNT(*) FROM test_cases
UNION ALL SELECT 'test_results', COUNT(*) FROM test_results
ORDER BY table_name;

-- 2. Number of distinct intended primary key values in each table.
-- contest_problems is a mapping table, so contest_id + problem_id is checked as the composite intended key.
SELECT 'attendance' AS table_name, COUNT(*) AS rows, COUNT(DISTINCT attendance_id) AS distinct_pk FROM attendance
UNION ALL SELECT 'batches', COUNT(*), COUNT(DISTINCT batch_id) FROM batches
UNION ALL SELECT 'contest_problems', COUNT(*), COUNT(DISTINCT contest_id || '|' || problem_id) FROM contest_problems
UNION ALL SELECT 'contests', COUNT(*), COUNT(DISTINCT contest_id) FROM contests
UNION ALL SELECT 'courses', COUNT(*), COUNT(DISTINCT course_id) FROM courses
UNION ALL SELECT 'enrollments', COUNT(*), COUNT(DISTINCT enrollment_id) FROM enrollments
UNION ALL SELECT 'operation_requests', COUNT(*), COUNT(DISTINCT operation_id) FROM operation_requests
UNION ALL SELECT 'plagiarism_flags', COUNT(*), COUNT(DISTINCT flag_id) FROM plagiarism_flags
UNION ALL SELECT 'problems', COUNT(*), COUNT(DISTINCT problem_id) FROM problems
UNION ALL SELECT 'raw_student_import', COUNT(*), COUNT(DISTINCT raw_row_id) FROM raw_student_import
UNION ALL SELECT 'regrade_requests', COUNT(*), COUNT(DISTINCT request_id) FROM regrade_requests
UNION ALL SELECT 'sessions', COUNT(*), COUNT(DISTINCT session_id) FROM sessions
UNION ALL SELECT 'students', COUNT(*), COUNT(DISTINCT student_id) FROM students
UNION ALL SELECT 'submissions', COUNT(*), COUNT(DISTINCT submission_id) FROM submissions
UNION ALL SELECT 'test_cases', COUNT(*), COUNT(DISTINCT test_case_id) FROM test_cases
UNION ALL SELECT 'test_results', COUNT(*), COUNT(DISTINCT result_id) FROM test_results
ORDER BY table_name;

-- 3. NULL or blank values in important mandatory columns.
SELECT 'students.email' AS column_name, COUNT(*) AS blank_count FROM students WHERE email IS NULL OR TRIM(email) = ''
UNION ALL SELECT 'students.batch_id', COUNT(*) FROM students WHERE batch_id IS NULL OR TRIM(batch_id) = ''
UNION ALL SELECT 'students.full_name', COUNT(*) FROM students WHERE full_name IS NULL OR TRIM(full_name) = ''
UNION ALL SELECT 'enrollments.student_id', COUNT(*) FROM enrollments WHERE student_id IS NULL OR TRIM(student_id) = ''
UNION ALL SELECT 'enrollments.course_id', COUNT(*) FROM enrollments WHERE course_id IS NULL OR TRIM(course_id) = ''
UNION ALL SELECT 'problems.problem_code', COUNT(*) FROM problems WHERE problem_code IS NULL OR TRIM(problem_code) = ''
UNION ALL SELECT 'submissions.student_id', COUNT(*) FROM submissions WHERE student_id IS NULL OR TRIM(student_id) = ''
UNION ALL SELECT 'submissions.problem_id', COUNT(*) FROM submissions WHERE problem_id IS NULL OR TRIM(problem_id) = ''
UNION ALL SELECT 'submissions.language', COUNT(*) FROM submissions WHERE language IS NULL OR TRIM(language) = ''
UNION ALL SELECT 'submissions.status', COUNT(*) FROM submissions WHERE status IS NULL OR TRIM(status) = ''
UNION ALL SELECT 'test_results.submission_id', COUNT(*) FROM test_results WHERE submission_id IS NULL OR TRIM(submission_id) = ''
UNION ALL SELECT 'test_results.test_case_id', COUNT(*) FROM test_results WHERE test_case_id IS NULL OR TRIM(test_case_id) = ''
UNION ALL SELECT 'attendance.student_id', COUNT(*) FROM attendance WHERE student_id IS NULL OR TRIM(student_id) = ''
UNION ALL SELECT 'attendance.session_id', COUNT(*) FROM attendance WHERE session_id IS NULL OR TRIM(session_id) = ''
UNION ALL SELECT 'operation_requests.target_record_id', COUNT(*) FROM operation_requests WHERE target_record_id IS NULL OR TRIM(target_record_id) = ''
ORDER BY column_name;

-- 4. Expected table empty check.
SELECT table_name, row_count,
       CASE WHEN row_count = 0 THEN 'FAIL: empty table' ELSE 'PASS: table has rows' END AS empty_check
FROM (
  SELECT 'attendance' AS table_name, COUNT(*) AS row_count FROM attendance
  UNION ALL SELECT 'batches', COUNT(*) FROM batches
  UNION ALL SELECT 'contest_problems', COUNT(*) FROM contest_problems
  UNION ALL SELECT 'contests', COUNT(*) FROM contests
  UNION ALL SELECT 'courses', COUNT(*) FROM courses
  UNION ALL SELECT 'enrollments', COUNT(*) FROM enrollments
  UNION ALL SELECT 'operation_requests', COUNT(*) FROM operation_requests
  UNION ALL SELECT 'plagiarism_flags', COUNT(*) FROM plagiarism_flags
  UNION ALL SELECT 'problems', COUNT(*) FROM problems
  UNION ALL SELECT 'raw_student_import', COUNT(*) FROM raw_student_import
  UNION ALL SELECT 'regrade_requests', COUNT(*) FROM regrade_requests
  UNION ALL SELECT 'sessions', COUNT(*) FROM sessions
  UNION ALL SELECT 'students', COUNT(*) FROM students
  UNION ALL SELECT 'submissions', COUNT(*) FROM submissions
  UNION ALL SELECT 'test_cases', COUNT(*) FROM test_cases
  UNION ALL SELECT 'test_results', COUNT(*) FROM test_results
)
ORDER BY table_name;

-- 5. Imported row counts compared with raw CSV row counts from DATA_DICTIONARY.md.
WITH expected_counts(table_name, expected_csv_rows) AS (
  VALUES
  ('attendance',2352),('batches',6),('contest_problems',63),('contests',12),
  ('courses',10),('enrollments',719),('operation_requests',35),('plagiarism_flags',60),
  ('problems',67),('raw_student_import',80),('regrade_requests',80),('sessions',48),
  ('students',320),('submissions',2501),('test_cases',330),('test_results',9673)
), actual_counts AS (
  SELECT 'attendance' AS table_name, COUNT(*) AS actual_rows FROM attendance
  UNION ALL SELECT 'batches', COUNT(*) FROM batches
  UNION ALL SELECT 'contest_problems', COUNT(*) FROM contest_problems
  UNION ALL SELECT 'contests', COUNT(*) FROM contests
  UNION ALL SELECT 'courses', COUNT(*) FROM courses
  UNION ALL SELECT 'enrollments', COUNT(*) FROM enrollments
  UNION ALL SELECT 'operation_requests', COUNT(*) FROM operation_requests
  UNION ALL SELECT 'plagiarism_flags', COUNT(*) FROM plagiarism_flags
  UNION ALL SELECT 'problems', COUNT(*) FROM problems
  UNION ALL SELECT 'raw_student_import', COUNT(*) FROM raw_student_import
  UNION ALL SELECT 'regrade_requests', COUNT(*) FROM regrade_requests
  UNION ALL SELECT 'sessions', COUNT(*) FROM sessions
  UNION ALL SELECT 'students', COUNT(*) FROM students
  UNION ALL SELECT 'submissions', COUNT(*) FROM submissions
  UNION ALL SELECT 'test_cases', COUNT(*) FROM test_cases
  UNION ALL SELECT 'test_results', COUNT(*) FROM test_results
)
SELECT e.table_name, e.expected_csv_rows, a.actual_rows,
       CASE WHEN e.expected_csv_rows = a.actual_rows THEN 'PASS' ELSE 'FAIL' END AS import_count_check
FROM expected_counts e
JOIN actual_counts a ON e.table_name = a.table_name
ORDER BY e.table_name;
