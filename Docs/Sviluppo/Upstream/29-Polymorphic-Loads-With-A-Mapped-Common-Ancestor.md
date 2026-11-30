# Polymorphic loads with a mapped common ancestor

Reference note for the original iORM author. It describes three defects in
the TrueClass (`tcSmart`) loading of a class hierarchy mapped on a single
table, how they were found, their root causes and how they were fixed. It is
application-agnostic: the scenario is a hierarchy of "subjects" (natural
persons, legal entities) on one table, nothing more.

Fork reference: branch `fix_TrueClass_Virtual_Map_Same_Property_Name_Different_Field`
(commit `2f9dca60`).


## 1. Summary

When several classes are mapped on the same table, a load by an interface
implemented by more of them builds its select on a **TrueClassVirtualMap**
(a map with the properties of all the classes on the table) and then loads
every row with the map of its own true class (the one written in
`ClassInfo`).

Until now there was **one** virtual map per table branch, owned by the
progenitor (the highest mapped ancestor on the same table), and the
properties of the descendants were copied into it **by name**. As long as
the common ancestor is not mapped, every top class of the hierarchy is its
own progenitor and nothing goes wrong. As soon as the common ancestor is
mapped (for example to get a global `ORDER BY`, see section 2), three
defects show up:

1. **Select without a field.** Two descendants with a property of the same
   name mapped on different fields: only one of the two fields reaches the
   select, the other class fails with `Field '<Table>_<Field>' not found`.
2. **Property names resolved on the wrong class.** A where on that property
   by the interface of one descendant is translated on the shared virtual
   map, so it may use the field of the other descendant: wrong results,
   without errors.
3. **OR bypassing the TrueClass condition.** The `ClassInfo LIKE` condition
   is appended to the user conditions with `AND`, without parentheses: an
   `OR` among the user conditions returns rows of other classes, which end
   up in a list typed for one class (`EInvalidCast`, or a missing field when
   the object is made with a map that does not have that field).

The third one existed before too, but it was harmless as long as every class
resolved its property names on its own fields.


## 2. Scenario

```
TSubject                 abstract, [ioEntity('Subjects')], no diImplements
 +- TNaturalPerson       [ioEntity('Subjects'), diImplements(INaturalPerson)]
 |    FiscalCode         [ioField('PersFiscalCode')]
 |   +- TProfessional    [ioEntity('Subjects'), diImplements(IProfessional)]
 +- TLegalEntity         [ioEntity('Subjects'), diImplements(ILegalEntity)]
      FiscalCode         [ioField('LEFiscalCode')]
     +- TCompany         [ioEntity('Subjects'), diImplements(ICompany)]
          VATId
```

`ISubject` is implemented by `TSubject`; a list of all the subjects is
loaded with `io.LoadList<TList<ISubject>>` and an order by on the name.

**Why the common ancestor gets mapped.** Without `[ioEntity]` on `TSubject`,
`TioDependencyInjectionResolverBase.Resolve` (mode
`rmAllDistinctByConnectionAndTable`) groups the implementers by connection,
table and `FarAncestorClassSameInterfaceAndTableAndConnection`: since the
common class is not mapped, `TNaturalPerson` and `TLegalEntity` are two
groups and `_DoLoadList` runs one query per group, appending the results.
The order by (and `_Limit`) then applies inside each query, not to the
whole list: the list comes out in blocks, natural persons first, then legal
entities, each block sorted. Mapping `TSubject` (without `diImplements`,
since it is abstract) makes it the far ancestor of every class: one query,
global order by. That is where the three defects of section 1 appeared.

The existing rows need no change: `ClassInfo` already contains the whole RTTI
ancestor chain (`TioTrueClass.SetTable`), mapped or not, so `<TSubject>` is
already in every row.


## 3. Symptoms

- Opening the list of the subjects (load by `ISubject`):
  `EDatabaseError: Field 'Subjects_PersFiscalCode' not found`.
- After fixing the select only (see 5.1): a search by fiscal code on
  `ILegalEntity` / `INaturalPerson` finds nothing or the wrong rows, and a
  search like `FiscalCode LIKE x OR VATId LIKE x` by `ILegalEntity` raises
  `EInvalidCast` when `x` matches rows of both branches.


## 4. Root causes

### 4.1 One shared virtual map, properties copied by name

`TioMap.BuildTrueClassVirtualMap` (`iORM.Context.Map.pas`) looked for the
progenitor on the same table and connection
(`_FindProgenitorSameTableAndConnection`), created its virtual map and copied
the properties of the current class into it:

```pascal
procedure TioMap.BuildTrueClassVirtualMap;
begin
  FTrueClassVirtualMap := _FindProgenitorSameTableAndConnection;
  if not FTrueClassVirtualMap.IsTrueClassVirtualMap then
    FTrueClassVirtualMap := TioMapContainer.AddTrueClassVirtualMap(FTrueClassVirtualMap);
  FProperties.CopyPropertiesToTrueClassVirtualMap(FTrueClassVirtualMap.GetProperties);
end;
```

