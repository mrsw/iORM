# Ordinamento/paging errato su interfacce implementate da più classi

**Branch**: `fix_MultiClass_Interface_OrderBy_SameTable` (da `development`)
**Stato**: analisi in corso, causa non ancora confermata — serve un test a runtime prima di scrivere codice.

---

## 1. Il problema

iORM, essendo basato su interfacce, permette che più classi diverse implementino la stessa interfaccia e vengano salvate nella stessa tabella (gerarchia di classi/interfacce con TrueClass). Query aggiuntive su DB multipli sono un'estensione dello stesso tema ma **fuori scope per ora** — si lavora solo sul caso singolo DB.

**Sintomo**: caricando una lista tramite un'interfaccia comune a più classi mappate sulla stessa tabella, con un `ORDER BY` richiesto, il risultato non è una lista globalmente ordinata: sono N blocchi (uno per classe risolta), ciascuno ordinato al proprio interno, concatenati in sequenza.

**Perché non si può sistemare riordinando la lista Delphi dopo il fetch**: il paging (`LIMIT`/`OFFSET`, gestito da `TioCommonBSAPageManager`) è applicato **per query SQL**, non sul risultato finale. Se ci sono N classi risolte, ogni query applica il proprio `LIMIT`/`OFFSET` indipendentemente — la pagina richiesta (es. righe 21-30) viene già tagliata in modo sbagliato *prima* che un riordino Delphi possa intervenire; i dati mancanti per una pagina globale corretta sono già stati scartati dal database.

## 2. Scenario di test concreto (fornito dall'utente)

```
ISubject <- IFisicalPerson <- IProfessional      (interfacce)
TSubject <- TFisicalPerson <- TProfessional      (classi)
```

- `TSubject`: **non mappato** (nessun `[ioEntity]`).
- `TFisicalPerson`:
  ```delphi
  [ioEntity('Subjects')]
  [diImplements(IFisicalPerson)]
  TFisicalPerson = class(TSubject, IFisicalPerson)
  ```
- `TProfessional`:
  ```delphi
  [ioEntity('Subjects')]
  [diImplements(IProfessional)]
  TProfessional = class(TFisicalPerson, IProfessional)
  ```

Il caricamento che manifesta il bug è una `Where<ISubject>...ToList` (o equivalente) — cioè si interroga sull'interfaccia **più in alto** della gerarchia, non su una foglia.

## 3. Meccanismo attuale, tracciato nel codice

Il flusso di caricamento (`iORM.PersistenceStrategy.DB.pas`, es. `_DoLoadList` righe ~1042-1153, stesso pattern in `Count`/`LoadDataSet`/`_DoLoadObject`):

1. `TioResolverFactory.GetResolver(rsByDependencyInjection).Resolve(AWhere.TypeName, AWhere.TypeAlias, rmAllDistinctByConnectionAndTable)` risolve l'interfaccia in una lista di "tipi risolti" (`iORM.DependencyInjection.pas:2076-2131`, nested `_NestedResolveInterface`).
2. Per **ciascun** tipo risolto: crea un `Context`, apre una query separata (`GetQuerySelectList`), scorre i record, appende alla lista risultato (`for LResolvedTypeName in LResolvedTypeList`, riga ~1134).

Ogni query ha il proprio `ORDER BY` (`iORM.Where.pas:1059`, risolto sulla mappa della classe corrente) e il proprio `LIMIT`/`OFFSET` (Firebird: `iORM.DB.Firebird.SqlGenerator.pas:196-203`, `SELECT FIRST n SKIP m`).

**Se `Resolve` restituisce un solo tipo** (dedup corretto), tutto funziona: una sola query, un solo `ORDER BY`, un solo `LIMIT`/`OFFSET`, nessun problema. Il meccanismo di dedup è quindi il punto chiave.

## 4. Il meccanismo di dedup (dove si sospetta il bug)

Il dedup dell'interfaccia avviene per **`ConnectionDefName + TableName + FarAncestorClassSameInterfaceAndTableAndConnection`** (`iORM.DependencyInjection.pas:2104`) — se due classi implementanti la stessa interfaccia condividono questa chiave, vengono collassate in un solo tipo risolto.

`FarAncestorClassSameInterfaceAndTableAndConnection` viene calcolato **per ogni interfaccia implementata** da `TioUtilities.GetFarAncestorEntityImplementingInterfaceSameTableAndConnection` (`iORM.Utilities.pas:382-396`):

