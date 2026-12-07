# Privacy boundaries and sequential document numbers

## Data minimization and presentation exports
The schema contains employee names, optional gender and project/client text. It does not collect TCKN, payment cards or salaries.
The supplied seed uses fictional records. There is no reason to introduce real national IDs or card numbers merely for a masking demonstration.
The analytics shortlist displays initials, and document downloads mask names and omit client briefs by default.
An explicit local checkbox enables unmasked exports. Stable employee IDs and other metadata can still identify a person;
masking is not anonymization and this local prototype does not claim general KVKK/GDPR certification.
Do not include passwords, real personnel records or client briefs in screenshots, GitHub or classroom exports.
Soft retirement retains records and is not erasure. Issued snapshots intentionally retain historical facts.
Production deployment would need an agreed retention policy, access controls, rights workflows and a separate privacy review.

## Issuance rule
Document numbers form one global sequence starting at 1; display numbers are SKL-000001, etc.
Numbers are assigned only by usp_IssueDocument in the same InnoDB transaction as the snapshot and counter update.
The procedure locks the default project row and the SCENARIO counter FOR UPDATE.
Failure rolls back both the document and the counter; AUTO_INCREMENT and display-title suffixes do not allocate document numbers.
Repeated requests for the same scenario/version return the original number, including after voiding; a new version can issue a new document.
Voiding requires a reason and retains the original number and immutable snapshot.
Deleting the source scenario sets the optional document FK to NULL; it does not remove the issued artifact.
Direct document deletion is blocked, and the runtime role has no table DML.
Continuity assumes the database is not reset and administrators do not bypass these controls.
This is a classroom scenario-document issuance policy, not a claim that these documents are statutory invoices.

## Workbench audit
Run `sql/validate.sql`: retained document COUNT should equal MAX(DocumentNumber), and LastNumber should equal that MAX.
Demonstrate a failed issue, repeat request and void; verify that no committed number disappears.
