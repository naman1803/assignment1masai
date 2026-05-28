-- Part 3 Tasks 2 and 3: Primary Key, Uniqueness, and Relationship Audit
-- Each query returns only failing rows. Empty result means PASS for that check.

-- TASK 2: PRIMARY KEY AND UNIQUENESS AUDIT

-- Duplicate intended primary key values.
SELECT 'submissions' AS table_name, submission_id AS key_value, COUNT(*) AS duplicate_count
FROM submissions
GROUP BY submission_id
HAVING COUNT(*) > 1;

-- Generic primary key duplicate checks for other single-column identifiers.
SELECT 'students' AS table_name, student_id AS key_value, COUNT(*) AS duplicate_count FROM students GROUP BY student_id HAVING COUNT(*) > 1
UNION ALL SELECT 'batches', batch_id, COUNT(*) FROM batches GROUP BY batch_id HAVING COUNT(*) > 1
UNION ALL SELECT 'courses', course_id, COUNT(*) FROM courses GROUP BY course_id HAVING COUNT(*) > 1
UNION ALL SELECT 'enrollments', enrollment_id, COUNT(*) FROM enrollments GROUP BY enrollment_id HAVING COUNT(*) > 1
UNION ALL SELECT 'problems', problem_id, COUNT(*) FROM problems GROUP BY problem_id HAVING COUNT(*) > 1
UNION ALL SELECT 'test_cases', test_case_id, COUNT(*) FROM test_cases GROUP BY test_case_id HAVING COUNT(*) > 1
UNION ALL SELECT 'contests', contest_id, COUNT(*) FROM contests GROUP BY contest_id HAVING COUNT(*) > 1
UNION ALL SELECT 'test_results', result_id, COUNT(*) FROM test_results GROUP BY result_id HAVING COUNT(*) > 1
UNION ALL SELECT 'sessions', session_id, COUNT(*) FROM sessions GROUP BY session_id HAVING COUNT(*) > 1
UNION ALL SELECT 'attendance', attendance_id, COUNT(*) FROM attendance GROUP BY attendance_id HAVING COUNT(*) > 1
UNION ALL SELECT 'regrade_requests', request_id, COUNT(*) FROM regrade_requests GROUP BY request_id HAVING COUNT(*) > 1
UNION ALL SELECT 'plagiarism_flags', flag_id, COUNT(*) FROM plagiarism_flags GROUP BY flag_id HAVING COUNT(*) > 1
UNION ALL SELECT 'operation_requests', operation_id, COUNT(*) FROM operation_requests GROUP BY operation_id HAVING COUNT(*) > 1;

-- Duplicate candidate keys.
SELECT 'students.roll_number' AS check_name, roll_number AS key_value, COUNT(*) AS duplicate_count
FROM students
WHERE TRIM(roll_number) <> ''
GROUP BY roll_number
HAVING COUNT(*) > 1;

SELECT 'students.email' AS check_name, LOWER(TRIM(email)) AS key_value, COUNT(*) AS duplicate_count
FROM students
WHERE TRIM(email) <> ''
GROUP BY LOWER(TRIM(email))
HAVING COUNT(*) > 1;

SELECT 'courses.course_code' AS check_name, course_code AS key_value, COUNT(*) AS duplicate_count
FROM courses
GROUP BY course_code
HAVING COUNT(*) > 1;

SELECT 'problems.problem_code' AS check_name, problem_code AS key_value, COUNT(*) AS duplicate_count
FROM problems
GROUP BY problem_code
HAVING COUNT(*) > 1;

-- Duplicate enrollment records.
SELECT student_id, course_id, COUNT(*) AS duplicate_count, GROUP_CONCAT(enrollment_id) AS enrollment_ids
FROM enrollments
GROUP BY student_id, course_id
HAVING COUNT(*) > 1;

-- Duplicate contest-problem records.
SELECT contest_id, problem_id, COUNT(*) AS duplicate_count
FROM contest_problems
GROUP BY contest_id, problem_id
HAVING COUNT(*) > 1;

-- Duplicate test-case records within a problem.
SELECT problem_id, case_no, COUNT(*) AS duplicate_count, GROUP_CONCAT(test_case_id) AS test_case_ids
FROM test_cases
GROUP BY problem_id, case_no
HAVING COUNT(*) > 1;

-- Duplicate test-result records.
SELECT submission_id, test_case_id, COUNT(*) AS duplicate_count, GROUP_CONCAT(result_id) AS result_ids
FROM test_results
GROUP BY submission_id, test_case_id
HAVING COUNT(*) > 1;

