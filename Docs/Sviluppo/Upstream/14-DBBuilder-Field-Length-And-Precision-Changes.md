# DBBuilder: increase or decrease of field length and precision

Reference note for the original iORM author. Kind: fix.

Fork reference: branch `fix_Some_DBBuilder_Fixes` (commit `f0c7579e`,
2025-12-18).


## 1. Problem

A change of length or precision of a field was handled in one way only: the
field was altered in place. That works when the size grows, but a database
can refuse (or truncate data) when it is reduced.


## 2. Change

- `TioDBBuilderFieldAlterStatus` no longer has `alFieldPrecision` and
  `alFieldLength`: they are replaced by `alFieldPrecisionIncreased`,
  `alFieldPrecisionDecreased`, `alFieldLengthIncreased` and
  `alFieldLengthDecreased`. In the Firebird strategy `IsFieldLengthChanged`
  and `IsFieldPrecisionChanged` set the status to increased or decreased.
- `TioDBBuilderSqlGenBase.BuildRecreateFieldSql` and `NewTempObjectName`:
  to reduce a field the Firebird generator (`BuildAlterFieldSql`,
  rewritten, calls `BuildRecreateFieldSql`) adds a temporary column with
  the new definition, copies the data, drops the old column, renames the
  temporary one and sets `NOT NULL` if needed. When the length or the
  precision grows it is a plain `ALTER COLUMN ... TYPE`. The commit message
  itself says that the recreation may need a different treatment.
- Fixes in `TioDBBuilderStrategyBase.AddOrAlterFields`,
  `TioDBBuilderStrategyFirebird.IndexModified` and comments added to the
  generated script of `AddOrAlterForeignKeys`.


## 2. Known defects in this code (found while writing this note)

The note describes the intent of the commit; reading the code in the fork
`development` branch shows two problems that should be fixed before anybody
relies on it:

1. `BuildRecreateFieldSql` copies the data with
   `UPDATE <table> SET <temp> = '<field name>';`: the field name is quoted
   as a string literal, so every row receives the **name of the column**
   instead of its value. The statement should assign the column
   (`SET <temp> = <field>`).
2. In `BuildAlterFieldSql` (Firebird), the branch for `alFieldType` formats
   `'ALTER TABLE ALTER COLUMN %s TYPE %s;'` with three arguments (table,
   field, type): the first placeholder is missing after `ALTER TABLE`, so
   the generated statement is not valid.

Both are in the fork and have not been fixed yet.
