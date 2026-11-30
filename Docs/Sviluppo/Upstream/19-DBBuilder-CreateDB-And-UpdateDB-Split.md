# DBBuilder engine: `CreateDB` and `UpdateDB` instead of `CreateOrUpdateDB`

Reference note for the original iORM author. Kind: refactoring of the
DBBuilder engine interface.

Fork reference: branch `ref_DBBuilder` (commit `50ed0ddc`, 2026-05-20).


## 1. Change

- `IioDBBuilderEngine` has two methods, `CreateDB(Force, ASQLScript)` and
  `UpdateDB(Force, ASQLScript)`, with the logic that was inside
  `CreateOrUpdateDB`. `CreateOrUpdateDB(Force)` stays and calls them
  according to the analyzed status (the `AScript` parameter of the old
  version was removed: the optional `TStrings` of the new methods receives
  the generated script).
- `TioConnectionDef.CreateOrAlterDB` analyzes the schema and then calls
  `CreateDB` for `stCreate`, `UpdateDB` for `stUpdate` and nothing for
  `stClean`.


## 2. Notes

Callers of `CreateOrUpdateDB(Force, AScript)` need the small change of the
signature. The commit does not state the reason of the split; the practical
effect is that an application can run only the creation or only the update
after analyzing the schema itself, and receive the script in a `TStrings`.
