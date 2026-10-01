-- 12. 5 Complex queries that satisfy the requirement

--Display, for each department, the number of patients admitted in 2024 and the average length of the medical notes associated with the treatments from that department, ordered by department name.
-- **********
-- correlated subqueries (join of 3+ tables)
-- data grouping
-- count, avg
-- length, to_char
-- ordering
select d.nume as departament,
    (
        select count(distinct t.id_pacient)
        from tratament t
        join pacient pac on t.id_pacient = pac.id_pacient
        join doctor doc on t.id_doctor = doc.id_doctor
        join programare p on t.id_pacient = p.id_pacient
        where doc.id_departament = d.id_departament
          and extract(year from p.data_internare) = 2024
    ) as nr_pacienti_2024,
    (
        select round(avg(length(t.observatii_medicale)), 2)
        from tratament t
        join pacient pac on t.id_pacient = pac.id_pacient
        join programare p on pac.id_pacient = p.id_pacient
        join doctor doc on t.id_doctor = doc.id_doctor
        where doc.id_departament = d.id_departament
          and extract(year from p.data_internare) = 2024
    ) as medie_lungime_observatii
from departament d
order by departament;

-- For the patients who were admitted to shared rooms and were hospitalized for at least 2 days, display: 
-- the patient's full name,
-- the day of the week and the month of admission,
-- the total number of days hospitalized,
-- a textual indicator (weekend/weekday) depending on the day of admission.
-- The result will be ordered by length of stay, descending.
-- **********
-- non-correlated subquery in from
-- to_char
-- case
-- ordering
select p.Nume || ' ' || p.Prenume as Pacient,
    to_char(sub.Data_internare, 'Day') as Zi_Intrare,
    to_char(sub.Data_internare, 'Month') as Luna_Internare,
    (sub.Data_externare - sub.Data_internare) as Nr_Zile,
    case 
        when to_char(sub.Data_internare, 'D') in ('1', '7') then 'Weekend'
        else 'Weekday'
    end as Tip_Zi
from (
    select * from programare
    where ID_Salon in (select ID_Salon from salon where Tip = 'comun')
) sub
join pacient p on p.ID_Pacient = sub.ID_Pacient
where (sub.Data_externare - sub.Data_internare) >= 2
order by Nr_Zile desc;

-- Display the rooms in which the average length of patient hospitalization is lower than the average length of hospitalization across all rooms.
-- For each room, display:
-- the room ID,
-- the room type,
-- the average number of hospitalization days for patients.
-- The results must be ordered by average hospitalization days, descending.
-- **********
-- data grouping
-- avg
-- non-correlated subquery in having
-- ordering
select s.ID_Salon, s.Tip,
    round(avg(p.Data_externare - p.Data_internare), 2) as Media_Salon
from salon s
join programare p on s.ID_Salon = p.ID_Salon
group by s.ID_Salon, s.Tip
having avg(p.Data_externare - p.Data_internare) < (
    select avg(Data_externare - Data_internare) from programare
)
order by Media_Salon desc;

-- Display the patients' names, medical history (or “Fara istoric” (no history) if it is NULL), age and age category (minor/adult/senior).
-- Order by age category and, in case of a tie, by the patient's full name.
-- **********
-- nvl
-- decode
-- months_between, sysdate, trunc
-- case
-- ordering
select p.Nume || ' ' || p.Prenume as Pacient,
    nvl(p.Istoric_medical, 'Fara istoric') as Istoric,
    trunc(months_between(sysdate, p.Data_nasterii)/12) as Varsta,
    decode(
        case 
            when months_between(sysdate, p.Data_nasterii)/12 < 18 then 'Minor'
            when months_between(sysdate, p.Data_nasterii)/12 between 18 and 65 then 'Adult'
            else 'Senior'
        end,
        'Minor', 'Minor - Sub 18 ani',
        'Adult', 'Adult - 18-65 ani',
        'Senior', 'Senior - Peste 65 ani'
    ) as Categorie
from pacient p
order by Categorie, Pacient;

