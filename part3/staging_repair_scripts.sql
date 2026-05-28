-- Part 3 Task 6: Safe Repair Scripts on Staging Tables
-- This script repairs staging copies only. It does not modify the raw imported tables.

DROP TABLE IF EXISTS stg_students;
DROP TABLE IF EXISTS stg_submissions;
DROP TABLE IF EXISTS stg_problems;
DROP TABLE IF EXISTS stg_contests;
DROP TABLE IF EXISTS stg_attendance;
DROP TABLE IF EXISTS stg_regrade_requests;
DROP TABLE IF EXISTS stg_operation_requests;
DROP TABLE IF EXISTS stg_test_cases;
DROP TABLE IF EXISTS stg_test_results;
DROP TABLE IF EXISTS stg_plagiarism_flags;
DROP TABLE IF EXISTS rejected_orphan_records;

CREATE TABLE stg_students AS SELECT * FROM students;
CREATE TABLE stg_submissions AS SELECT * FROM submissions;
CREATE TABLE stg_problems AS SELECT * FROM problems;
CREATE TABLE stg_contests AS SELECT * FROM contests;
CREATE TABLE stg_attendance AS SELECT * FROM attendance;
CREATE TABLE stg_regrade_requests AS SELECT * FROM regrade_requests;
CREATE TABLE stg_operation_requests AS SELECT * FROM operation_requests;
CREATE TABLE stg_test_cases AS SELECT * FROM test_cases;
CREATE TABLE stg_test_results AS SELECT * FROM test_results;
CREATE TABLE stg_plagiarism_flags AS SELECT * FROM plagiarism_flags;

CREATE TABLE rejected_orphan_records (
  source_table TEXT,
  source_id TEXT,
  issue_type TEXT,
  repair_decision TEXT,
  moved_at TEXT DEFAULT CURRENT_TIMESTAMP
);

-- Repair 1: student status typo. Decision: correct obvious typo actve -> active.
SELECT * FROM stg_students WHERE student_id = 'S0089';
UPDATE stg_students SET enrollment_status = 'active' WHERE student_id = 'S0089' AND enrollment_status = 'actve';
SELECT * FROM stg_students WHERE student_id = 'S0089';

-- Repair 2: negative submission score. Decision: score floor is 0.
SELECT * FROM stg_submissions WHERE submission_id = 'SUB000056';
UPDATE stg_submissions SET score = '0' WHERE submission_id = 'SUB000056' AND CAST(score AS INTEGER) < 0;
SELECT * FROM stg_submissions WHERE submission_id = 'SUB000056';

-- Repair 3: score greater than problem max. Decision: cap to max_score.
SELECT s.submission_id, s.problem_id, s.score, p.max_score
FROM stg_submissions s JOIN stg_problems p ON s.problem_id = p.problem_id
WHERE s.submission_id = 'SUB000103';
UPDATE stg_submissions
SET score = (
  SELECT p.max_score FROM stg_problems p WHERE p.problem_id = stg_submissions.problem_id
)
WHERE submission_id = 'SUB000103'
  AND CAST(score AS INTEGER) > (
    SELECT CAST(p.max_score AS INTEGER) FROM stg_problems p WHERE p.problem_id = stg_submissions.problem_id
  );
SELECT s.submission_id, s.problem_id, s.score, p.max_score
FROM stg_submissions s JOIN stg_problems p ON s.problem_id = p.problem_id
WHERE s.submission_id = 'SUB000103';

-- Repair 4: invalid difficulty Very Hard. Decision: map to Hard and flag for instructor review in the plan.
SELECT * FROM stg_problems WHERE problem_id = 'P0010';
UPDATE stg_problems SET difficulty = 'Hard' WHERE problem_id = 'P0010' AND difficulty = 'Very Hard';
SELECT * FROM stg_problems WHERE problem_id = 'P0010';

-- Repair 5: contest status synonym. Decision: done means completed.
SELECT * FROM stg_contests WHERE contest_id = 'CT010';
UPDATE stg_contests SET contest_status = 'completed' WHERE contest_id = 'CT010' AND contest_status = 'done';
SELECT * FROM stg_contests WHERE contest_id = 'CT010';

-- Repair 6: attendance status synonym. Decision: joined means present.
SELECT * FROM stg_attendance WHERE attendance_id = 'A000046';
UPDATE stg_attendance SET attendance_status = 'present' WHERE attendance_id = 'A000046' AND attendance_status = 'joined';
SELECT * FROM stg_attendance WHERE attendance_id = 'A000046';

-- Repair 7: resolved before requested. Decision: clear resolved_at for manual verification instead of inventing a date.
SELECT * FROM stg_regrade_requests WHERE request_id = 'RG0019';
UPDATE stg_regrade_requests SET resolved_at = '' WHERE request_id = 'RG0019' AND datetime(resolved_at) < datetime(requested_at);
SELECT * FROM stg_regrade_requests WHERE request_id = 'RG0019';

-- Repair 8: rejected operation with execution timestamp before request. Decision: clear executed_at.
SELECT * FROM stg_operation_requests WHERE operation_id = 'OP0011';
UPDATE stg_operation_requests SET executed_at = '' WHERE operation_id = 'OP0011' AND approval_status = 'rejected';
SELECT * FROM stg_operation_requests WHERE operation_id = 'OP0011';

-- Repair 9: negative test case points and dependent negative awarded points. Decision: set both to 0.
SELECT * FROM stg_test_cases WHERE test_case_id = 'TC00034';
SELECT result_id, submission_id, test_case_id, awarded_points FROM stg_test_results WHERE test_case_id = 'TC00034' AND CAST(awarded_points AS INTEGER) < 0;
UPDATE stg_test_cases SET points = '0' WHERE test_case_id = 'TC00034' AND CAST(points AS INTEGER) < 0;
UPDATE stg_test_results SET awarded_points = '0' WHERE test_case_id = 'TC00034' AND CAST(awarded_points AS INTEGER) < 0;
SELECT * FROM stg_test_cases WHERE test_case_id = 'TC00034';
SELECT result_id, submission_id, test_case_id, awarded_points FROM stg_test_results WHERE test_case_id = 'TC00034' AND CAST(awarded_points AS INTEGER) < 0;

-- Repair 10: similarity percentage above 100. Decision: cap to 100 and keep for manual review.
SELECT * FROM stg_plagiarism_flags WHERE flag_id = 'PF0015';
UPDATE stg_plagiarism_flags SET similarity_score = '100.0' WHERE flag_id = 'PF0015' AND CAST(similarity_score AS REAL) > 100;
SELECT * FROM stg_plagiarism_flags WHERE flag_id = 'PF0015';

-- Rejected/staging examples for orphan rows. Decision: do not delete; log them for manual review.
INSERT INTO rejected_orphan_records(source_table, source_id, issue_type, repair_decision)
SELECT 'submissions', submission_id, 'missing student', 'manual review before load to clean schema'
FROM stg_submissions
WHERE student_id NOT IN (SELECT student_id FROM stg_students);

INSERT INTO rejected_orphan_records(source_table, source_id, issue_type, repair_decision)
SELECT 'submissions', submission_id, 'missing problem', 'manual review before load to clean schema'
FROM stg_submissions
WHERE problem_id NOT IN (SELECT problem_id FROM stg_problems);

INSERT INTO rejected_orphan_records(source_table, source_id, issue_type, repair_decision)
SELECT 'test_results', result_id, 'missing submission', 'manual review before load to clean schema'
FROM stg_test_results
WHERE submission_id NOT IN (SELECT submission_id FROM stg_submissions);

SELECT * FROM rejected_orphan_records ORDER BY source_table, source_id;