and `TioProperties.CopyPropertiesToTrueClassVirtualMap`
(`iORM.Context.Properties.pas`) skipped a property when one with the same
**name** was already there:

```pascal
  for LProperty in FPropertyItems do
    if not ATrueClassVirtualMapProperties.PropertyExists(LProperty.GetName) then
      ATrueClassVirtualMapProperties.Add(LProperty);
```

With `TSubject` mapped, every class of the table shares the virtual map of
`TSubject`. `FiscalCode` of the first class processed is kept, the other
is dropped: the select (`TioSqlGenerator.GenerateSqlSelect`, built on the
virtual map) lacks one of the two fields, while the object maker of the true
class (`_DoLoadList`, `ExtractTrueClassName`) reads it by alias.

### 4.2 Where and order by resolved on the shared virtual map

`TioContextFactory.TrueClassVirtualContextIfEnabled` builds the load context
on `LMap.GetTrueClassVirtualMap`, and the where is translated on that map
(`AContext.Where.GetSqlWithTrueClass(AContext.Map, ...)` in
`iORM.DB.Interfaces.pas`; `GetPropertyByName` returns the first property
with that name). With one map shared by the whole table, a where on
`FiscalCode` by `ILegalEntity` may be translated on `PersFiscalCode`.

Before mapping `TSubject` this was correct by construction, because
`TLegalEntity` and `TNaturalPerson` were two progenitors with two virtual
maps.

### 4.3 TrueClass condition appended without parentheses

`TioWhere.GetSqlWithTrueClass` (`iORM.Where.pas`):

```pascal
  Result := Self.GetSql(AMap);
  if AIsTrueClass then
  begin
    if Result = '' then
      Result := 'WHERE '
    else
      Result := Result + ' AND ';
    Result := Result + ATrueClass.GetSqlFieldName + ' LIKE :' + ATrueClass.GetSqlParamName;
  end;
```

produces `WHERE A OR B AND ClassInfo LIKE :P_ClassInfo`, that is
`A OR (B AND ClassInfo ...)`: the rows matching `A` are returned whatever
their class.


## 5. Fix

### 5.1 Same name, different field: both in the virtual map

`TioProperties.CopyPropertiesToTrueClassVirtualMap`: a property is skipped
only if one with the same name exists **and** they are not two select
compliant properties on different fields.

```pascal
procedure TioProperties.CopyPropertiesToTrueClassVirtualMap(const ATrueClassVirtualMapProperties: IioProperties);
var
  LProperty: IioProperty;

  function _SamePropertyExists(const AProperty: IioProperty): Boolean;
  var
    LExistingProperty: IioProperty;
  begin
    Result := False;
    for LExistingProperty in ATrueClassVirtualMapProperties do
      if LExistingProperty.GetName.ToUpper.Equals(AProperty.GetName.ToUpper) and
        not (LExistingProperty.IsSqlSelectRequestCompliant and AProperty.IsSqlSelectRequestCompliant and
        not LExistingProperty.GetSqlFieldName(True).ToUpper.Equals(AProperty.GetSqlFieldName(True).ToUpper)) then
        Exit(True);
  end;

begin
  // Copy owned properties to TrueClassVirtualMap.Properties if not already exists
  for LProperty in FPropertyItems do
    if not _SamePropertyExists(LProperty) then
      ATrueClassVirtualMapProperties.Add(LProperty);
  ...
```

Properties with the same name and field (`ID`, inherited properties) stay
single as before; relations (`HasMany`/`HasOne`) and non persisted
properties are not select compliant and stay single too.

### 5.2 One virtual map per entity

Every entity now has **its own** virtual map: its own properties first, then
the properties of all its descendants mapped on the same table and
connection.

`iORM.Context.Map.pas` (`_FindProgenitorSameTableAndConnection` removed):

```pascal
procedure TioMap.BuildTrueClassVirtualMap;
begin
  FTrueClassVirtualMap := TioMapContainer.AddTrueClassVirtualMap(Self);
  FProperties.CopyPropertiesToTrueClassVirtualMap(FTrueClassVirtualMap.GetProperties);
end;

procedure TioMap.CopyPropertiesToAncestorsTrueClassVirtualMaps;
var
  LCurrentRttiInstanceType: TRttiInstanceType;
  LCurrentMap: IioMap;
begin
  LCurrentRttiInstanceType := FRttiType.BaseType;
  while LCurrentRttiInstanceType <> nil do
  begin
    if TioMapContainer.Exist(LCurrentRttiInstanceType.Name) then
    begin
      LCurrentMap := TioMapContainer.GetMap(LCurrentRttiInstanceType.Name, False);
      if (LCurrentMap.GetTable.TableName = FTable.TableName) and (LCurrentMap.GetTable.GetConnectionDefName = FTable.GetConnectionDefName) then
        FProperties.CopyPropertiesToTrueClassVirtualMap(LCurrentMap.GetTrueClassVirtualMap.GetProperties);
    end;
    LCurrentRttiInstanceType := LCurrentRttiInstanceType.BaseType;
  end;
end;
```

