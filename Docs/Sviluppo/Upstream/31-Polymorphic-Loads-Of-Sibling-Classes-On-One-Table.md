# Polymorphic loads of sibling classes on one table

Reference note for the original iORM author. It describes how a load by an
interface implemented by sibling classes mapped on the same table, without a
common mapped ancestor, now runs one query instead of one query per class.
It is application-agnostic and follows
`29-Polymorphic-Loads-With-A-Mapped-Common-Ancestor.md`, which covers the case
with a mapped common ancestor.

Fork reference: branch `fix_Interface_Load_Sibling_Classes_Same_Table_Single_Query`.


## 1. Summary

When an interface is implemented by classes mapped on the same table and
connection that have no common mapped ancestor, every class is its own far
ancestor (`FarAncestorClassSameInterfaceAndTableAndConnection`). The
resolver (`rmAllDistinctByConnectionAndTable`) groups the implementers by
connection, table **and** far ancestor, so it returns one class per far
ancestor, and `_DoLoadList` runs one query for each of them, appending the
results:

- the `ORDER BY` applies inside each query: the list comes out in blocks,
  one per class, each block sorted;
- the limit (`_Limit`, and so the progressive paging) applies inside each
  query too: every page takes a piece of every block.

The previous fix solves this by mapping the common ancestor on the same
table. That is not possible when the common ancestor is shared with classes
mapped on **other** tables (see section 2).

The loads by that interface now run one query for all the sibling classes on
the table, with one TrueClass condition per class in `OR`: `ORDER BY` and
limit apply to the whole list.


## 2. Scenario

```
TSubject                       abstract, no ioEntity
 +- TNaturalPerson             no ioEntity
 |    FiscalCode               [ioField('PersFiscalCode')]
 |   +- TProfessional          no ioEntity
 |   |   +- TEmployerProfessional  [ioEntity('Employers')], implements IEmployer
 |   +- TEmployee                  [ioEntity('Employees')], implements IEmployee
 +- TLegalEntity               no ioEntity
      FiscalCode               [ioField('FiscalCode')]
     +- TEmployerLegalEntity       [ioEntity('Employers')], implements IEmployer
```

Every role has its own table; the classes of the subjects are only
non-persisted bases. `TEmployerProfessional` and `TEmployerLegalEntity` are on
`Employers`, but their only common ancestor is `TSubject`, which is also the
ancestor of `TEmployee` on `Employees`: mapping it on `Employers` would be
wrong. A list of all the employers is loaded with
`io.Load<IEmployer>._OrderBy('[.SubjectName]')` and progressive paging.

Before the fix the list came out as `Alfa, Gamma` (legal entities) followed by
`Beta, Zeta` (professionals).


## 3. Fix

### 3.1 SiblingClassesVirtualMap

`TioMapContainer.BuildSiblingClassesVirtualMaps` (`iORM.Context.Container.pas`)
runs at startup, after `BuildTrueClassVirtualMapsAndRegisterAsDescendant`.
For every interface of the DI container it groups the entity implementers by
connection and table. Every group with more far ancestors gets a
`TioSiblingClassesVirtualMap` (`iORM.Context.Map.pas`):

- it is registered in the map container under
  `<SCVM>` + interface + `@` + connection + `.` + table
  (`TioMapContainer.SiblingClassesVirtualMapName`);
- it has the class reference and the table of the first sibling class;
- it has the properties of the TrueClassVirtualMaps of all the siblings
  (which already contain the properties of their descendants on the same
  table), copied with `CopyPropertiesToTrueClassVirtualMap`, so two
  properties with the same name on different fields are both in the select;
- `GetSiblingClassNames` returns the names of the siblings (the far
  ancestors).

A group is not built when one of its classes is on a table without TrueClass
or is a non-persisted entity: without the `ClassInfo` conditions the merged
query could not select the rows of the classes.

### 3.2 Resolver

New resolver mode `rmAllMergingSiblingsByConnectionAndTable`
(`iORM.Resolver.Interfaces.pas`). It works like
`rmAllDistinctByConnectionAndTable`, but for an interface, when a
SiblingClassesVirtualMap exists for the table and connection of an
implementer, it returns that map name once instead of one far ancestor per
class (`TioDependencyInjectionResolverBase.Resolve`).

