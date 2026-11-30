# `TioModelPresenterCustom.RefreshDetails`

Reference note for the original iORM author. Kind: addition (and a fix of
what the addition solves).

Fork reference: commit `df2a5a31` directly on `development` (2026-04-16).
The code comment is dated 2026-02-06.


## 1. Problem

`TioModelPresenterCustom.SetActive` calls `OpenCloseDetails(Value)`, which
opens the details when the master becomes active. If a detail bind source is
**already active**, its `Open` is skipped, so it keeps the data loaded for a
previous master object. Reactivating the master did not reload the details.


## 2. Change

New `RefreshDetails`: for every registered detail bind source that is
active, it closes it and opens it again (the active status is read before),
so the details are reloaded. `SetActive` calls it right after
`OpenCloseDetails`, before `DoAfterOpen` / `DoAfterClose`. The code comment
explains why it is not the same as `OpenCloseDetails`.


## 3. Notes

A presenter with many details reloads all of the active ones on every
activation, whether or not the master object changed. Nothing in the commit
says it is intentional: it is the simple solution.
