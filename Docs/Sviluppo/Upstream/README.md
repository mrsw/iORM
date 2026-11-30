# Notes for the original iORM author

One note per problem, fix or addition of the fork (`mrsw`), in the order in
which they were merged into the fork `development`. Every note is written to
be read without knowing the application that motivated it: it states the
problem, the change, the files and the caveats, and gives the fork branch and
commit so that the diff can be read.

Base of the comparison: upstream commit `cb84fdbc` ("iORM 3 (beta 3.4)").
The fork versions (`+mrsw.N`) are in `CHANGELOG.md` at the root of the
repository.

Not documented here, because they are not changes to the library: the
`.gitignore`, the changelog and version bumps, the open backlog.

| # | Note | Kind | Fork branch | Merged |
|---|---|---|---|---|
| 01 | [Checked Property On VMAction](01-Checked-Property-On-VMAction.md) | addition | `fea_Add_Checked_Property_To_ioVMAction` | 2025-05-02 |
| 02 | [General Fixes ViewModel Cleanup And Username Length](02-General-Fixes-ViewModel-Cleanup-And-Username-Length.md) | fixes | `fix_General_Fixes_And_Improvements` | 2025-05-02 |
| 03 | [Where In Operator And TDate Overloads](03-Where-In-Operator-And-TDate-Overloads.md) | addition | `fea_Add_New_Operators_To_TioWhere` | 2025-05-03 |
| 04 | [Professional Packages Suffix And Missing Units](04-Professional-Packages-Suffix-And-Missing-Units.md) | packaging | `fix_Packages_Suffix_Auto`, `fix_Missing_Units` | 2025-05-03 |
| 05 | [Detail Container Not Created On Unregister](05-Detail-Container-Not-Created-On-Unregister.md) | fix | `fix_Disabling_Creation_Of_DetailBindSourceContainer_On_UnregisterDetailBindSource` | 2025-06-19 |
| 06 | [Separate Core VCL And FMX Packages](06-Separate-Core-VCL-And-FMX-Packages.md) | refactoring | `fea_Try_To_Create_Seaprate_VCL_and_FMX_Packages` | 2025-06-23 |
| 07 | [FastReport Model Presenter Component](07-FastReport-Model-Presenter-Component.md) | addition | `fea_Add_Fast_Report_Adapters_Components` | 2025-11-12 |
| 08 | [DBBuilder Refactoring Strategies And Schema](08-DBBuilder-Refactoring-Strategies-And-Schema.md) | refactoring | `ref_DBBuilder_Script_Generation` | 2025-11-12 |
| 09 | [DBBuilder Deterministic Shortened Identifiers](09-DBBuilder-Deterministic-Shortened-Identifiers.md) | fix | `ref_DBBuilder_Script_Generation`, `fea_Add_Drop_Indexes_ForeignKeys_To_DBBuilder`, `fix_Indexes_Names_Generation` | 2025-11-12 |
| 10 | [DBBuilder Indexes And Foreign Keys Update](10-DBBuilder-Indexes-And-Foreign-Keys-Update.md) | addition | `ref_DBBuilder_Script_Generation` | 2025-11-12 |
| 11 | [DBBuilder Drop Indexes And Foreign Keys](11-DBBuilder-Drop-Indexes-And-Foreign-Keys.md) | addition | `fea_Add_Drop_Indexes_ForeignKeys_To_DBBuilder` | 2025-11-15 |
| 12 | [DBBuilder SqlScript Header Schema Footer](12-DBBuilder-SqlScript-Header-Schema-Footer.md) | refactoring | `ref_Refactoring_TioDBBuilderSqlScript` | 2025-11-20 |
| 13 | [TioScript Execute Result And Failed Statements](13-TioScript-Execute-Result-And-Failed-Statements.md) | fixes | `fea_TioScript_Change_Execute_Method_to_Function`, `fix_TioScript_Execute_Method_Result`, `fix_TioScript_Silently_Ignores_Failed_Statements` | 2025-12-11 / 2026-09-23 |
| 14 | [DBBuilder Field Length And Precision Changes](14-DBBuilder-Field-Length-And-Precision-Changes.md) | fix (with known defects) | `fix_Some_DBBuilder_Fixes` | 2025-12-18 |
| 15 | [Where TValue Overload](15-Where-TValue-Overload.md) | fix | `fix_Where_Where_method_Overload_TValue` | 2026-02-05 |
| 16 | [Framework Defines In DB Connection](16-Framework-Defines-In-DB-Connection.md) | fix | `fix_VCL_FMX_Defines_Changes` | 2026-02-05 |
| 17 | [ModelPresenter RefreshDetails](17-ModelPresenter-RefreshDetails.md) | addition | (commit on development) | 2026-04-16 |
| 18 | [FastReport DataSet Component](18-FastReport-DataSet-Component.md) | addition | (commit on development) | 2026-04-16 |
| 19 | [DBBuilder CreateDB And UpdateDB Split](19-DBBuilder-CreateDB-And-UpdateDB-Split.md) | refactoring | `ref_DBBuilder` | 2026-05-20 |
| 20 | [ViewModel Wizard Ancestor](20-ViewModel-Wizard-Ancestor.md) | fix | `fix_ioViewModel_Wizard` | 2026-05-20 |
| 21 | [Master List With Detail List](21-Master-List-With-Detail-List.md) | fix | `fix_Master_W_List_Detail_W_List` | 2026-07-14 |
| 22 | [Count Uninitialized Result](22-Count-Uninitialized-Result.md) | fix | (commit on development) | 2026-08-12 |
| 23 | [ViewContextRegisterItem Reentrant DisposeOf](23-ViewContextRegisterItem-Reentrant-DisposeOf.md) | fix | `fix_ViewContextRegisterItem_Reentrant_DisposeOf` | 2026-08-12 |
| 24 | [Dangling References When A Source Is Destroyed First](24-Dangling-References-When-A-Source-Is-Destroyed-First.md) | fix | `fix_Natural_Adapter_Source_Free_Notification` | 2026-10-02 |
| 25 | [Free Notification DataSet And PrototypeBindSource](25-Free-Notification-DataSet-And-PrototypeBindSource.md) | fix | `fix_Free_Notification_DataSet_And_Prototype_BindSources` | 2026-10-02 |
| 26 | [ETMfor Cleared In Where And DataSet Adapter](26-ETMfor-Cleared-In-Where-And-DataSet-Adapter.md) | fix | `fix_Dangling_ETMfor_In_Where_And_DataSet_Adapter` | 2026-10-02 |
| 27 | [DBBuilder New Table Foreign Keys On Update](27-DBBuilder-New-Table-Foreign-Keys-On-Update.md) | fix | `fix_UpdateSchema_New_Tables_Foreign_Keys` | 2026-10-10 |
| 28 | [Detail BindSource Unregister From Master](28-Detail-BindSource-Unregister-From-Master.md) | fix | `fix_Detail_BindSource_Unregister_From_Master` | 2026-10-30 |
| 29 | [Polymorphic Loads With A Mapped Common Ancestor](29-Polymorphic-Loads-With-A-Mapped-Common-Ancestor.md) | fix | `fix_TrueClass_Virtual_Map_Same_Property_Name_Different_Field` | 2026-11-06 |
| 30 | [Where In Values As SQL Literals](30-Where-In-Values-As-SQL-Literals.md) | fix | `fix_Where_In_Values_Sql` | 2026-11-17 |
| 31 | [Polymorphic Loads Of Sibling Classes On One Table](31-Polymorphic-Loads-Of-Sibling-Classes-On-One-Table.md) | addition | `fix_Interface_Load_Sibling_Classes_Same_Table_Single_Query` | 2026-11-30 |


## Cautions found while writing the notes

- Note 01: the same commit swallows every exception in
  `TioVMActionCustom.Update`; probably not to be taken.
- Note 02 mixes unrelated small changes; items 4 and 6 are fork specific.
- Note 14: two defects in the Firebird SQL generator (the data copy of
  `BuildRecreateFieldSql` and a missing placeholder in `BuildAlterFieldSql`).
- Notes 21 and 22: the diffs contain encoding-only changes of accented
  characters in comments; read them with `git diff -w`.
