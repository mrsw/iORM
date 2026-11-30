# DBBuilder: script with Header, Schema and Footer sections

Reference note for the original iORM author. Kind: refactoring.

Fork reference: branch `ref_Refactoring_TioDBBuilderSqlScript`
(commit `79d9c801`, 2025-11-20).


## 1. Motivation

The generated script was a flat list of statements. To allow the application
to put its own statements before and after the generated ones (for example
to disable and re-enable constraints, or to run data migrations in the same
transaction) the script needs to be divided in parts.


## 2. Change

`TioDBBuilderSqlScript` (`iORM.DBBuilder.SqlScript.Base`) has three sections:
`Header`, `Schema` and `Footer`. The strategies (`Base`, `Firebird`,
`SqLite`) write the statements in the schema section; the other two are
available to insert code at the top and at the bottom of the script. The
interface `IioDBBuilderSqlScript` exposes them.