-- Display the top 3 doctors by the total number of medical equipment items used in their treatments or, in case of a tie, by the doctor's full name.
-- **********
-- with query block
-- data grouping
-- count
-- concatenation
-- ordering
with DoctorEchipamente as (
    select d.ID_Doctor, d.Nume || ' ' || d.Prenume as Doctor,
        count(te.ID_Echipament_m) as Nr_Echipamente
    from doctor d
    join tratament t on d.ID_Doctor = t.ID_Doctor
    join tratament_echipament te on t.ID_Tratament = te.ID_Tratament
    group by d.ID_Doctor, d.Nume, d.Prenume
)
select Doctor, Nr_Echipamente
from DoctorEchipamente
order by Nr_Echipamente desc, Doctor
fetch first 3 rows only;


-- 13. Updating and deleting data using subqueries.ALTER
-- a. update - Modifies the medication dose for the treatments of patients who were admitted to “Cardiologie” (Cardiology) and "Oncologie" (Oncology)
update tratament_medicament
set doza = '20mg'
where id_tratament in (
    select t.id_tratament
    from tratament t
    join pacient p on t.id_pacient = p.id_pacient
    join programare pr on p.id_pacient = pr.id_pacient
    join salon s on pr.id_salon = s.id_salon
    join departament d on s.id_departament = d.id_departament
    where d.nume in ('Cardiologie', 'Oncologie')
);

-- b. delete - Removes the equipment that is in use (hypothetical example)
delete from echipament_medical 
where id_echipament_m in (
    select distinct id_echipament_m from tratament_echipament
);

DELETE FROM echipament_medical
WHERE id_echipament_m IN (
    SELECT id_echipament_m
    FROM tratament_echipament
)
AND id_echipament_m NOT IN (
    SELECT id_echipament_m
    FROM echipament_departament
);

-- c. update - Updates the qualification of the doctors who treat patients with “migrene” (migraines) in their history
update doctor
set calificare = 'specialist'
where id_doctor in (
    select distinct t.id_doctor
    from tratament t
    join pacient p on t.id_pacient = p.id_pacient
    where lower(p.istoric_medical) like '%migrene%'
);

commit;


-- 14. Creating a complex view and examples of DML commands
create view V_Internari_Detalii_Pacient_Departament as
select
    P.ID_Pacient,
    P.Nume as Nume_Pacient,
    P.Prenume as Prenume_Pacient,
    P.CNP,
    PR.ID_Programare,
    PR.Data_internare,
    PR.Data_externare,
    (PR.Data_externare - PR.Data_internare) as Durata_Zile_Internare,
    S.ID_Salon,
    S.Tip as Tip_Salon,
    D.ID_Departament,
    D.Nume as Nume_Departament,
    D.Etaj as Etaj_Departament
from pacient P
join programare PR on P.ID_Pacient = PR.ID_Pacient
join salon S on PR.ID_Salon = S.ID_Salon
join departament D on S.ID_Departament = D.ID_Departament;

-- Display the view
select * from V_INTERNARI_DETALII_PACIENT_DEPARTAMENT;

-- Drop the view, if needed
drop view V_Internari_Detalii_Pacient_Departament;

-- Allowed DML operation: Updating the discharge date for a given appointment.
update V_Internari_Detalii_Pacient_Departament
set Data_externare = to_date('2024-01-06', 'YYYY-MM-DD') -- New discharge date
where ID_Programare = 1;

-- verifying the update
select ID_Programare, Data_externare from PROGRAMARE where ID_Programare = 1;
-- Explanation:
-- The Data_externare column belongs directly to the base table PROGRAMARE.
-- The where ID_Programare = 1 clause uniquely identifies a row in the PROGRAMARE table (because ID_Programare is the primary key).
-- The update does not create any ambiguity regarding the affected base tables.


