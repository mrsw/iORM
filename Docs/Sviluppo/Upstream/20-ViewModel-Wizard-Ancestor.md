# ViewModel wizard: ancestor of the generated unit

Reference note for the original iORM author. Kind: fix (IDE wizard).

Fork reference: branch `fix_ioViewModel_Wizard` (commit `afb4b1fb`,
2026-05-20).


## 1. Problem

The wizard that creates a new ViewModel derived the ancestor name from the
chosen base class (removing the leading `T`). The commit message says only
"fixed inheritance of TioViewModel descendants returning 'DataModule' in
GetAncestorName": the wizard must produce a unit whose design-time ancestor
is `DataModule`, which the derived name did not guarantee.


## 2. Change

`TioViewModelWizardCreator.GetAncestorName` always returns `'DataModule'`
(the ancestor of the design-time form used by the unit template) instead of
deriving it from the base class name. One file changed,
`iORM.DT.ViewModel.Wizard.Creator.pas`; five lines removed and one added.