```delphi
Result := ARttiInstanceType;
LOriginalTableAndConnection := _ExtractAttributeInfoSign(ARttiInstanceType);
while (ARttiInstanceType <> nil) and Supports(ARttiInstanceType.MetaclassType, IID) do
begin
  LCurrentTableAndConnection := _ExtractAttributeInfoSign(ARttiInstanceType);
  if (LCurrentTableAndConnection = LOriginalTableAndConnection) then
    Result := ARttiInstanceType;
  ARttiInstanceType := ARttiInstanceType.BaseType;
end;
```

Risale gli antenati **finché implementano ancora la stessa interfaccia IID**, aggiornando `Result` solo se la "firma" tabella+connessione (`_ExtractAttributeInfoSign`, righe 700-727) coincide. Punto delicato: se un antenato **non ha `[ioEntity]` proprio** (come `TSubject` nello scenario), la sua firma di default ricade sul **nome della classe** (`iORM.Utilities.pas:707`), non sul nome tabella — quindi la risalita si ferma lì.

**Calcolo a mano per la chiave `"ISubject"`** (con `TSubject` non mappato, `TFisicalPerson`/`TProfessional` entrambe `[ioEntity('Subjects')]`): sia partendo da `TFisicalPerson` che da `TProfessional`, il risultato del calcolo è **`TFisicalPerson`** in entrambi i casi (si ferma a `TSubject` perché non ha `ioEntity` proprio). Quindi, *sulla carta*, le due classi dovrebbero deduplicare correttamente sotto la stessa chiave — cosa che contraddice il bug osservato. **La causa esatta non è stata confermata.**

### Elemento aggiuntivo trovato: doppio percorso di registrazione

