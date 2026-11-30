# Checked property on VMAction and ViewAction

Reference note for the original iORM author. Kind: addition.

Fork reference: branch `fea_Add_Checked_Property_To_ioVMAction`
(commit `ed9014b4`, 2025-05-02).


## 1. Motivation

`TioVMAction` already propagates `Enabled` and `Visible` to the view actions
bound to it (each `TioViewAction` has `EnabledLinkedToVMAction` and
`VisibleLinkedToVMAction`). There was no equivalent for the checked state, so
a toggle action (for example a menu item or a button with a pressed state)
had to be kept in sync by hand from the view.


## 2. Change

- `IioVMAction` / `TioVMActionCustom`: new `Checked: Boolean` property
  (default `False`). Setting it propagates the value to every bound view
  action that has `CheckedLinkedToVMAction = True`.
- `IioViewAction` / `TioViewAction` (VCL and FMX): new `Checked` property
  (the standard `TAction.Checked` is redeclared so that the setter can
  notify the VM action) and new `CheckedLinkedToVMAction` property
  (default `True`).
- When a view action is registered on a VM action, the current `Checked`
  value of the VM action is copied to it, like it already happens for
  `Enabled` and `Visible`.
- A view action that changes its own `Checked` value writes it to the VM
  action, so the two stay aligned in both directions.

Files: `iORM.MVVM.Interfaces`, `iORM.MVVM.VMAction`, `iORM.StdActions.Fmx`,
`iORM.StdActions.Vcl`, and the Professional runtime package project.


## 3. Something unrelated in the same commit

The same commit also wraps the body of `TioVMActionCustom.Update` (the
notification of `DoBeforeUpdate`, the internal update and `DoAfterUpdate`) in
a `try ... except end` that **swallows every exception** (marked in the code
as a 2025-02-11 change). It is not needed by the `Checked` property. It hides
errors raised by the application's `OnUpdate` handlers, so you may prefer
not to take it. It is reported here only because it is in the diff.
