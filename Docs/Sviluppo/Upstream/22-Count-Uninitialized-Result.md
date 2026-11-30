# `TioPersistenceStrategyDB.Count` returned garbage instead of 0

Reference note for the original iORM author. Kind: fix.

Fork reference: commit `5e14d2a3` directly on `development` (2026-08-12).


## 1. Problem

`TioPersistenceStrategyDB.Count` adds, with `NestedCount`, the count of each
connection / table group into `Result`, but never initialized `Result`.
When the query legitimately found no row the function returned whatever was
in the stack memory. It showed up as **intermittent false positives of
`io.Exists`** (which is based on `Count`).


## 2. Change

One line: `Result := 0;` before the loop over the resolved types.


## 3. Notes

The diff of the commit shows 59 changed lines because the file was also
re-saved with a different encoding of the accented characters of the
comments; the real change is the single line above.