Only `TioPersistenceStrategyDB` uses the new mode: `_DoLoadList`,
`_DoLoadObject`, `LoadDataSet`, `Count`, `Max`, `Min` and `Delete`. The callers
that need one map per class keep `rmAllDistinctByConnectionAndTable`: the
DBBuilder (foreign keys), the nested property where
(`TioWhereNestedPropResolver`, which checks that the property exists in each
class) and `CreateIndex` / `DropIndex`.

The callers loop over the resolved names and build a context with
`TioContextFactory.Context` or `TrueClassVirtualContextIfEnabled`. The map
container returns the SiblingClassesVirtualMap by its name, so the loops are
unchanged. `TrueClassVirtualContextIfEnabled` uses the map as it is, because
it is already a virtual map of all its classes.

### 3.3 TrueClass condition

`TioWhere.GetSqlWithTrueClass` (`iORM.Where.pas`) writes one condition per
sibling, in `OR` and in parentheses, after the user conditions, which are in
parentheses too:

```sql
WHERE (<user conditions>) AND (ClassInfo LIKE :P_ClassInfo_1 OR ClassInfo LIKE :P_ClassInfo_2)
```

`TioFDQuery.FillQueryWhereParams` (`iORM.DB.Query.FireDAC.pas`) sets
`P_ClassInfo_<n>` to `%<sibling class name>%`, with the same format used for
the single condition.

Every row is then loaded with the map of its own true class
(`ExtractTrueClassName`), as before.

### 3.4 Query cache

The SiblingClassesVirtualMap has the class reference of its first sibling, so
`TioQueryEngine.ComposeQueryIdentity` adds the sibling names to the query
identity: a cached query of the first sibling alone and the merged one do not
collide.

### 3.5 Property names: text tags and ambiguity

- `TioSqlItemsWhereText.GetSql` (`iORM.Where.SqlItems.pas`) translates the
  text tags (`[.SubjectName]`, also in `_OrderBy`) with
  `TioSqlTranslator.TranslateOnMap`. The self and interface tags are resolved
  on the SiblingClassesVirtualMap, not on the map of the first sibling class.
  So a tag on a property of another sibling (for example `[.LegalForm]`)
  works.
- A property name that the siblings map on different fields (`FiscalCode` on
  `PersFiscalCode` and on `FiscalCode`) cannot be resolved on one field in one
  query. `MarkAmbiguousPropertiesOfSiblingClassesVirtualMap` marks it, and
  `TioProperties.GetPropertyByName` raises
  `Context property "FiscalCode" is ambiguous ...` for a where, an order by,
  a `Max` or a `Min` on it, instead of silently using the field of one class.
  The loads by class are not affected. To filter or sort on such a property
  by the interface, map it on the same field in all the sibling classes.
- A where on a property of only one sibling (for example `LegalForm`) now
  works by the interface: before, it raised `property not found` in the
  queries of the other classes. The rows of the other classes have the field
  at `NULL`, so they are excluded.


## 4. Not changed

- Hierarchies with a mapped common ancestor on the same table: every class
  has the same far ancestor, there is no group, and the behavior is the one
  described in `29-Polymorphic-Loads-With-A-Mapped-Common-Ancestor.md`.
- Loads by class: they never use the new mode.
- Interfaces implemented by classes on **different** tables: still one
  query per table, with the order and the limit in blocks (backlog B1).


## 5. Verification

The fix was checked with a console harness on SQLite, using the scenario of
section 2 plus:

- a third class on `Employers` that does not implement `IEmployer`;
- a regression hierarchy with a mapped common ancestor.

46 checks, all passed:

- global order by, ascending and descending, by `IEmployer`;
- `_Limit(2, 1)` on the global order;
- filters on a common field, on a field of one sibling only, and with a text
  tag;
- `Count`, with and without a where;
- the ambiguity raised on `FiscalCode` in a where and in an order by, while
  the load by class on `FiscalCode` is unchanged;
- `LoadObject` by `IEmployer` and `BelongsTo(IEmployer)`, with the right true
  class;
- the class that does not implement the interface stays out of the
  `IEmployer` loads but is in the loads of an interface it does implement;
- the regression hierarchy is still ordered in one query.