-- Disallowed DML operation: Attempting to directly update the computed column 'Durata_Zile_Internare'.
-- This column is derived from (PR.Data_externare - PR.Data_internare) and does not physically exist as a stored column that can be modified directly.
update V_Internari_Detalii_Pacient_Departament
set Durata_Zile_Internare = 10
where ID_Programare = 1;
-- This command will generate an error (https://docs.oracle.com/error-help/db/ora-01733/01733. 00000 -  "virtual column not allowed here" *Cause:    An attempt was made to use an INSERT, UPDATE, or DELETE statement on an expression in a view.)

commit;


-- 15. outer-join, division, top-n
-- a. outer-join --
-- "Display the ID, last name and first name of each patient, together with the appointment ID, admission date and discharge date (if the patient has appointments), 
-- the type of room associated with the appointment (if there is a valid room for the appointment) and the name of the department in which the room is located (if there is a valid department for the room). 
-- The list must include all patients, regardless of whether or not they have registered appointments or whether the room/department details are filled in for the existing appointments. 
-- The results will be ordered by the patient's last name and first name, then by admission date."
select
    p.ID_Pacient,
    p.Nume as Nume_Pacient,
    p.Prenume as Prenume_Pacient,
    pr.ID_Programare,
    pr.Data_internare,
    pr.Data_externare,
    s.Tip as Tip_Salon,
    d.Nume as Nume_Departament
from PACIENT p
left outer join PROGRAMARE pr on p.ID_Pacient = pr.ID_Pacient
left outer join SALON s on pr.ID_Salon = s.ID_Salon
left outer join DEPARTAMENT d on s.ID_Departament = d.ID_Departament
order by p.Nume, p.Prenume, pr.Data_internare;

-- b. division --
-- "Display the patients (ID, Nume, Prenume) who received, within their treatments, all the distinct medications that were used at least once in the treatments performed by the doctors of the department 'Cardiologie'."
with MedicamenteSpecificeDepartament as (
    select distinct tm.ID_Medicament
    from TRATAMENT t
    join DOCTOR doc on t.ID_Doctor = doc.ID_Doctor
    join DEPARTAMENT dep on doc.ID_Departament = dep.ID_Departament
    join TRATAMENT_MEDICAMENT tm on t.ID_Tratament = tm.ID_Tratament
    where dep.nume = 'Cardiologie'
),
NumarTotalMedicamenteSpecifice as (
    select count(*) as TotalMedicamente from MedicamenteSpecificeDepartament
)
select
    p.ID_Pacient,
    p.Nume as Nume_Pacient,
    p.Prenume as Prenume_Pacient
from PACIENT p
join TRATAMENT t on p.ID_Pacient = t.ID_Pacient
join TRATAMENT_MEDICAMENT tm on t.ID_Tratament = tm.ID_Tratament
where tm.ID_Medicament in (select ID_Medicament from MedicamenteSpecificeDepartament)
group by p.ID_Pacient, p.Nume, p.Prenume
having
    count(distinct tm.ID_Medicament) = (select TotalMedicamente from NumarTotalMedicamenteSpecifice)
    and (select TotalMedicamente from NumarTotalMedicamenteSpecifice) > 0;

-- c. top-n --
-- "Display the name and the average hospitalization length (in days, rounded to two decimals) for the top 3 departments 
-- with the highest average patient hospitalization length in the rooms of those departments. Only completed appointments (with valid admission and discharge dates) will be considered.
-- The ordering will be by average length, descending."
with DurataMedieSpitalizarePerDepartament as (
    select
        d.ID_Departament,
        d.Nume as Nume_Departament,
        avg(pr.Data_externare - pr.Data_internare) as Medie_Zile_Spitalizare
    from PROGRAMARE pr
    join SALON s on pr.ID_Salon = s.ID_Salon
    join DEPARTAMENT d on s.ID_Departament = d.ID_Departament
    where 
        pr.Data_externare is not null
        and pr.Data_internare is not null
        and pr.Data_externare >= pr.Data_internare
    group by d.ID_Departament, d.Nume
)
select
    Nume_Departament,
    round(Medie_Zile_Spitalizare, 2) as Medie_Zile_Spitalizare_Top
from DurataMedieSpitalizarePerDepartament
order by Medie_Zile_Spitalizare desc
fetch first 3 rows only;


-- 16. a) 
-- "Display the last name and first name of the patients, together with the name of the department in which they were admitted, 
-- for all patients who were admitted in 2024 to rooms of type 'privat' (private)."
-- The initial query - unoptimized
select P.Nume, P.Prenume, D.Nume as Nume_Departament
from PACIENT P
join PROGRAMARE PR on P.ID_Pacient = PR.ID_Pacient
join SALON S on PR.ID_Salon = S.ID_Salon
join DEPARTAMENT D on S.ID_Departament = D.ID_Departament
where extract(year from PR.Data_internare) = 2024 and S.Tip = 'privat';


