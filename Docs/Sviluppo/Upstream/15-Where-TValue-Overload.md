# `TioWhere._Where` overload for `TValue`

Reference note for the original iORM author. Kind: fix.

Fork reference: branch `fix_Where_Where_method_Overload_TValue`
(commit `838f9340`, 2026-02-05).


## 1. Problem

`_Where(PropertyName, CompareOp, Value: Variant)` converts the value through
a `Variant` before it reaches the SQL translation. With a date (`TDate`,
`TDateTime`) the translation did not work correctly.


## 2. Change

New overload `_Where(const APropertyName: String; const ACompareOp:
TioCompareOp; const AValue: TValue)` in `IioWhere` and `TioWhere`, which
calls `_AddCriteria` with the `TValue` directly. The compiler picks it when
the argument is a `TValue`; callers that pass a typed value keep the same
syntax by wrapping it in `TValue.From<...>`. The same commit fixes the
indentation of a `public` keyword in `iORM.Utilities`.
