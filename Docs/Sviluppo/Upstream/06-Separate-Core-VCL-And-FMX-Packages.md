# Separate packages for core, VCL and FMX

Reference note for the original iORM author. Kind: refactoring (packages).

Fork reference: branch `fea_Try_To_Create_Seaprate_VCL_and_FMX_Packages`
(commit `9d9d24e8`, 2025-06-23). The branch name is misspelled in the fork;
the content is as described here.


## 1. Motivation

A single runtime package and a single design-time package linked both VCL and
FMX code, so an FMX application had to load the VCL units and the other way
round. The goal was one package per framework plus a core package shared by
both.


## 2. Change

The Professional packages (`Packages/Delphi_Professional`) are now:

| Package | Content |
|---|---|
| `iORM_CORE_RT` / `iORM_CORE_DT` | framework independent code (ex `iORM_RT` / `iORM_DT`) |
| `iORM_VCL_RT` / `iORM_VCL_DT` | VCL specific code and registration |
| `iORM_FMX_RT` / `iORM_FMX_DT` | FMX specific code and registration |

`iORM.DT.Register` was renamed `iORM.Core.DT.Register` and split into
`iORM.Core.DT.Register`, `iORM.VCL.DT.Register` and `iORM.FMX.DT.Register`
(components registered by framework). `iORM.StdActions.CommonBehaviour` and
`iORM.Components.InterfacedDataModule` received small adjustments to compile
in the new layout. The group project lists the new packages.

A later change adds two FastReport packages on top of this layout (note 07).


## 3. Notes

It is a project reorganization: no runtime behaviour changes. The commit
message calls it an attempt ("try"): if your packaging differs you can ignore
it, the code of the other notes does not depend on it.
