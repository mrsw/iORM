# `TioScript.Execute`: result, re-raise and failed statements

Reference note for the original iORM author. Kind: fixes and a small change
of the interface, in four steps.

Fork references:

- branch `fea_TioScript_Change_Execute_Method_to_Function`, commit
  `f3372a46` (2025-12-11);
- branch `fix_TioScript_Execute_Method_Result`, commit `cff9a9c0`
  (2025-12-11);
- commit `a3243cc0` directly on `development` (2026-06-19);
- branch `fix_TioScript_Silently_Ignores_Failed_Statements`, commit
  `6b99e6d3` (2026-09-23).


## 1. Changes

1. `IioScript.Execute` / `TioScript.Execute` is a **function returning a
   Boolean** (before: a procedure), to tell the caller whether the script
   ran.
2. Its result was never set to `True`: fixed (`Result := False` at the
   start, `Result := True` after the commit).
3. In the `except` branch the transaction was rolled back and the exception
   swallowed. It is now re-raised after the rollback (`raise;`), so the
   caller sees the error. Note: with this the Boolean result is `False` only
   if the exception is handled by the caller.
4. **Silent failures.** `TFDScript.ScriptOptions.BreakOnError` defaults to
   `False`, so a failing statement (for example an invalid `CREATE INDEX`)
   was skipped: `ExecuteScript` returned normally, the transaction was
   committed and `Execute` reported success even if part of the script had
   not run. Verified with a real schema-update script with a single failing
   statement: the error was logged internally but never reached the caller.
   `TioScript.Create` now sets `BreakOnError := True`, and `Execute` also
   checks `TotalErrors` after `ExecuteScript` as a defence in depth.


## 2. Notes

Point 1 changes the signature of a public interface method. Point 4 is the
important one: without it, the DBBuilder could report a successful update of
a schema that was not updated.
