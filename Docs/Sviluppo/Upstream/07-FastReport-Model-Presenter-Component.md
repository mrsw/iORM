# FastReport component for the model presenters

Reference note for the original iORM author. Kind: addition.

Fork reference: branch `fea_Add_Fast_Report_Adapters_Components`
(commits `19270ab8` and `1d0b689b`, 2025-11-12). A second FastReport
component followed (note 18).


## 1. Motivation

To print with FastReport a list held by a `TioModelPresenter` the application
had to copy it into a memory table first. A FastReport user dataset can read
the presenter directly.


## 2. Change

- `TioFastReportModelPresenterDataSet` (`iORM.MVVM.FMX.FastReportModelPresenter`),
  a `TfrxUserDataSet` descendant with a published `ModelPresenter`
  property. It maps `Open`, `Close`, `First`, `Next`, `Prior`, `Eof` and
  `RecordCount` onto the presenter (through an accessor class for the
  protected members) and does nothing at design time.
- Registration unit `iORM.FMX.FastReport.Register`.
- Two new packages for the components, `iORM_FMX_FRX_RT` (runtime) and
  `iORM_FMX_FRX_DT` (design time), added to the group project, so that the
  core and FMX packages do not require FastReport. The registration unit was
  renamed in the last commit of the branch.


## 3. Notes

FMX only. The separate packages are what keeps FastReport an optional
dependency. A merge of `development` into the branch (commit `f7552c8d`) had
conflicts only in the package project files.
