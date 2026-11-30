# `_In` operator and TDate overloads in TioWhere

Reference note for the original iORM author. Kind: addition.

Fork reference: branch `fea_Add_New_Operators_To_TioWhere`
(commit `125ace93`, 2025-05-03). The rendering of the values was corrected
later: see `30-Where-In-Values-As-SQL-Literals.md`.


## 1. Change

- `TioCompareOperator._In` (SQL ` IN `) and the new where item
  `TioSqlItemsWherePropertyIn` (`iORM.Where.SqlItems`), created by
  `TioDbFactory.WhereItemPropertyIn` with a `TArray<TValue>` or a
  `TArray<Integer>`.
- `TioWhere` operators `_In(...)` / `_PropertyIn(...)` using those items.
- `TDate` overloads for the `TioWhere` compare operators (`_EqualTo`,
  `_GreaterThan`, ... ).
- `IioWhere` (`iORM.Where.Interfaces`) was reformatted (spaces after the
  colons), so the diff of that unit is mostly noise: the real additions are
  the new method declarations.


## 2. Known limitation of this first version

The values of `_In` were joined in a single quoted string without the
parentheses, so the generated SQL was not valid. It was fixed afterwards,
see note 30.
