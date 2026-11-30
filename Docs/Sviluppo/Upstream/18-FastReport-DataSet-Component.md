# FastReport component for `TioDataSet`

Reference note for the original iORM author. Kind: addition.

Fork reference: commit `197a38c9` directly on `development` (2026-04-16).
It follows the component for the model presenters (note 07).


## 1. Change

- New `TioFastReportDataSetDataSet` (`iORM.MVVM.FMX.FastReportDataset`), a
  `TfrxUserDataSet` descendant with a published `Dataset: TioDatasetCustom`
  property, with the same behaviour as the model presenter component: it
  maps `Open`, `Close`, `First`, `Next`, `Prior`, `Eof` and `RecordCount`
  onto the iORM dataset and does nothing at design time.
- Registration in `iORM.FMX.FastReport.Register` and in the
  `iORM_FMX_FRX_RT` package.
- In `TioFastReportModelPresenterDataSet.SetModelPresenter`, when the
  property is set to `nil` the free notification subscription on the
  current presenter is removed (`RemoveFreeNotification`): without it the
  component kept being notified by a presenter it no longer referred to.
