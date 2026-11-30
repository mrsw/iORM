# DBBuilder: a new table of an existing database is created with its foreign keys

Reference note for the original iORM author. Kind: fix (Firebird).

Fork reference: branch `fix_UpdateSchema_New_Tables_Foreign_Keys`
(commit `95fed47c`, 2026-10-10, fork version `+mrsw.33`).


## 1. Problem

When the schema update found a table that does not exist yet in an existing
database, the analyzer called `AnalyzeForeignKeys` only for the tables that
already existed. The new table was created **without** foreign keys, and they
appeared only with the next update.


## 2. Change

- `TioDBBuilderDBAnalyzer.AnalyzeForeignKeysOfNewTable` (new): marks all the
  foreign keys of the table as to be created and adds `taForeignKeys` to its
  changes (the table keeps `stCreate`).
- `TioDBBuilderDBAnalyzerFirebird.Analyze` calls it for the new tables.
  `AddOrAlterForeignKeys` then adds them at the end of the script, after all
  the tables were created.

Creation of a whole new database is not affected. Verified on an existing
Firebird database: after dropping a table with a foreign key, one update
created the table with its foreign key and a second one added nothing.
