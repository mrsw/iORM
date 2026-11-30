# `UnregisterDetailBindSource` must not create the details container

Reference note for the original iORM author. Kind: fix.

Fork reference: branch
`fix_Disabling_Creation_Of_DetailBindSourceContainer_On_UnregisterDetailBindSource`
(commit `4acef597`, 2025-06-19).


## 1. Problem

`TioModelPresenterCustom.UnregisterDetailBindSource` created
`FDetailBindSourceContainer` when it was not assigned, only to find out that
the bind source to remove was not in it. An unregistration at destruction
time therefore allocated a list that nobody would ever free or use.


## 2. Change

If the container was never created, the method now simply exits. Nothing else
changes. (The condition of the method had a second defect, found later: see
note 28.)
