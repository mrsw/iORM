# General fixes: ViewModel cleanup, username length, ETM time slot

Reference note for the original iORM author. Kind: miscellaneous fixes (one
commit, several unrelated small changes).

Fork reference: branch `fix_General_Fixes_And_Improvements`
(commit `584c80f3`, 2025-05-02).


## 1. Changes

1. **`IO_USERNAME_LENGTH`** (`iORM.CommonTypes`) raised from 30 to 32 (the
   length of the user name field created for the ETM / synchro tables).
2. **`TioVMActionContainer.Destroy`**: before freeing the container the
   registered actions are removed by name (`Remove`), so that the cleanup
   code of each action runs. The loop enumerates `FContainer.Keys` while
   `Remove` modifies the container: worth a second look on your side.
3. **`TioViewModel.Destroy`**: `FVMActionContainer`, `FViewRegister` and
   `FLocalVCProviderRegister` are set to `nil` at the start of the
   destructor, to force the release of those interface references while the
   view model is still alive.
4. **`TioViewRegisterMVVM.ReleaseAllViewContexts`**: the platform
   distinction was commented out. Before, every platform but uniGUI started
   the `FFreeViewsTimer` and released the view contexts from the timer;
   now `_PostponedReleaseAllViewContexts` is always called directly.
5. **`TioEtmCustomTimeSlot.Create`**: `FDateAndTime := Now` is set when the
   time slot is created.
6. **Synchro log items**: the `[ioEntity('SYNCHRO_LOG', mmProperties)]`
   attribute of `TioCustomSynchroStrategy_LogItem` and
   `TioEtmSynchroStrategy_LogItem` was commented out. The commit message
   calls it "temporary": it is a local workaround of the fork, not a
   proposal.


## 2. Notes

Items 1, 3 and 5 are safe to take as they are. Items 4 and 6 depend on how
the fork application is used (4 changes the timing of the release of the
view contexts, 6 disables a feature): evaluate them before merging.
