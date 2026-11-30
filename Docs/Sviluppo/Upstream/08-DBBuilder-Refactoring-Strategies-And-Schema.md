# DBBuilder refactoring: strategies, schema classes, SQL script

Reference note for the original iORM author. Kind: refactoring plus
additions (a large branch). The details of the single topics are in the next
notes, this one describes the structure.

Fork reference: branch `ref_DBBuilder_Script_Generation`
(about fourteen commits, 2025-11-12, from `0c4b1ab2` to `9d552bc6`). The
branch is also on the fork remote.


## 1. Motivation

The DBBuilder had two strategy families chosen by the database capability
(`TioDBBuilderStrategyWithAlterTable` and `...WithoutAlterTable`) and it only
knew how to create tables and fields. Indexes and foreign keys were created
once, with the table, and never compared with the model afterwards, so an
update of an existing schema did not see their changes. The generated script
was also not deterministic, because the names of indexes and foreign keys
used a fraction of a GUID when too long.


## 2. Change

- **Strategies**: the two `WithAlter` / `WithoutAlter` classes were removed.
  Specialized classes were added for each database: `TioDBBuilderStrategyFirebird`
  and `TioDBBuilderStrategySqLite`, with the SQL generator hierarchy
  `TioDBBuilderSqlGeneratorBase` -> `...Firebird` / `...SqLite` and the new
  interface `IioDBBuilderSqlGeneratorFirebird` (needed to manage sequences).
- **Schema**: new `TioDBBuilderSchemaIndex` / `IioDBBuilderSchemaIndex`
  (indexes are now schema objects like fields and foreign keys); foreign
  keys expose properties and a `Status`; tables record the detailed
  `Changes` and have `AddChange`.
- **Status**: `TioDBBuilderEngineResult` became `TioDBBuilderEngineStatus`;
  later the engine status was removed and `Analyze` became a function that
  returns the status of the analyzed schema (`stClean`, `stCreate`,
  `stUpdate`; `stAlter` was renamed `stUpdate`). `IioDBBuilderEngine` gained
  `Analyzed`, `CreateTable`, `UpdateTable`, `CreateOrUpdateTable`.
- **Analyzer**: `AnalyzeIndexes`, `AnalyzeForeignKeys`, `ForeignKeyExists`,
  `ForeignKeyModified`, `IndexModified`.
- **Helpers**: `TioTextBuilder` (`iORM.TextBuilder`) for the generated text,
  `EioArgumentNilException`, and `TioIndentation.DecIndent` no longer goes
  below zero.
- **Fixes found while doing it**: an infinite loop in
  `TioDBBuilderStrategyFirebird.ForeignKeyModified`; the Firebird database
  exists check no longer creates the database automatically when the
  connection is opened; `TioTable.GetConnectionDefName` no longer returns
  the default connection name when the table has its own;
  `TioDBBuilderStrategyFirebird.CreateTable` checks that the schema is not
  only being analyzed before calling `SequenceExists` (the call used to
  trigger the creation of the database during the analysis) and checks that
  a sequence does not exist before creating it; the creation of the indexes
  was removed from `CreateTable` (it is done by `AddOrAlterIndexes`).
- The `ioIndex` attribute: `ExplicitName` tells whether the name was given
  by the user; if no name is given the field or property name is used.


## 3. Notes

The branch is a rewrite of the internals of the DBBuilder: it is not
something to take piece by piece. The following notes describe the topics
that can be evaluated on their own: 09 (identifier shortening), 10 (indexes
and foreign keys update), 11 (drop), 12 (script sections), 14 (field length
and precision), 19 (create / update split), 27 (new tables).
