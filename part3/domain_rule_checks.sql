-- Part 3 Task 4: Domain and Rule Validation
-- Each query returns records that violate a rule.

-- Negative submission scores.
SELECT * FROM submissions WHERE CAST(score AS INTEGER) < 0;

-- Submission scores greater than the problem maximum score.
SELECT sub.submission_id, sub.student_id, sub.problem_id, sub.score, p.max_score
FROM submissions sub
JOIN problems p ON sub.problem_id = p.problem_id
WHERE CAST(sub.score AS INTEGER) > CAST(p.max_score AS INTEGER);

-- Negative or zero test case points.
SELECT * FROM test_cases WHERE CAST(points AS INTEGER) <= 0;

-- Awarded points lower than 0 or greater than the test case point value.
SELECT tr.result_id, tr.submission_id, tr.test_case_id, tr.awarded_points, tc.points
FROM test_results tr
JOIN test_cases tc ON tr.test_case_id = tc.test_case_id
WHERE CAST(tr.awarded_points AS INTEGER) < 0
   OR CAST(tr.awarded_points AS INTEGER) > CAST(tc.points AS INTEGER);

-- Invalid difficulty values.
SELECT * FROM problems WHERE difficulty NOT IN ('Easy','Medium','Hard');

-- Invalid submission statuses.
SELECT * FROM submissions
WHERE status NOT IN ('Accepted','Wrong Answer','Runtime Error','Compilation Error','Time Limit Exceeded');

-- Invalid programming languages under the assignment-approved list.
SELECT language, COUNT(*) AS invalid_language_count
FROM submissions
WHERE language NOT IN ('Python','Java','C','C++','JavaScript')
GROUP BY language;

-- Invalid test-result statuses.
SELECT result_status, COUNT(*) AS invalid_status_count
FROM test_results
WHERE result_status NOT IN ('Passed','Failed','Runtime Error','Time Limit Exceeded')
GROUP BY result_status;

-- Invalid attendance statuses.
SELECT * FROM attendance
WHERE attendance_status NOT IN ('present','absent','late','excused');

-- Invalid contest statuses.
SELECT * FROM contests
WHERE contest_status NOT IN ('draft','published','scheduled','completed','cancelled');

-- Invalid regrade request states.
SELECT request_status, COUNT(*) AS invalid_request_status_count
FROM regrade_requests
WHERE request_status NOT IN ('open','approved','rejected','resolved')
GROUP BY request_status;

-- Invalid operation request states.
SELECT * FROM operation_requests
WHERE approval_status NOT IN ('pending','approved','rejected');

-- Invalid plagiarism flag statuses.
SELECT flag_status, COUNT(*) AS invalid_flag_status_count
FROM plagiarism_flags
WHERE flag_status NOT IN ('new','under_review','confirmed','dismissed','cleared')
GROUP BY flag_status;

-- Similarity score outside 0 to 100.
SELECT * FROM plagiarism_flags
WHERE CAST(similarity_score AS REAL) < 0 OR CAST(similarity_score AS REAL) > 100;

-- Contest end time before start time.
SELECT * FROM contests
WHERE datetime(end_time) < datetime(start_time);

-- Regrade resolved time before requested time.
SELECT * FROM regrade_requests
WHERE TRIM(resolved_at) <> '' AND datetime(resolved_at) < datetime(requested_at);

-- Operation executed time before requested time.
SELECT * FROM operation_requests
WHERE TRIM(executed_at) <> '' AND datetime(executed_at) < datetime(requested_at);

-- Submission timestamp before enrollment date for the course that owns the problem.
SELECT sub.submission_id, sub.student_id, sub.problem_id, p.course_id,
       e.enrolled_on, sub.submitted_at
FROM submissions sub
JOIN problems p ON sub.problem_id = p.problem_id
JOIN enrollments e ON e.student_id = sub.student_id AND e.course_id = p.course_id
WHERE datetime(sub.submitted_at) < datetime(e.enrolled_on);

-- Mandatory blank or NULL values, summarized.
SELECT 'students.email' AS column_name, COUNT(*) AS bad_rows FROM students WHERE email IS NULL OR TRIM(email) = ''
UNION ALL SELECT 'students.batch_id', COUNT(*) FROM students WHERE batch_id IS NULL OR TRIM(batch_id) = ''
UNION ALL SELECT 'operation_requests.target_record_id', COUNT(*) FROM operation_requests WHERE target_record_id IS NULL OR TRIM(target_record_id) = '';

-- Invalid student email format. SQLite has no built-in regex, so this catches blanks and emails without @ or dot after @.
SELECT * FROM students
WHERE TRIM(email) = ''
   OR email NOT LIKE '%_@_%._%';

-- Raw import invalid email format.
SELECT * FROM raw_student_import
WHERE TRIM(email) = ''
   OR email NOT LIKE '%_@_%._%';

-- Invalid student enrollment status typo.
SELECT * FROM students
WHERE enrollment_status NOT IN ('active','inactive','dropped','graduated');
