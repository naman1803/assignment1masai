-- Part 4 Task 2: Safe DELETE Operations
-- DBMS target: SQLite
-- Safety rule: deletes are performed only against staging copies.

DROP TABLE IF EXISTS stg_submissions_for_delete;
DROP TABLE IF EXISTS stg_attendance_for_delete;

CREATE TABLE stg_submissions_for_delete AS SELECT * FROM submissions;
CREATE TABLE stg_attendance_for_delete AS SELECT * FROM attendance;

-- =========================================================
-- DELETE 1: Remove duplicate staging submission rows for duplicate submission_id.
-- Actual issue: SUB000701 appears more than once in the raw import.
-- Decision: in staging, keep the first physical row and remove later duplicate copies.
-- Safe DELETE explanation: the DELETE is limited to rows with submission_id = 'SUB000701'
-- and only deletes rowids greater than the minimum rowid for that exact submission_id.
-- It cannot delete other submissions.
-- =========================================================

SELECT rowid, submission_id, student_id, problem_id, contest_id, language, submitted_at, status, score
FROM stg_submissions_for_delete
WHERE submission_id = 'SUB000701'
ORDER BY rowid;

DELETE FROM stg_submissions_for_delete
WHERE submission_id = 'SUB000701'
  AND rowid NOT IN (
      SELECT MIN(rowid)
      FROM stg_submissions_for_delete
      WHERE submission_id = 'SUB000701'
  );

SELECT rowid, submission_id, student_id, problem_id, contest_id, language, submitted_at, status, score
FROM stg_submissions_for_delete
WHERE submission_id = 'SUB000701'
ORDER BY rowid;

-- =========================================================
-- DELETE 2: Remove orphan attendance row from staging after verification.
-- Actual issue: A000032 points to missing session_id = 'SES9999'.
-- Decision: attendance without a real session cannot be used in attendance reports.
-- Safe DELETE explanation: the DELETE targets one known attendance_id and additionally
-- verifies that its session_id does not exist in the sessions table.
-- =========================================================

SELECT a.attendance_id, a.session_id, a.student_id, a.attendance_status, a.marked_at
FROM stg_attendance_for_delete a
LEFT JOIN sessions s ON s.session_id = a.session_id
WHERE a.attendance_id = 'A000032'
  AND s.session_id IS NULL;

DELETE FROM stg_attendance_for_delete
WHERE attendance_id = 'A000032'
  AND session_id NOT IN (SELECT session_id FROM sessions);

SELECT a.attendance_id, a.session_id, a.student_id, a.attendance_status, a.marked_at
FROM stg_attendance_for_delete a
LEFT JOIN sessions s ON s.session_id = a.session_id
WHERE a.attendance_id = 'A000032';

-- Note: Other orphan or duplicate records may require correction or manual verification
-- instead of deletion. For example, a duplicate enrollment could represent an accidental
-- duplicate row, but it should be reviewed before deletion if it has audit value.
