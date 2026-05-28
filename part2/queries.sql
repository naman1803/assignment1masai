-- CodeJudge DBMS Part 2 SQL Queries
-- Target DB: SQLite database created by load_sqlite_raw.py
-- Note: CSV columns are loaded as TEXT, so numeric/date comparisons use CAST() or datetime() where needed.

-- Q1. Active students
-- Purpose: List all active students with ID, name, email, batch, and admission date.
SELECT s.student_id, s.full_name AS name, s.email, b.batch_code AS batch, s.admission_date
FROM students s
LEFT JOIN batches b ON b.batch_id = s.batch_id
WHERE LOWER(TRIM(s.enrollment_status)) = 'active'
ORDER BY s.student_id;

-- Q2. Missing or invalid emails
-- Purpose: Find students whose email is blank, NULL, missing @/domain pattern, or contains spaces.
SELECT student_id, full_name AS name, email
FROM students
WHERE email IS NULL
   OR TRIM(email) = ''
   OR email NOT LIKE '%_@_%._%'
   OR email LIKE '% %'
ORDER BY student_id;

-- Q3. Easy or Medium problems
-- Purpose: List problems with difficulty Easy or Medium.
SELECT problem_id, problem_code, title, difficulty, max_score, is_active
FROM problems
WHERE difficulty IN ('Easy', 'Medium')
ORDER BY difficulty, problem_id;

-- Q4. Latest submissions
-- Purpose: Display the latest 20 submissions by submitted timestamp.
SELECT submission_id, student_id, problem_id, language, submitted_at, status, score
FROM submissions
ORDER BY datetime(submitted_at) DESC
LIMIT 20;

-- Q5. Unsuccessful submissions
-- Purpose: Find submissions where the status is not Accepted.
SELECT submission_id, student_id, problem_id, language, submitted_at, status, score
FROM submissions
WHERE status <> 'Accepted'
ORDER BY datetime(submitted_at) DESC, submission_id;

-- Q6. Submission details join
-- Purpose: Show each submission with student name, problem title, language, status, score, and submitted time.
SELECT sub.submission_id, stu.full_name AS student_name, p.title AS problem_title,
       sub.language, sub.status, CAST(sub.score AS INTEGER) AS score, sub.submitted_at
FROM submissions sub
JOIN students stu ON stu.student_id = sub.student_id
JOIN problems p ON p.problem_id = sub.problem_id
ORDER BY datetime(sub.submitted_at) DESC
LIMIT 50;

-- Q7. Students and enrollments
-- Purpose: Display all students and their enrollments, including students with no course enrollment.
SELECT s.student_id, s.full_name AS student_name, c.course_code, c.course_title,
       e.enrollment_status, e.enrolled_on
FROM students s
LEFT JOIN enrollments e ON e.student_id = s.student_id
LEFT JOIN courses c ON c.course_id = e.course_id
ORDER BY s.student_id, c.course_code;

-- Q8. Course enrollment counts
-- Purpose: Show each course with the number of distinct enrolled students.
SELECT c.course_id, c.course_code, c.course_title,
       COUNT(DISTINCT e.student_id) AS enrolled_students
FROM courses c
LEFT JOIN enrollments e ON e.course_id = c.course_id
GROUP BY c.course_id, c.course_code, c.course_title
ORDER BY enrolled_students DESC, c.course_code;

-- Q9. Test-case result details
-- Purpose: Display test-case results for submissions with problem title and student name.
SELECT tr.result_id, sub.submission_id, stu.full_name AS student_name, p.title AS problem_title,
       tc.case_no, tr.result_status, tr.awarded_points, tr.runtime_ms, tr.memory_kb
FROM test_results tr
JOIN submissions sub ON sub.submission_id = tr.submission_id
JOIN students stu ON stu.student_id = sub.student_id
JOIN problems p ON p.problem_id = sub.problem_id
JOIN test_cases tc ON tc.test_case_id = tr.test_case_id
ORDER BY sub.submission_id, CAST(tc.case_no AS INTEGER)
LIMIT 100;

-- Q10. Enrolled but no course submission
-- Purpose: Find students enrolled in a course but with no submission for any problem in that same course.
SELECT e.student_id, s.full_name AS student_name, c.course_code, c.course_title
FROM enrollments e
JOIN students s ON s.student_id = e.student_id
JOIN courses c ON c.course_id = e.course_id
WHERE NOT EXISTS (
    SELECT 1
    FROM submissions sub
    JOIN problems p ON p.problem_id = sub.problem_id
    WHERE sub.student_id = e.student_id
      AND p.course_id = e.course_id
)
ORDER BY e.student_id, c.course_code;

