# Hospital Management Database

Relational and NoSQL database design for a hospital: patients, doctors, departments, rooms, appointments and admissions, treatments, medication, medical equipment and invoicing. Built as a university project for a Databases course (Oracle SQL / PL-SQL), with a MongoDB migration at the end.

## What is inside

| Path | Content |
|------|---------|
| [`sql/01_schema_and_sample_data.sql`](sql/01_schema_and_sample_data.sql) | Drops, sequences, `CREATE TABLE` statements with constraints, and sample data |
| [`sql/02_queries_views_and_optimization.sql`](sql/02_queries_views_and_optimization.sql) | Complex queries, `UPDATE`/`DELETE` with subqueries, a complex view with DML examples, outer join / division / top-N queries, relational-algebra query optimisation |
| [`sql/03_transaction_isolation_levels.sql`](sql/03_transaction_isolation_levels.sql) | Demonstration of the four isolation levels (two-session scripts) |
| [`nosql/mongodb_migration.js`](nosql/mongodb_migration.js) | The same domain modelled as MongoDB collections, with sample documents |
| [`docs/`](docs) | Full project report (ER diagram, conceptual and relational schemas, normalisation). **Written in Romanian**, as submitted for the course |
| [`archive/text-copies/`](archive/text-copies) | Plain-text copies of the scripts, kept for reference |

## Domain model

Main entities: Doctor, Patient, Department, Room, Appointment, Treatment, Medicine, Invoice, Medical Equipment, Specialisation.
Associative tables: treatment–medicine, treatment–equipment, equipment–department, doctor–specialisation.

Business rules include one department per doctor, unique patient appointments, and rooms that are either private or shared.

### Table names (Romanian identifiers)

The schema keeps the original Romanian identifiers, so the scripts match the report in `docs/`. Glossary:

| Identifier | Meaning |
|------------|---------|
| `PACIENT` | Patient |
| `DOCTOR` | Doctor |
| `DEPARTAMENT` | Department |
| `SALON` | Hospital room / ward (`Tip`: private or shared) |
| `PROGRAMARE` | Appointment / admission (`Data_internare` = admission date, `Data_externare` = discharge date) |
| `TRATAMENT` | Treatment (`Observatii_medicale` = medical notes) |
| `MEDICAMENT` | Medicine |
| `ECHIPAMENT_MEDICAL` | Medical equipment |
| `FACTURA` | Invoice (`Istoric` = history) |
| `SPECIALIZARE` | Specialisation |
| `TRATAMENT_MEDICAMENT`, `TRATAMENT_ECHIPAMENT`, `ECHIPAMENT_DEPARTAMENT` | Junction tables |

MongoDB collections: `pacienti` (patients), `doctori` (doctors), `departamente` (departments), `medicamente` (medicines), `echipamente_medicale` (medical equipment). Sample values (names, diagnoses) are fictional and in Romanian.

## Topics covered

- Entity-relationship modelling, conceptual and relational schemas, normalisation (up to 3NF, plus BCNF / 4NF / 5NF discussion and denormalisation)
- Oracle sequences for primary keys, constraints, views and their DML restrictions
- Aggregation, correlated subqueries, `CASE`, top-N analysis, outer joins, relational division
- Query optimisation with relational algebra and execution trees
- Transaction isolation levels: dirty, non-repeatable and phantom reads
- Justification and sketch of a migration to a document database (MongoDB)

Example reports: top 3 doctors by medical equipment used, patients hospitalised at least 2 days in shared rooms, departments with above-average hospitalisation time, patients by age category.

## How to run

**Oracle (SQL Developer or SQL*Plus)**

1. Run `sql/01_schema_and_sample_data.sql`. It drops any existing tables and sequences first, so the first run prints harmless "does not exist" errors.
2. Run `sql/02_queries_views_and_optimization.sql` statement by statement to see each result set.
3. For `sql/03_transaction_isolation_levels.sql`, open two sessions and follow the "Session 1 / Session 2" comments.

**MongoDB**

```bash
mongosh < nosql/mongodb_migration.js
```

The script works on the database `spitalMongoDB` and drops its collections before re-creating them. It has not been re-run since the clean-up, so treat it as a reference script.

## Tech

Oracle SQL / PL-SQL, MongoDB (mongosh), relational algebra.

## Possible improvements

- Web interface for hospital staff
- Role-based access control (admins, doctors, assistants, patients)
- Stored procedures for automated billing and notifications
- Document store for unstructured data such as medical records and imaging

## Author

Boldesco Roland, Computer Science student (course project, Year I, Semester II).

## License

[MIT](LICENSE) for the code and scripts. All patient data in the samples is fictional.
