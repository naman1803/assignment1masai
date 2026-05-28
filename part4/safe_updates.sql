-- Part 4 Task 1: Safe UPDATE Operations
-- DBMS target: SQLite
-- Safety rule: this script only modifies staging copies. Original imported tables are not changed.

DROP TABLE IF EXISTS stg_students;
DROP TABLE IF EXISTS stg_submissions;
DROP TABLE IF EXISTS stg_problems;
DROP TABLE IF EXISTS stg_regrade_requests;
DROP TABLE IF EXISTS stg_contests;
DROP TABLE IF EXISTS stg_operation_requests;

CREATE TABLE stg_students AS SELECT * FROM students;
CREATE TABLE stg_submissions AS SELECT * FROM submissions;
CREATE TABLE stg_problems AS SELECT * FROM problems;
CREATE TABLE stg_regrade_requests AS SELECT * FROM regrade_requests;
CREATE TABLE stg_contests AS SELECT * FROM contests;
CREATE TABLE stg_operation_requests AS SELECT * FROM operation_requests;

-- =========================================================
-- UPDATE 1: Correct invalid student enrollment status typo.
-- Actual issue: S0089 has enrollment_status = 'actve'.
-- Safe WHERE explanation: the WHERE clause targets one known student_id
-- and also checks the old invalid value, so no valid student row is changed.
-- =========================================================

SELECT student_id, full_name, enrollment_status
FROM stg_students
WHERE student_id = 'S0089';

UPDATE stg_students
SET enrollment_status = 'active'
WHERE student_id = 'S0089'
  AND enrollment_status = 'actve';

SELECT student_id, full_name, enrollment_status
FROM stg_students
WHERE student_id = 'S0089';

-- =========================================================
-- UPDATE 2: Fix negative submission score.
-- Actual issue: SUB000056 has score = -10.
-- Decision: scores cannot be negative, so floor the score to 0.
-- Safe WHERE explanation: the WHERE clause uses the exact submission_id
-- and verifies score is still negative before updating.
-- =========================================================

SELECT submission_id, student_id, problem_id, status, score
FROM stg_submissions
WHERE submission_id = 'SUB000056';

UPDATE stg_submissions
SET score = '0'
WHERE submission_id = 'SUB000056'
  AND CAST(score AS INTEGER) < 0;

SELECT submission_id, student_id, problem_id, status, score
FROM stg_submissions
WHERE submission_id = 'SUB000056';

-- =========================================================
-- UPDATE 3: Cap score above problem maximum.
-- Actual issue: SUB000103 has score = 999, while its problem max_score is lower.
-- Decision: cap score to the related problem max_score.
-- Safe WHERE explanation: the WHERE clause targets the exact submission_id
-- and only updates when the current score is greater than the linked max_score.
-- =========================================================

SELECT s.submission_id, s.problem_id, s.score, p.max_score
FROM stg_submissions s
JOIN stg_problems p ON p.problem_id = s.problem_id
WHERE s.submission_id = 'SUB000103';

UPDATE stg_submissions
SET score = (
    SELECT p.max_score
    FROM stg_problems p
    WHERE p.problem_id = stg_submissions.problem_id
)
WHERE submission_id = 'SUB000103'
  AND CAST(score AS INTEGER) > (
      SELECT CAST(p.max_score AS INTEGER)
      FROM stg_problems p
      WHERE p.problem_id = stg_submissions.problem_id
  );

SELECT s.submission_id, s.problem_id, s.score, p.max_score
FROM stg_submissions s
JOIN stg_problems p ON p.problem_id = s.problem_id
WHERE s.submission_id = 'SUB000103';

-- =========================================================
-- UPDATE 4: Clear impossible regrade resolved time.
-- Actual issue: RG0019 has resolved_at earlier than requested_at.
-- Decision: do not invent a new resolved timestamp; clear it for manual verification.
-- Safe WHERE explanation: the WHERE clause targets one request_id and confirms
-- the timestamp contradiction before changing the row.
-- =========================================================

SELECT request_id, submission_id, student_id, request_status, requested_at, resolved_at
FROM stg_regrade_requests
WHERE request_id = 'RG0019';

UPDATE stg_regrade_requests
SET resolved_at = ''
WHERE request_id = 'RG0019'
  AND resolved_at <> ''
  AND datetime(resolved_at) < datetime(requested_at);

SELECT request_id, submission_id, student_id, request_status, requested_at, resolved_at
FROM stg_regrade_requests
WHERE request_id = 'RG0019';

-- =========================================================
-- UPDATE 5: Correct invalid contest status synonym.
-- Actual issue: CT010 has contest_status = 'done'.
-- Decision: map done to completed.
-- Safe WHERE explanation: one contest_id and the original invalid value are required.
-- =========================================================

SELECT contest_id, contest_title, contest_status
FROM stg_contests
WHERE contest_id = 'CT010';

UPDATE stg_contests
SET contest_status = 'completed'
WHERE contest_id = 'CT010'
  AND contest_status = 'done';

SELECT contest_id, contest_title, contest_status
FROM stg_contests
WHERE contest_id = 'CT010';

-- =========================================================
-- UPDATE 6: Clear unsafe execution timestamp on rejected operation.
-- Actual issue: OP0011 is rejected but has executed_at before requested_at.
-- Decision: rejected requests should not have an executed timestamp.
-- Safe WHERE explanation: targets one operation_id, requires rejected status,
-- and confirms an execution timestamp exists.
-- =========================================================

SELECT operation_id, operation_type, target_table, target_record_id, approval_status, requested_at, executed_at
FROM stg_operation_requests
WHERE operation_id = 'OP0011';

UPDATE stg_operation_requests
SET executed_at = ''
WHERE operation_id = 'OP0011'
  AND approval_status = 'rejected'
  AND executed_at <> '';

SELECT operation_id, operation_type, target_table, target_record_id, approval_status, requested_at, executed_at
FROM stg_operation_requests
WHERE operation_id = 'OP0011';