-- Duplicate attendance records.
SELECT session_id, student_id, COUNT(*) AS duplicate_count, GROUP_CONCAT(attendance_id) AS attendance_ids
FROM attendance
GROUP BY session_id, student_id
HAVING COUNT(*) > 1;

-- TASK 3: FOREIGN KEY AND RELATIONSHIP AUDIT

-- Students linked to missing batches.
SELECT s.* FROM students s
LEFT JOIN batches b ON s.batch_id = b.batch_id
WHERE TRIM(s.batch_id) <> '' AND b.batch_id IS NULL;

-- Enrollments linked to missing students.
SELECT e.* FROM enrollments e
LEFT JOIN students s ON e.student_id = s.student_id
WHERE s.student_id IS NULL;

-- Enrollments linked to missing courses.
SELECT e.* FROM enrollments e
LEFT JOIN courses c ON e.course_id = c.course_id
WHERE c.course_id IS NULL;

-- Problems linked to missing courses.
SELECT p.* FROM problems p
LEFT JOIN courses c ON p.course_id = c.course_id
WHERE c.course_id IS NULL;

-- Test cases linked to missing problems.
SELECT tc.* FROM test_cases tc
LEFT JOIN problems p ON tc.problem_id = p.problem_id
WHERE p.problem_id IS NULL;

-- Contests linked to missing courses.
SELECT ct.* FROM contests ct
LEFT JOIN courses c ON ct.course_id = c.course_id
WHERE c.course_id IS NULL;

-- Contest-problem mappings linked to missing contests.
SELECT cp.* FROM contest_problems cp
LEFT JOIN contests ct ON cp.contest_id = ct.contest_id
WHERE ct.contest_id IS NULL;

-- Contest-problem mappings linked to missing problems.
SELECT cp.* FROM contest_problems cp
LEFT JOIN problems p ON cp.problem_id = p.problem_id
WHERE p.problem_id IS NULL;

-- Submissions linked to missing students.
SELECT sub.* FROM submissions sub
LEFT JOIN students s ON sub.student_id = s.student_id
WHERE s.student_id IS NULL;

-- Submissions linked to missing problems.
SELECT sub.* FROM submissions sub
LEFT JOIN problems p ON sub.problem_id = p.problem_id
WHERE p.problem_id IS NULL;

-- Submissions linked to missing contests. Blank contest_id is allowed for practice submissions.
SELECT sub.* FROM submissions sub
LEFT JOIN contests ct ON sub.contest_id = ct.contest_id
WHERE TRIM(sub.contest_id) <> '' AND ct.contest_id IS NULL;

-- Test results linked to missing submissions.
SELECT tr.* FROM test_results tr
LEFT JOIN submissions sub ON tr.submission_id = sub.submission_id
WHERE sub.submission_id IS NULL;

-- Test results linked to missing test cases.
SELECT tr.* FROM test_results tr
LEFT JOIN test_cases tc ON tr.test_case_id = tc.test_case_id
WHERE tc.test_case_id IS NULL;

-- Sessions linked to missing courses.
SELECT ses.* FROM sessions ses
LEFT JOIN courses c ON ses.course_id = c.course_id
WHERE c.course_id IS NULL;

-- Attendance linked to missing sessions.
SELECT a.* FROM attendance a
LEFT JOIN sessions ses ON a.session_id = ses.session_id
WHERE ses.session_id IS NULL;

-- Attendance linked to missing students.
SELECT a.* FROM attendance a
LEFT JOIN students s ON a.student_id = s.student_id
WHERE s.student_id IS NULL;

-- Regrade requests linked to missing submissions.
SELECT r.* FROM regrade_requests r
LEFT JOIN submissions sub ON r.submission_id = sub.submission_id
WHERE sub.submission_id IS NULL;

-- Regrade requests linked to missing students.
SELECT r.* FROM regrade_requests r
LEFT JOIN students s ON r.student_id = s.student_id
WHERE s.student_id IS NULL;

-- Plagiarism flags linked to missing source submission.
SELECT pf.* FROM plagiarism_flags pf
LEFT JOIN submissions sub ON pf.submission_id = sub.submission_id
WHERE sub.submission_id IS NULL;

-- Plagiarism flags linked to missing matched submission.
SELECT pf.* FROM plagiarism_flags pf
LEFT JOIN submissions sub ON pf.matched_submission_id = sub.submission_id
WHERE sub.submission_id IS NULL;
