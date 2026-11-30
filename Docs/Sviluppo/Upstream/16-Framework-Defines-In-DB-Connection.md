# Framework defines in the DB connection

Reference note for the original iORM author. Kind: fix.

Fork reference: branch `fix_VCL_FMX_Defines_Changes` (commit `c0cef3bc`,
2026-02-05).


## 1. Problem

`TioConnection` chooses the provider of the FireDAC wait cursor
(`'Forms'` for VCL, `'FMX'` for FMX). It tested the library symbol `ioVCL`
(defined by `ioGlobalDef.inc` or by the project) with an `IFDEF ... ELSE`:
whenever `ioVCL` was not defined, for any reason, the FMX provider was
selected, even in a VCL build. The commit message does not describe a
failure, only the change of directive.


## 2. Change

The provider is selected with the framework defines of Delphi itself:
`{$IFDEF FRAMEWORK_VCL}` selects `'Forms'` and `{$IFDEF FRAMEWORK_FMX}`
selects `'FMX'` (two separate conditions instead of `IFDEF/ELSE`). The
console case is unchanged. Only `iORM.DB.Connection.pas` is touched.
