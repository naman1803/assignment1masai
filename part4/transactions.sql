-- Part 4 Task 3: Transaction Scenarios
-- DBMS target: SQLite
-- Safety rule: all transaction work is performed on staging tables.

DROP TABLE IF EXISTS txn_students;
DROP TABLE IF EXISTS txn_enrollments;
DROP TABLE IF EXISTS txn_submissions;
DROP TABLE IF EXISTS txn_test_results;
DROP TABLE IF EXISTS txn_regrade_requests;
DROP TABLE IF EXISTS txn_operation_requests;

CREATE TABLE txn_students AS SELECT * FROM students;
CREATE TABLE txn_enrollments AS SELECT * FROM enrollments;
CREATE TABLE txn_submissions AS SELECT * FROM submissions;
CREATE TABLE txn_test_results AS SELECT * FROM test_results;
CREATE TABLE txn_regrade_requests AS SELECT * FROM regrade_requests;
CREATE TABLE txn_operation_requests AS SELECT * FROM operation_requests;

-- =========================================================
-- Scenario 1: Student submits a solution and related test-result rows are inserted.
-- Transaction outcome: COMMIT.
-- Expected final state: new submission SUBTXN001 and two test result rows remain in staging.
-- Atomic unit: submission header + test-result details.
-- =========================================================

BEGIN TRANSACTION;

INSERT INTO txn_submissions
(submission_id, student_id, problem_id, contest_id, language, submitted_at, status, score, runtime_ms)
VALUES
('SUBTXN001', 'S0001', 'P0001', 'CT001', 'Python', '2026-05-28 10:00:00', 'accepted', '20', '120');

INSERT INTO txn_test_results
(result_id, submission_id, test_case_id, result_status, runtime_ms, memory_kb, awarded_points)
VALUES
('RTXN001', 'SUBTXN001', 'TC00001', 'passed', '50', '2048', '10'),
('RTXN002', 'SUBTXN001', 'TC00002', 'passed', '70', '2056', '10');

SELECT submission_id, student_id, problem_id, status, score
FROM txn_submissions
WHERE submission_id = 'SUBTXN001';

SELECT result_id, submission_id, test_case_id, result_status, awarded_points
FROM txn_test_results
WHERE submission_id = 'SUBTXN001';

COMMIT;

SELECT submission_id, student_id, problem_id, status, score
FROM txn_submissions
WHERE submission_id = 'SUBTXN001';

-- =========================================================
-- Scenario 2: Course enrollment is attempted, then rolled back due to invalid condition.
-- Transaction outcome: ROLLBACK.
-- Expected final state: enrollment ETXN001 does not exist after rollback.
-- Reason: course_id C999 does not exist in the courses table.
-- =========================================================

BEGIN TRANSACTION;

INSERT INTO txn_enrollments
(enrollment_id, student_id, course_id, enrolled_on, enrollment_status, final_grade)
VALUES
('ETXN001', 'S0002', 'C999', '2026-05-28', 'active', '');

SELECT e.enrollment_id, e.student_id, e.course_id, c.course_id AS matched_course_id
FROM txn_enrollments e
LEFT JOIN courses c ON c.course_id = e.course_id
WHERE e.enrollment_id = 'ETXN001';

-- Invalid condition found: matched_course_id is NULL, so the transaction is cancelled.
ROLLBACK;

SELECT enrollment_id, student_id, course_id
FROM txn_enrollments
WHERE enrollment_id = 'ETXN001';

-- =========================================================
-- Scenario 3: Regrade request resolution with SAVEPOINT and partial rollback.
-- Transaction outcome: COMMIT after rolling back only an unsafe operation log update.
-- Expected final state:
--   - RG0001 becomes resolved.
--   - The linked submission score is corrected safely.
--   - The unsafe operation request change is undone by SAVEPOINT rollback.
-- =========================================================

BEGIN TRANSACTION;

SELECT request_id, submission_id, student_id, request_status, resolved_at
FROM txn_regrade_requests
WHERE request_id = 'RG0001';

SELECT submission_id, score, status
FROM txn_submissions
WHERE submission_id = (SELECT submission_id FROM txn_regrade_requests WHERE request_id = 'RG0001');

UPDATE txn_regrade_requests
SET request_status = 'approved',
    resolved_at = '2026-05-28 11:00:00'
WHERE request_id = 'RG0001'
  AND request_status IN ('pending', 'open', 'under_review');

UPDATE txn_submissions
SET score = CAST(score AS INTEGER) + 5
WHERE submission_id = (SELECT submission_id FROM txn_regrade_requests WHERE request_id = 'RG0001')
  AND CAST(score AS INTEGER) + 5 <= 100;

SAVEPOINT unsafe_operation_log;

-- This operation-log change is intentionally treated as unsafe because OP0011 is rejected.
UPDATE txn_operation_requests
SET approval_status = 'approved',
    executed_at = '2026-05-28 11:05:00'
WHERE operation_id = 'OP0011';

SELECT operation_id, approval_status, executed_at
FROM txn_operation_requests
WHERE operation_id = 'OP0011';

-- Partial rollback: undo only the unsafe operation-log change, keep regrade and score changes.
ROLLBACK TO unsafe_operation_log;
RELEASE unsafe_operation_log;

SELECT operation_id, approval_status, executed_at
FROM txn_operation_requests
WHERE operation_id = 'OP0011';

COMMIT;

SELECT request_id, submission_id, student_id, request_status, resolved_at
FROM txn_regrade_requests
WHERE request_id = 'RG0001';

SELECT submission_id, score, status
FROM txn_submissions
WHERE submission_id = (SELECT submission_id FROM txn_regrade_requests WHERE request_id = 'RG0001');