-- Q11. Submission counts by status
-- Purpose: Count submissions grouped by status.
SELECT status, COUNT(*) AS submission_count
FROM submissions
GROUP BY status
ORDER BY submission_count DESC;

-- Q12. Average score by problem
-- Purpose: Calculate average score and attempts for each problem.
SELECT p.problem_id, p.problem_code, p.title,
       ROUND(AVG(CAST(sub.score AS REAL)), 2) AS average_score,
       COUNT(sub.submission_id) AS attempts
FROM problems p
LEFT JOIN submissions sub ON sub.problem_id = p.problem_id
GROUP BY p.problem_id, p.problem_code, p.title
ORDER BY average_score DESC;

-- Q13. Students with more than 10 submissions
-- Purpose: Find students with more than 10 submissions.
SELECT s.student_id, s.full_name AS student_name, COUNT(sub.submission_id) AS submission_count
FROM students s
JOIN submissions sub ON sub.student_id = s.student_id
GROUP BY s.student_id, s.full_name
HAVING COUNT(sub.submission_id) > 10
ORDER BY submission_count DESC, s.student_id;

-- Q14. Low success-rate problems
-- Purpose: Find problems with success rate below 40%.
SELECT p.problem_id, p.problem_code, p.title,
       COUNT(sub.submission_id) AS total_attempts,
       SUM(CASE WHEN sub.status = 'Accepted' THEN 1 ELSE 0 END) AS accepted_attempts,
       ROUND(100.0 * SUM(CASE WHEN sub.status = 'Accepted' THEN 1 ELSE 0 END) / COUNT(sub.submission_id), 2) AS success_rate_percent
FROM problems p
JOIN submissions sub ON sub.problem_id = p.problem_id
GROUP BY p.problem_id, p.problem_code, p.title
HAVING COUNT(sub.submission_id) > 0
   AND (1.0 * SUM(CASE WHEN sub.status = 'Accepted' THEN 1 ELSE 0 END) / COUNT(sub.submission_id)) < 0.40
ORDER BY success_rate_percent ASC, total_attempts DESC;

-- Q15. Top 10 attempted problems
-- Purpose: Find the top 10 most attempted problems.
SELECT p.problem_id, p.problem_code, p.title, COUNT(sub.submission_id) AS attempts
FROM problems p
JOIN submissions sub ON sub.problem_id = p.problem_id
GROUP BY p.problem_id, p.problem_code, p.title
ORDER BY attempts DESC, p.problem_id
LIMIT 10;

-- Q16. Above overall average students
-- Purpose: Find students whose average score is greater than the overall submission average.
SELECT s.student_id, s.full_name AS student_name,
       ROUND(AVG(CAST(sub.score AS REAL)), 2) AS student_average_score
FROM students s
JOIN submissions sub ON sub.student_id = s.student_id
GROUP BY s.student_id, s.full_name
HAVING AVG(CAST(sub.score AS REAL)) > (
    SELECT AVG(CAST(score AS REAL)) FROM submissions
)
ORDER BY student_average_score DESC;

-- Q17. Never-attempted problems
-- Purpose: Find problems that have never been attempted.
SELECT p.problem_id, p.problem_code, p.title, p.difficulty
FROM problems p
LEFT JOIN submissions sub ON sub.problem_id = p.problem_id
WHERE sub.submission_id IS NULL
ORDER BY p.problem_id;

-- Q18. Enrolled but never submitted
-- Purpose: Find enrolled students who never submitted any solution.
SELECT DISTINCT s.student_id, s.full_name AS student_name, s.email
FROM students s
JOIN enrollments e ON e.student_id = s.student_id
WHERE NOT EXISTS (
    SELECT 1
    FROM submissions sub
    WHERE sub.student_id = s.student_id
)
ORDER BY s.student_id;

-- Q19. Python and Java submitters
-- Purpose: Find students who submitted solutions in both Python and Java.
SELECT s.student_id, s.full_name AS student_name
FROM students s
WHERE s.student_id IN (
    SELECT student_id FROM submissions WHERE language = 'Python'
)
AND s.student_id IN (
    SELECT student_id FROM submissions WHERE language = 'Java'
)
ORDER BY s.student_id;

-- Q20. Second-highest score for P0001
-- Purpose: Find the second-highest distinct score for selected problem P0001.
SELECT MAX(CAST(score AS INTEGER)) AS second_highest_score
FROM submissions
WHERE problem_id = 'P0001'
  AND CAST(score AS INTEGER) < (
      SELECT MAX(CAST(score AS INTEGER))
      FROM submissions
      WHERE problem_id = 'P0001'
  );

