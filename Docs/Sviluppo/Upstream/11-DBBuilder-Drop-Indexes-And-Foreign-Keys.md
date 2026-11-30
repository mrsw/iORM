# DBBuilder: `DropIndexes` and `DropForeignKeys`

Reference note for the original iORM author. Kind: addition.

Fork reference: branch `fea_Add_Drop_Indexes_ForeignKeys_To_DBBuilder`
(commit `8b271eb2`, 2025-11-15).


## 1. Motivation

The model of a hierarchy can change in a way that makes the existing foreign
keys or indexes invalid (a field type changed, a table renamed). To alter the
columns the objects that depend on them must be dropped first and created
again afterwards.


## 2. Change

- `IioDBBuilderEngine` / `TioDBBuilderEngine`: `DropIndexes` and
  `DropForeignKeys` (and `BuildDropIndexesSqlScript` /
  `BuildDropForeignKeysSqlScript`, which only fill a script), for all the
  indexes / foreign keys known to the schema.
- `TioDBBuilderSqlGeneratorBase`: `BuildDropIndexSql` and
  `BuildDropForeignKeySql` have an overload that takes the schema object and
  one that takes the names (the second one is abstract and implemented by the
  database specific generator); `AddOrAlterIndexes` / `AddOrAlterForeignKeys`
  use them.
- Fixes in the same commit: the names built by `BuildIndexNameSql` and
  `BuildForeignKeyNameSql` (see note 09) and `AddOrAlterForeignKeys`.
