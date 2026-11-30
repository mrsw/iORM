# Changelog (fork mrsw/Soft4You)

This fork tracks its own patches on top of upstream (mauriziodm/iORM) via a
build-metadata suffix on `IORM_VERSION` (`Source/iORM.pas`), e.g.
`iORM 2 (beta 3.4)+mrsw.29`:

- The base part (`iORM 2 (beta 3.4)`) is upstream's own version string,
  updated only when merging from the `iORM-Upstream` remote tracking branch.
- The `+mrsw.N` suffix counts fork-local changes merged into `development`
  since the last upstream sync point, one per merged branch (or direct
  commit on `development`), bumped as part of the merge itself.
- `N` resets to 1 the next time an upstream merge updates the base version.

Only fork-local changes are listed here; upstream's own history stays in
`git log` (author `Maurizio Del Magno`) and is not duplicated.

## +mrsw.34 (2026-10-30)

- Fixed a random access violation when a ViewModel is destroyed: a detail bind
  source registered itself in the `FDetailBindSourceContainer` of its master but
  never left it, so a master destroyed after its details released interfaces of
  freed components in its destructor (`TComponent._Release`). The detail now
  unregisters itself from the master in its destructor, in
  `TioModelPresenterCustom`, `TioDataSetCustom` and
  `TioPrototypeBindSourceCustom`.
- `UnregisterDetailBindSource` had an inverted condition in the same three
  classes (`if not Contains then Remove`) and never removed anything.
- Fixed a random access violation when an adapter is destroyed, seen closing a
  dialog (`_IntfClear` in `CleanupInstance`): the destructor frees the
  `FDetailAdaptersContainer` through the interface but the field stayed
  assigned, so the compiler generated cleanup called `_Release` on a freed
  object, harmless until its memory was reused. The field is now reset without
  releasing it, in `TioActiveObjectBindSourceAdapter`,
  `TioActiveInterfaceObjectBindSourceAdapter`, `TioActiveListBindSourceAdapter`
  and `TioActiveInterfaceListBindSourceAdapter`.

## +mrsw.33 (2026-10-10)

- DBBuilder (Firebird): a table that does not exist yet in an already existing
  database is now created together with its foreign keys by the same update.
  Before, the analyzer called `AnalyzeForeignKeys` only for the tables that
  already existed, so the new table was created without foreign keys and they
  appeared only with the next update. New `AnalyzeForeignKeysOfNewTable` in
  `TioDBBuilderDBAnalyzer`, called by `TioDBBuilderDBAnalyzerFirebird.Analyze`:
  it marks all the foreign keys of the table as to be created and adds
  `taForeignKeys` to its changes (the table stays `stCreate`), then
  `AddOrAlterForeignKeys` adds them at the end of the script, after all the
  tables were created. Creation of a whole new database is not affected.
  Tried on an existing Firebird database: after dropping a table with a foreign
  key, one `UpdateSchema` created the table with its single foreign key and a
  second one added nothing.

## +mrsw.32 (2026-10-02)

- Defensive fixes for two more dangling references, without an observed
  failure (not exercised in a running application):
  - `TioWhere.FETMfor`: when the ETM bind source of a presenter, dataset or
    prototype bind source is destroyed, the new
    `TioCommonBSBehavior.ETMforDestroyed` also clears it in the where of the
    bind source and in the where of its adapter (until now only the private
    field was reset). Used by the `Notification` of `TioModelPresenterCustom`,
    `TioDataSetCustom` and `TioPrototypeBindSourceCustom`.
  - `TioDataSetCustom.Destroy` frees the internal adapter and now forgets the
    interface without releasing it (`TioBSABaseDataSet._ForgetFreedBindSourceAdapter`),
    like `TioModelPresenterCustom.Destroy`.
  The review of the remaining references is recorded in
  `Docs/Sviluppo/Upstream/24-Dangling-References-When-A-Source-Is-Destroyed-First.md`.
  (branch `fix_Dangling_ETMfor_In_Where_And_DataSet_Adapter`)

## +mrsw.31 (2026-10-02)

- Apply the free notification pattern of `+mrsw.30` to the other bind source
  families: `TioDataSetCustom` / `TioDataSetMaster` and
  `TioPrototypeBindSourceCustom` / `TioPrototypeBindSourceMaster` now register
  for the free notification of `MasterBindSource`, `ETMfor`, `SelectorFor` and
  `WhereBuilderFor` and reset the property when the referenced bind source is
  destroyed, instead of keeping a dangling reference.
- `TioModelPresenterCustom.Notification` no longer goes through the `ETMfor`
  property setter when the ETM bind source is destroyed (the setter raises an
  exception if the bind source is active): it resets the private field.
  (branch `fix_Free_Notification_DataSet_And_Prototype_BindSources`)

## +mrsw.30 (2026-10-02)

- Fix random access violation when an edit view is closed after the list
  view it was opened from: model presenters and natural adapters kept
  non-owning interface references to components destroyed first.
  `TioModelPresenterCustom` registers for the free notification of
  `MasterBindSource`, `SelectorFor` and `ETMfor` (and
  `TioModelPresenterMaster` of `WhereBuilderFor`) and resets the property
  when they are destroyed; the natural adapters (object and interface) do
  the same with their source adapter; `TioModelPresenterCustom.Destroy` no
  longer leaves `FBindSourceAdapter` assigned after freeing it. Adds
  `EioMasterBindSourceRecursionException` (a presenter cannot be its own
  `MasterBindSource`). The same pattern is NOT yet applied to the DataSet and
  PrototypeBindSource families nor to the other references listed in
  `Docs/Sviluppo/Upstream/24-Dangling-References-When-A-Source-Is-Destroyed-First.md`.
  (branches `fix_Natural_Adapter_Source_Free_Notification` and
  `fea_Manage_Free_Notification_Model_Presenter_Custom`)

## +mrsw.29 (2026-09-23)

- Fix `TioScript` silently ignoring failed statements in a script:
  `TFDScript.ScriptOptions.BreakOnError` defaults to `False`, so a failing
  DDL statement (e.g. an invalid `CREATE INDEX`) was skipped instead of
  aborting the script, and the transaction was committed as if everything
  had succeeded. `TioScript.Create` now sets `BreakOnError := True`, and
  `TioScript.Execute` additionally checks `TotalErrors` after
  `ExecuteScript` as a defense-in-depth safeguard.
  (branch `fix_TioScript_Silently_Ignores_Failed_Statements`)
