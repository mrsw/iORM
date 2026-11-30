# `_In` and `_PropertyIn`: values rendered as SQL literals

Reference note for the original iORM author. Kind: fix. It corrects note 03.

Fork reference: branch `fix_Where_In_Values_Sql` (commit `a7a208bb`,
2026-11-17).


## 1. Problem

The `_In` overloads of `TioWhere` joined the values in one quoted string,
without parentheses: the SQL was not valid. `_PropertyIn` rendered doubles
with the locale of the process (a comma as decimal separator) and dates with
the Delphi format.


## 2. Change

- `_In` now adds the `IN` operator and a new where item (`TioSqlItemsWhereValues`
  in `iORM.Where.SqlItems`, created by `TioDbFactory`) that converts each
  value with the **SqlDataConverter of the connection** and wraps the list
  in parentheses; an empty list renders `(NULL)`, so the condition is valid
  and never true.
- `_PropertyIn` renders its values in the same way, so doubles no longer
  depend on the locale and dates use the format of the database.
- `iORM.Where.pas` is simplified (141 lines changed, net reduction): the
  overloads no longer build the text themselves.
