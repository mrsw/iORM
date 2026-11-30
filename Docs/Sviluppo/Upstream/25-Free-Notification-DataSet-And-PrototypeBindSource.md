# Free notification in DataSet and PrototypeBindSource families

Reference note for the original iORM author. Kind: fix. It extends the fix
described in note 24.

Fork reference: branch `fix_Free_Notification_DataSet_And_Prototype_BindSources`
(commit `fa7091f5`, 2026-10-02, fork version `+mrsw.31`).


## 1. Change

The pattern introduced for the model presenters in note 24 is applied to
the two other families of bind sources:

- `TioDataSetCustom` / `TioDataSetMaster` and
- `TioPrototypeBindSourceCustom` / `TioPrototypeBindSourceMaster`

register for the free notification of `MasterBindSource`, `ETMfor`,
`SelectorFor` and `WhereBuilderFor` and reset the property when the
referenced bind source is destroyed, instead of keeping a dangling
reference.

`TioModelPresenterCustom.Notification` no longer goes through the `ETMfor`
property setter when the ETM bind source is destroyed (the setter raises an
exception if the bind source is active): it resets the private field.

The dangling references document (note 24) was updated: see its section on
the other references.
