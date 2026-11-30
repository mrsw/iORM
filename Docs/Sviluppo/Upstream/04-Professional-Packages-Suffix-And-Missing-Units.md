# Professional packages: `(Auto)` suffix and missing units

Reference note for the original iORM author. Kind: packaging fixes.

Fork references:

- branch `fix_Packages_Suffix_Auto` (commit `636b29eb`, 2025-05-02);
- branch `fix_Missing_Units` (commit `d2a4a3c2`, 2025-05-03) and a follow-up
  commit `8633bce0` that removes a sample project added by mistake to the
  group project.


## 1. Changes

- `iORM_RT` and `iORM_DT` (Delphi Professional) now carry the `{$LIBSUFFIX
  AUTO}` suffix (shown as `(Auto)` in the IDE), so the same package source
  builds for each Delphi version without renaming.
- Units that were missing from the Professional **runtime** package
  (`iORM_RT.dpk` / `.dproj`) were added, together with the group project
  entries. The sample project that had been added to the group project by
  mistake was removed again.


## 2. Notes

The package structure was split soon after (note 06), so these two fixes
only matter for the history. They are listed to explain the later project
files.
