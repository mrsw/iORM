# DBBuilder: update of indexes and foreign keys of existing tables

Reference note for the original iORM author. Kind: addition inside the
DBBuilder refactoring (note 08).

Fork reference: commits `352e6ffb`, `5ff41a39`, `f0d084d6` and `9c946fac` of
the branch `ref_DBBuilder_Script_Generation` (2025-11-12), plus
`c06a1745` (2025-11-18, directly on `development`).


## 1. Problem

On an existing database the DBBuilder compared only the tables and the fields.
An index or a foreign key added, removed or changed in the model was ignored.


## 2. Change

- `TioDBBuilderDBAnalyzer.AnalyzeIndexes` and `AnalyzeForeignKeys` mark each
  index / foreign key as to create, to update or clean, using the new
  `IndexExists` / `IndexModified` / `ForeignKeyExists` / `ForeignKeyModified`
  of the strategy, which run the SQL built by `BuildIndexExistsSql`,
  `BuildIndexModifiedSql`, `BuildForeignKeyExistsSql`,
  `BuildForeignKeyModifiedSql` (Firebird: queries on the `RDB$` system
  tables).
- `TioDBBuilderStrategyBase.AddOrAlterIndexes` and `AddOrAlterForeignKeys`
  generate the script, in the same way as the existing `AddOrAlterFields`;
  the script carries comments that tell why an object is dropped and
  created again.
- The `ioIndex` attribute no longer has write access to its properties (not
  needed after the schema index class) and its constructors were changed
  accordingly (`c06a1745`); the Firebird `BuildIndexModifiedSql` and
  `IndexModified` were fixed in the same commit.
