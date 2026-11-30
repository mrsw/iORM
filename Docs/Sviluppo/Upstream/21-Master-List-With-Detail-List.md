# Master presenter with a list and a detail presenter with a list ("No adapter")

Reference note for the original iORM author. Kind: fix.

Fork reference: branch `fix_Master_W_List_Detail_W_List`
(commits `c286fc2a` and `9b1916c6`, 2026-07-14). The first one was written
with the help of an AI assistant (the message says so).


## 1. Problem

With a master `TioModelPresenter` shown in a list and a detail presenter
shown in a list too (the detail being shown in another view), opening the
views raised **"No adapter"**: the bind source of the detail view tried to
open before the detail adapter of the master existed, and the adapters could
also be created twice (a duplicate key in the dictionary of the detail
adapters).


## 2. Change

- `TioDetailAdaptersContainer.NewDetailBindSourceAdapter`: if an adapter for
  the master property already exists (for example created by
  `ForceDetailAdaptersCreation` while the `_CreateAdapter` of the detail
  presenter is still on the stack) it is returned instead of creating a
  second one.
- `TioActiveListBindSourceAdapter`: the master object is set on the details
  container only if `Current` is assigned.
- New `HasActiveAdapter` in `IioBindSource` and `TioModelPresenterCustom`
  (true if the adapter field is assigned, without creating it).
- `TioModelBindSource.SetActive`: if the adapter still cannot be obtained
  (the presenter's detail adapter does not exist yet because the pairing
  has not happened) it exits silently at run time. The presenter will open
  it later.
- `TioModelPresenterCustom.RegisterViewBindSource`: the `Open` of a registered
  view bind source is deferred with `TThread.ForceQueue`, so that the
  component has finished `Loaded` (`FioLoaded = True`) when it reaches
  `_CreateAdapter`; without the deferral the guard above exits too early
  and the bind source never gets its adapter. The second commit fixes the
  opening of the presenters that stopped working after the first one.
- Analogous changes in `TioDataSetCustom` and `TioPrototypeBindSourceCustom`
  (same files list of the commit: please read the diff).


## 3. Notes

The diff of the commit contains many lines in which only the encoding of the
accented characters in the comments changed (files re-saved in a different
code page): use a whitespace-insensitive diff (`git diff -w`) to see the
real changes, which are a few tens of lines.