`CopyPropertiesToAncestorsTrueClassVirtualMaps` is also declared in `IioMap`
(`iORM.Context.Map.Interfaces.pas`). `TioMapContainer.BuildTrueClassVirtualMapsAndRegisterAsDescendant`
(`iORM.Context.Container.pas`) calls it in a **second pass**, after every
virtual map exists, so that every virtual map starts with the properties of
its own class:

```pascal
  for LKey in LKeyArray do
  begin
    LMap := FInternalContainer.Items[LKey].GetMap;
    if not LMap.IsTrueClassVirtualMap then
      LMap.CopyPropertiesToAncestorsTrueClassVirtualMaps;
  end;
```

Result: a load by `ILegalEntity` uses the virtual map of `TLegalEntity`
(`FiscalCode` on `LEFiscalCode`, plus `VATId` of `TCompany`), exactly the
content it had before `TSubject` was mapped; only the virtual map of
`TSubject` contains both fiscal code fields. For a hierarchy whose top
classes are the progenitors (no mapped common ancestor) the virtual maps of
the progenitors have the same content as before. The virtual map of an
intermediate or leaf class (for example `TCompany`) is now narrower than
before (its own subtree instead of the whole branch): its loads are filtered
by `ClassInfo` on that subtree anyway, so only fields that no returned row
can use are left out of the select.

### 5.3 Parentheses around the user conditions

`TioWhere.GetSqlWithTrueClass`:

```pascal
function TioWhere.GetSqlWithTrueClass(const AMap: IioMap; const AIsTrueClass: Boolean; const ATrueClass: IioTrueClass): String;
begin
  Result := Self.GetSql(AMap, False);
  if AIsTrueClass then
  begin
    if Result = '' then
      Result := 'WHERE '
    else
      Result := 'WHERE (' + Result + ') AND ';
    Result := Result + ATrueClass.GetSqlFieldName + ' LIKE :' + ATrueClass.GetSqlParamName;
  end
  else if Result <> '' then
    Result := 'WHERE ' + Result;
end;
```

Without a TrueClass condition the result is the same as before.


## 6. Verification

A standalone console harness (Firebird, throw-away database) with a mock
hierarchy on one table:

```
THarnessBasePlan              [ioEntity, diImplements]
 +- THarnessPlan              intermediate, [ioEntity] only (variant) or no attributes
 |   +- THarnessOrdinaryPlan  [ioEntity, diImplements]  Code on field OrdinaryCode
 |   +- THarnessDebtPlan      [ioEntity, diImplements]  Code on field DebtCode
 +- THarnessExtensionPlan     [ioEntity, diImplements]
```

Data: ordinary A (`Code = ORD-1`, status 1), ordinary B (`Code = SHARED`,
status 2), debt C (`Code = SHARED`, status 1), extension D (status 1).
Checks on the same-name property:

- 9a: load by the intermediate interface, every object has the value of its
  own field;
- 9b: `Code = ORD-1` and `Code = SHARED` by the ordinary interface, `Code =
  SHARED` by the debt interface: one row each;
- 9c: `Status = 1 OR Description = 'Debt C'` by the ordinary interface: only
  ordinary A (status 1 also matches debt C and extension D).

Plus the earlier checks (loads by every interface, by Id, where/order by,
creation for the intermediate interface, rows with an old `ClassInfo`,
`HasMany` details).

| iORM | Result | Notes |
|---|---|---|
| `development` (before the fix) | 8 passed, 13 failed | every load that meets an ordinary plan: `Field 'HarnessPlans_OrdinaryCode' not found`; 9b by the ordinary interface: 0 rows (`Code` resolved on `DebtCode`) |
| fix without 5.3 | 19 passed, 2 failed | 9c: the debt row is loaded with the ordinary map, `Field 'HarnessPlans_DebtCode' not found` |
| complete fix | 20 passed, 1 failed | the failure is informative and expected: a row whose `ClassInfo` names the intermediate class is loaded as that class |
| complete fix, intermediate class without attributes | 18 passed, 3 failed | the known effects of an unmapped common ancestor (order by per query, old rows not loaded); section 9 passes |

The fix was also verified in a real application with the subject hierarchy
of section 2: the list of the subjects opens and is sorted as a whole, and
the searches by name, fiscal code and VAT number (loads by the leaf
interfaces, with OR conditions) work without errors.


## 7. Known gaps and open questions

- In the virtual map of the common ancestor the property name is still
  ambiguous (two `FiscalCode`): a where on it by `ISubject` uses the first
  one found. It has no clear meaning anyway; an explicit error might be
  preferable.
- The virtual maps are used only by the load contexts
  (`TioContextFactory.TrueClassVirtualContextIfEnabled`); DBBuilder, insert,
  update and delete do not use them and are unchanged.
- Without a mapped common ancestor the order by and `_Limit` still apply per
  query (section 2). Mapping the ancestor is now a working way around it;
  a fix in the resolver itself was not attempted.


## 8. Files

- `Source/iORM.Context.Properties.pas`
- `Source/iORM.Context.Map.pas`
- `Source/iORM.Context.Map.Interfaces.pas`
- `Source/iORM.Context.Container.pas`
- `Source/iORM.Where.pas`