-- involved tables and relevant attributes
-- PACIENT (ID_Pacient, Nume, Prenume)
-- PROGRAMARE (ID_Programare, ID_Pacient, ID_Salon, Data_internare)
-- SALON (ID_Salon, ID_Departament, Tip)
-- DEPARTAMENT (ID_Departament, Nume AS Nume_Departament)


-- initial algebraic expression - unoptimized
-- We use π for projection, σ for selection, ⨝ for join
-- π <sub>P.Nume, P.Prenume, D.Nume_Departament</sub> ( σ <sub>extract(year from PR.Data_internare) = 2024 and S.Tip = 'privat'</sub> ( ( ( PACIENT P ⨝<sub>P.ID_Pacient = PR.ID_Pacient</sub> PROGRAMARE PR ) ⨝<sub>PR.ID_Salon = S.ID_Salon</sub> SALON S ) ⨝<sub>S.ID_Departament = D.ID_Departament</sub> DEPARTAMENT D ) )


-- algebraic tree - unoptimized
-- The joins combine all the attributes of the involved tables.
-- The selection filters the rows.
-- The final projection chooses the columns P.Nume, P.Prenume (from PACIENT) and D.Nume (from DEPARTAMENT, renamed Nume_Departament).
--          π <sub>P.Nume, P.Prenume, D.Nume_Departament</sub>
--              |
--              | <- Available attributes: all from P, PR, S, D that satisfy the join and selection conditions
--              |
--              σ <sub>extract(year from PR.Data_internare) = 2024 and S.Tip = 'privat'</sub>
--                    |
--                    | <- Available attributes: all from P, PR, S, D that satisfy the join conditions
--                    |
--                    ⨝ <sub>S.ID_Departament = D.ID_Departament</sub>
--                   /                                        \
--                  /                                          \
--                 /                                            \
--                ⨝ <sub>PR.ID_Salon = S.ID_Salon</sub>      DEPARTAMENT D (ID_Departament, Nume)
--               /                                           \
--              /                                             \
--             /                                               \
--            ⨝ <sub>P.ID_Pacient = PR.ID_Pacient</sub>  SALON S (ID_Salon, ID_Departament, Tip)
--           /                                    \
--          /                                      \
--         /                                        \
--        PACIENT P (ID_Pacient, Nume, Prenume)       PROGRAMARE PR (ID_Programare, ID_Pacient, ID_Salon, Data_internare)


-- The optimized query
with Pacienti_Proiectati as (
    select ID_Pacient, Nume, Prenume
    from PACIENT
),
Programari_Filtrate_Proiectate as (
    select ID_Pacient, ID_Salon
    from PROGRAMARE
    where extract(year from Data_internare) = 2024
),
Saloane_Filtrate_Proiectate as (
    select ID_Salon, ID_Departament
    from SALON
    where Tip = 'privat'
),
Departamente_Proiectate as (
    select ID_Departament, Nume as Nume_Departament
    from DEPARTAMENT
)
select
    PP.Nume,
    PP.Prenume,
    DP.Nume_Departament
from Pacienti_Proiectati PP
join Programari_Filtrate_Proiectate PFP ON PP.ID_Pacient = PFP.ID_Pacient
join Saloane_Filtrate_Proiectate SFP ON PFP.ID_Salon = SFP.ID_Salon
join Departamente_Proiectate DP ON SFP.ID_Departament = DP.ID_Departament;


