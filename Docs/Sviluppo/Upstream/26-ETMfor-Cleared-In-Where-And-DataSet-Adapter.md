# `ETMfor` cleared also in the where objects; DataSet forgets its freed adapter

Reference note for the original iORM author. Kind: defensive fix (not seen
failing in a running application). It follows notes 24 and 25.

Fork reference: branch `fix_Dangling_ETMfor_In_Where_And_DataSet_Adapter`
(commit `1bc500b9`, 2026-10-02, fork version `+mrsw.32`).


## 1. Change

- `TioCommonBSBehavior.ETMforDestroyed` (new): when the ETM bind source of a
  presenter, dataset or prototype bind source is destroyed it clears the
  `ETMfor` also in the **where of the bind source** and in the **where of its
  adapter**; until then only the private field was reset and the `TioWhere`
  kept a dangling reference. Used by the `Notification` of
  `TioModelPresenterCustom`, `TioDataSetCustom` and
  `TioPrototypeBindSourceCustom`.
- `TioDataSetCustom.Destroy` frees the internal adapter and now forgets the
  interface without releasing it (`TioBSABaseDataSet._ForgetFreedBindSourceAdapter`),
  like `TioModelPresenterCustom.Destroy`.
- The review of the remaining references is recorded in note 24.