Quando una classe ha `[ioEntity(...)]`, `iORM.Context.Container.pas` la registra **automaticamente** sotto ogni interfaccia implementata (righe ~449-462, via `ACurrentRttiInstanceType.GetImplementedInterfaces`, con `.AsEntity` e FarAncestor calcolato), **in aggiunta** a qualunque `[diImplements(...)]` esplicito scritto a mano (righe ~403-410/467-478 — questo percorso **non** chiama `.AsEntity` né imposta il FarAncestor). Le due registrazioni usano sub-chiavi diverse (l'automatica un prefisso tipo `AUTO_<NomeClasse>`, l'esplicita l'alias vuoto) quindi normalmente **non collidono**, e il resolver scarta comunque le voci con `IsEntity = False` (`iORM.DependencyInjection.pas:2094`, `if not LImplementer.IsEntity then Continue`). Non sembra la causa diretta per la chiave `"ISubject"` (che non ha `diImplements` esplicito), ma è un'area da tenere d'occhio.

### Incertezza non risolvibile da codice statico

Non è verificabile leggendo solo il codice se `TRttiInstanceType.GetImplementedInterfaces` per `TFisicalPerson` (dichiarata `class(TSubject, IFisicalPerson)`) restituisca **solo** `IFisicalPerson` oppure anche `ISubject` per transitività d'interfaccia. Se restituisce solo la prima, `TFisicalPerson` non verrebbe mai registrato automaticamente sotto la chiave `"ISubject"` nel DI container — a quel punto tutta la catena di dedup per quella chiave sarebbe da rivedere (e andrebbe capito come il resolver trova comunque le classi, dato che il caricamento un risultato lo restituisce).

## 5. Test da fare (PROSSIMO PASSO, prima di scrivere qualunque codice)

Mettere un breakpoint (o un log) su:

```
iORM.DependencyInjection.pas:2076
class function TioDependencyInjectionResolverBase.Resolve(...)
```

subito dopo la chiamata generata dalla `Where<ISubject>...ToList` (o dal metodo equivalente che manifesta il bug), e leggere **`Result.Count`** alla fine della funzione.

- **Se `Result.Count = 1`**: il resolver dedupe correttamente, il problema NON è nel resolver — va cercato altrove nella catena (probabile: dentro la singola query risolta, nella costruzione del `TrueClass`/`ClassInfo`, o nella materializzazione degli oggetti). Riprendere l'indagine da `iORM.Context.Factory.pas:130-145` (`TrueClassVirtualContextIfEnabled`) e verificare se `AContext.IsTrueClass` è effettivamente `True` per il tipo risolto, e se il campo discriminatore (`ClassInfo`) viene popolato/letto correttamente.
- **Se `Result.Count > 1`** (es. 2 o 3): conferma il problema di deduplica. Utile anche vedere **quali nomi classe** contiene la lista, per capire esattamente dove la catena di FarAncestor si rompe rispetto al calcolo a mano fatto sopra (punto 4).

Sarebbe utile anche, nello stesso momento, ispezionare direttamente il contenuto del DI container per la chiave `"ISUBJECT"` (`TioDependencyInjectionContainer.FContainer.Items['ISUBJECT']`, se accessibile da debugger) — quante voci ci sono, il loro `ClassName`, `IsEntity`, `FarAncestorClassSameInterfaceAndTableAndConnection`.

## 6. Percorsi di correzione possibili (da scegliere in base all'esito del test)

**A. Se il problema è nel dedup** (`Result.Count > 1` quando dovrebbe essere 1): correzione mirata nel meccanismo di calcolo del FarAncestor e/o nel doppio percorso di registrazione — non richiede una riprogettazione architetturale, è un bug da isolare e sistemare nella catena resolver/DI container.

**B. Se il problema è altrove** (dedup corretto, `Result.Count = 1`): indagare la costruzione/esecuzione della singola query TrueClass.

**C. Strategia di fondo, da tenere presente indipendentemente da A/B**: il caso "interfaccia implementata da classi su **tabelle diverse**" (non solo lo stesso-tavolo-TrueClass) resta architetturalmente garantito a produrre N query — per quello, se/quando servirà, la strategia proposta è una query a **due fasi** (non una UNION a riga intera, che richiede schemi di colonne identici tra i rami):
  1. *Fase 1 — "shallow union"*: per ogni tipo risolto, `SELECT <ID>, '<NomeClasse>' AS Discriminator, <campi ORDER BY aliasati con nome comune> FROM Tabella WHERE ...`, uniti con `UNION ALL`, **un solo** `ORDER BY` e **un solo** `LIMIT`/`OFFSET` sulla query esterna — il database determina l'ordine e la pagina corretti a livello globale.
  2. *Fase 2 — hydratation*: raggruppare gli ID della fase 1 per classe ed eseguire per ciascun gruppo una query di caricamento completo (`WHERE ID IN (...)`), poi ricomporre la lista finale nell'ordine determinato dalla fase 1 (riordino in memoria sicuro qui, perché il sottoinsieme di righe è già quello corretto).

  Questo pattern è lo stesso usato da altri ORM (Hibernate/EF Core) per "polymorphic query, table-per-type, con order+paging globali". Non necessario se il fix A/B risolve il caso realmente osservato (stessa tabella), ma resta la strada per il caso generale (tabelle diverse) se si vorrà affrontarlo in futuro.

## 7. File coinvolti finora nell'indagine (riferimento rapido)

- `iORM.PersistenceStrategy.DB.pas` — loop di caricamento per tipo risolto (`_DoLoadList`, `Count`, `LoadDataSet`, `_DoLoadObject`).
- `iORM.DependencyInjection.pas` — resolver (`TioDependencyInjectionResolverBase.Resolve`, riga 2076) e registrazione DI container (`Add`, `GetInterfaceImplementers`, `Execute`, riga ~766).
- `iORM.Context.Container.pas` — registrazione automatica delle entity come implementatrici di interfacce (righe ~440-462), calcolo FarAncestor per la modalità "descendant" (righe ~196-231).
- `iORM.Utilities.pas` — `GetFarAncestorEntityImplementingInterfaceSameTableAndConnection` (382-396), `GetFarAncestorEntityWithSameTableAndConnection` (398-411, usata per un percorso diverso), `_ExtractAttributeInfoSign` (700-727).
- `iORM.Context.Map.pas` — `_FindProgenitorSameTableAndConnection` (104-127), implementazione alternativa/più robusta dello stesso concetto, usata per costruire la TrueClassVirtualMap (non per il dedup del resolver).
- `iORM.Context.Factory.pas` — `TrueClassVirtualContextIfEnabled` (130-145).
- `iORM.Where.pas` — `GetOrderBySql`/`GetLimitRows`/`GetLimitOffset`/paging (`TioCommonBSAPageManager`, `iORM.LiveBindings.CommonBSAPaging.pas`).
- `iORM.DB.Firebird.SqlGenerator.pas:196-203` — applicazione del `LIMIT`/`OFFSET` per query (`SELECT FIRST n SKIP m`).