-- optimized algebraic expression
-- Let:
-- PACIENT_opt = π <sub>ID_Pacient, Nume, Prenume</sub> (PACIENT P)
-- PROGRAMARE_opt = π <sub>ID_Pacient, ID_Salon</sub> ( σ <sub>EXTRACT(YEAR FROM Data_internare) = 2024</sub> (PROGRAMARE PR) )
-- SALON_opt = π <sub>ID_Salon, ID_Departament</sub> ( σ <sub>Tip = 'privat'</sub> (SALON S) ) (Note: S.Tip is no longer needed in the projection of SALON_opt because it does not appear in the final result, but it is needed for the selection on SALON)
-- DEPARTAMENT_opt = π <sub>ID_Departament, Nume AS Nume_Departament</sub> (DEPARTAMENT D)
-- Expresia devine: π <sub>PACIENT_opt.Nume, PACIENT_opt.Prenume, DEPARTAMENT_opt.Nume_Departament</sub> ( ( ( PACIENT_opt ⨝<sub>PACIENT_opt.ID_Pacient = PROGRAMARE_opt.ID_Pacient</sub> PROGRAMARE_opt ) ⨝<sub>PROGRAMARE_opt.ID_Salon = SALON_opt.ID_Salon</sub> SALON_opt ) ⨝<sub>SALON_opt.ID_Departament = DEPARTAMENT_opt.ID_Departament</sub> DEPARTAMENT_opt )


-- optimized algebraic tree
--                                π <sub>P_opt.Nume, P_opt.Prenume, D_opt.Nume_Departament</sub>
--                                      |
--                                      | <- Available attributes: P_opt.Nume, P_opt.Prenume, D_opt.Nume_Departament, join keys
--                                      |
--                                      ⨝ <sub>S_opt.ID_Departament = D_opt.ID_Departament</sub>
--                                     /                                              \
--                                    /                                                \
--                                   /                                                  \
--                                  ⨝ <sub>PR_opt.ID_Salon = S_opt.ID_Salon</sub>      (D_opt) π <sub>ID_Departament, Nume AS Nume_Departament</sub>
--                                 /                                              \                                    |
--                                /                                                \                                   | <- Attributes: ID_Departament, Nume
--                               /                                                  \                               DEPARTAMENT D (ID_Departament, Nume)
--                              ⨝ <sub>P_opt.ID_Pacient = PR_opt.ID_Pacient</sub>    (S_opt) π <sub>ID_Salon, ID_Departament</sub>
--                             /                \                                        |
--                            /                  \                                       | <- Attributes: ID_Salon, ID_Departament
--                           /                    \                                      σ <sub>Tip='privat'</sub>                                     
--                          /                      \                                     | <- Attributes: ID_Salon, ID_Departament, Tip
--                         /                        \                                    SALON S (ID_Salon, ID_Departament, Tip)            
--(P_opt) π <sub>ID_Pacient, Nume, Prenume</sub>     (PR_opt) π <sub>ID_Pacient, ID_Salon</sub> 
--          |                                         |
--          | <- Attributes: ID_Pacient, Nume, Prenume  | <- Attributes: ID_Pacient, ID_Salon
--          |                                         |
--      PACIENT P                                     σ <sub>extract(year from Data_internare)=2024</sub>
--(ID_Pacient, Nume, Prenume)                         |
--                                                    | <- Attributes: ID_Programare, ID_Pacient, ID_Salon, Data_internare
--                                                    |
--                                                PROGRAMARE PR (ID_Programare, ID_Pacient, ID_Salon, Data_internare)


-- 17. b) example of a frequent requirement
-- displaying a list of patient appointments together with the patient's full name and the name of the department where their room is located.
select
    PR.ID_Programare,
    PA.Nume || ' ' || PA.Prenume AS Nume_Complet_Pacient,
    D.Nume AS Nume_Departament_Salon,
    PR.Data_internare,
    PR.Data_externare
from PROGRAMARE PR
join PACIENT PA on PR.ID_Pacient = PA.ID_Pacient
join SALON S on PR.ID_Salon = S.ID_Salon
join DEPARTAMENT D on S.ID_Departament = D.ID_Departament;
