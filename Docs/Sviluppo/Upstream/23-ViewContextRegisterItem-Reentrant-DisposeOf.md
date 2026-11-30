# Reentrant self-disposal in `TioViewContextRegisterItem.ReleaseViewContext`

Reference note for the original iORM author. Kind: fix (random access
violation).

Fork reference: branch `fix_ViewContextRegisterItem_Reentrant_DisposeOf`
(commit `735bb4c6`, 2026-08-12).


## 1. Problem

`CheckForLife` calls `DisposeOf` on the item when both `FView` and
`FViewContext` are unassigned, with no guard against being called while
`ReleaseViewContext` is still running **on the same instance**. The
application `OnRelease` handler is fired synchronously from
`ReleaseViewContext`; if it destroys `FViewContext`, the free notification
clears `FView` / `FViewContext` and `CheckForLife` disposes `Self` in the
middle of the method. When the control returns into `ReleaseViewContext`,
the check of `FViewContextFreeMethodIsPresent` and the call of the method
run on freed memory: `EAccessViolation`, "Read of address FFFFFFFFFFFFFFFF".

It was diagnosed with the live debugger: `FViewContextFreeMethod` appeared
unreadable and `FViewContextFreeMethodIsPresent` changed from `False` to
`True` in the middle of the method with no code touching it, which is the
signature of a read through a `Self` already freed and reused.


## 2. Change

- The `DisposeOf` check of `CheckForLife` is guarded by
  `not FReleasingViewContext`, the flag already used one line above for the
  analogous reentrancy of `ReleaseViewContext`.
- `FReleasingViewContext` was never reset to `False`, so the guard alone
  would have blocked the disposal of any item that ever went through
  `ReleaseViewContext`: the reset, and a final safe disposal check, were
  moved to a `try ... finally` at the end of `ReleaseViewContext` itself,
  when `Self` is no longer "in service".
