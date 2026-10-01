-- 1. READ UNCOMMITTED (Uncommitted Read)

-- Session 1:
-- Start the transaction
UPDATE DOCTOR SET Calificare = 'stagiar' WHERE ID_Doctor = 1;
-- We do not COMMIT yet

-- Session 2 (hypothetically set to READ UNCOMMITTED):
-- SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED; -- Hypothetical
SELECT Calificare FROM DOCTOR WHERE ID_Doctor = 1;
-- Would return 'stagiar' (uncommitted read)

-- Session 1 continues:
ROLLBACK; -- Undo the change


-- 2. READ COMMITTED (Committed Read)
-- a. Example (Non-Repeatable Read - as demonstrated previously):

-- Session 1:
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
-- Initial read
SELECT Telefon FROM PACIENT WHERE ID_Pacient = 1; 
-- Returns '0700001111'

-- Session 2:
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
UPDATE PACIENT SET Telefon = '0700009999' WHERE ID_Pacient = 1;
COMMIT;

-- Session 1:
-- Second read
SELECT Telefon FROM PACIENT WHERE ID_Pacient = 1;
COMMIT;


-- b. Example (Phantom Read - as demonstrated previously):

-- Session 1:
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
-- Count the patients named 'Popa'
SELECT COUNT(*) FROM PACIENT WHERE Nume = 'Popa';
-- Returns 1

-- Session 2:
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
INSERT INTO PACIENT (ID_Pacient, CNP, Nume, Prenume, Telefon, Adresa, Data_nasterii, Istoric_medical) 
VALUES (seq_pacient_id.NEXTVAL, '1900101123000', 'Popa', 'Mihai', '0700008888', 'Str. Noua 1', TO_DATE('1990-01-01', 'YYYY-MM-DD'), TO_CLOB('sanatos'));
COMMIT;

-- Session 1:
-- Count the patients named 'Popa' again
SELECT COUNT(*) FROM PACIENT WHERE Nume = 'Popa';
-- Will return 2 (a phantom appeared).
COMMIT;


-- 3. REPEATABLE READ (Repeatable Read)
-- Hypothetical example (standard REPEATABLE READ - if it were supported with write capability):

-- Session 1 - set to REPEATABLE READ (hypothetical):
-- SET TRANSACTION ISOLATION LEVEL REPEATABLE READ; -- Hypothetical
-- Read 1
SELECT Calificare FROM DOCTOR WHERE ID_Doctor = 2;
-- Returns 'sef sectie' (head of department)
-- Read 2 (number of doctors in department 2)
SELECT COUNT(*) FROM DOCTOR WHERE ID_Departament = 2;
-- Returns 1

-- Session 2 - READ COMMITTED:
UPDATE DOCTOR SET Calificare = 'profesor' WHERE ID_Doctor = 2;
INSERT INTO DOCTOR (ID_Doctor, ID_Departament, Calificare, Nume, Prenume, Telefon, Mail) 
VALUES (seq_doctor_id.NEXTVAL, 2, 'asistent univ.', 'Marinescu', 'Vlad', '0700000008', 'vlad.m@email.com');
COMMIT;

-- Session 1:
-- Read 3
SELECT Calificare FROM DOCTOR WHERE ID_Doctor = 2;
-- Returns 'sef sectie' (Non-Repeatable Read prevented)
-- Read 4
SELECT COUNT(*) FROM DOCTOR WHERE ID_Departament = 2;
-- Returns 2 (Phantom Read allowed, because Session 2 inserted a new doctor in department 2)
-- COMMIT;


-- 4. SERIALIZABLE (Serializable)
-- Example (Preventing Phantom Read and write conflict - as demonstrated previously):

-- Session 1:
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
-- Count the doctors in department 1
SELECT COUNT(*) FROM DOCTOR WHERE ID_Departament = 1;
-- Returns 1

-- Session 2:
SET TRANSACTION ISOLATION LEVEL READ COMMITTED; -- Or SERIALIZABLE
-- Modifies the doctor that Session 1 read/might modify
UPDATE DOCTOR SET Calificare = 'medic primar' WHERE ID_Doctor = 1;
-- Inserts a new doctor in department 1
INSERT INTO DOCTOR (ID_Doctor, ID_Departament, Calificare, Nume, Prenume, Telefon, Mail) 
VALUES (seq_doctor_id.NEXTVAL, 1, 'specialist', 'Georgescu', 'Mihai', '0700000009', 'mihai.g@email.com');
COMMIT;

-- Session 1:
-- Count the doctors in department 1 again
SELECT COUNT(*) FROM DOCTOR WHERE ID_Departament = 1;
-- Will still return 1 (Phantom Read prevented, Session 1 sees its own snapshot)

-- We try to update a doctor that Session 1 could have modified.
UPDATE DOCTOR SET Telefon = '0711111111' WHERE ID_Doctor = 1; 
-- If Session 1 modified and committed the row for ID_Doctor = 1 in the meantime, this UPDATE of Session 1 will fail with ORA-08177.
COMMIT; 

-- Note: Session 1 will not see the new doctor inserted by Session 2 in SELECT COUNT(*). If Session 1 tries to UPDATE ID_Doctor = 1 (which Session 2 modified and committed), Session 1 will get ORA-08177, because Session 2's modification invalidated the premise on which Session 1's serializable transaction relied.