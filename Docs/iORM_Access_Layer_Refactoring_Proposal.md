# Rendere iORM indipendente dal motore di accesso ai dati

**Nota architetturale — branch `ref_Refactoring_Connection_Classes`**

Analisi dell'accoppiamento attuale con FireDAC e proposta di un livello di astrazione «Access Layer» che permetta di caricare FireDAC, ZeosDBO o altre librerie come moduli intercambiabili — anche contemporaneamente nello stesso processo.

| | |
|---|---|
| **Branch** | `ref_Refactoring_Connection_Classes` |
| **Riferimento** | `Docs/iORM multi persistence refactoring.pdf` |
| **Stato** | Fasi 1-3, 4a-4c implementate e committate; Fase 4d: §11.2/§11.3 implementate (non ancora committate — codice pronto in working tree), §11.1 e §11.4 restano aperte (rispettivamente: decisione di design su `TioInternalSqlConnection`/`ToMemTable`; smontaggio blocco alias `iORM.pas`, verifica cicli già fatta) |
| **Versione live** | [Artifact "iORM Access Layer"](https://claude.ai/code/artifact/de7af12e-2880-4644-a290-0e5cc799a740) (aggiornato in continuo durante la discussione; questo file è uno snapshot) |

---

## 1. Il documento e l'obiettivo

### Cosa propone lo schizzo

Il PDF caricato descrive un livello intermedio — nel diagramma chiamato *Persistence Strategy* — che si frappone tra il motore ORM e la libreria che parla fisicamente con il database. Ogni libreria (FireDAC, ZeosDBO, …) fornisce le proprie classi concrete per connessione, query e script (`TioFireDACSqlConnection`, `TioZeosSqlConnection`, …), tutte discendenti da basi astratte comuni (`TioInternalSqlConnection`, `TioInternalSqlQuery`, `TioScript`). Un registry globale (`TioPersistenceStrategyRegistry`) tiene traccia delle librerie disponibili, indicizzate per nome; un componente non visuale (`TioCustomPersistence`) si occupa di registrarle. Le definizioni di connessione (`TioFirebirdConnectionDef`, `TioSqlLiteConnectionDef`, …) portano due informazioni distinte: `StrategyID` — quale libreria usare — e `DriverID` — quale motore di database.

È uno schizzo: alcuni nomi vanno rivisti prima di scrivere codice, ma l'intento è chiaro e, dopo aver letto il codice attuale, condivisibile. Nel resto del documento si verifica dove il codice reale collide con questa idea, cosa del refactoring già fatto in questo branch va esattamente nella direzione giusta, e dove si propone di scostarsi dallo schizzo originale.

---

## 2. Stato attuale — dove FireDAC è davvero cablato dentro il core

Ricerca di tutti i riferimenti a FireDAC in `Source/`. La buona notizia: la superficie è piccola e concentrata. La cattiva: alcuni di questi riferimenti stanno dentro unit *Interfaces* che il resto del motore considera «core», non nel livello implementativo dove ci si aspetterebbe.

| Unit | Livello | Cosa la lega a FireDAC |
|---|---|---|
| `iORM.DB.Interfaces.pas` | interfaccia core | `TioInternalSqlConnection = TFDConnection`, `TioInternalSqlQuery = TFDQuery`, `TioParam = TFDParam`: alias diretti, non classi astratte. |
| `iORM.DB.Connection.Interfaces.pas` | interfaccia core | `IioConnectionDB.GetConnection` dichiara il tipo di ritorno `TioInternalSqlConnection`, cioè espone FireDAC attraverso un'interfaccia. |
| `iORM.DB.Query.Interfaces.pas` | interfaccia core | Stesso pattern su `IioQuery.GetQuery`. Il resto dell'interfaccia (parametri, valori, contesto) è già del tutto agnostico. |
| `iORM.DB.ConnectionDef.Interfaces.pas` | **fondamentale** | `IIoConnectionDef = IFDStanConnectionDef` — non un commento, un alias attivo all'interfaccia nativa di FireDAC per i connection-def. Il punto più profondo di tutti (vedi §4). |
| `iORM.ConnectionContainer.pas` | **fondamentale** | `TioConnectionManager.NewConnectionDef` chiama letteralmente `FDManager.ConnectionDefs.AddConnectionDef` — il registro globale dei connection-def è quello nativo di FireDAC, non uno di iORM. |
| `iORM.DB.ConnectionDef.Firebird/.SQLite/.MySql/.MSSQLServer.pas` | **fondamentale** | Scrivono parametri nel vocabolario nativo FireDAC dentro `ConnectionDef.Params`: `DriverID := 'FB'`, `Values['Protocol']`, `['OSAuthent']`, `['SQLDialect']`, `['OpenMode']`. Vedi §4. |
| `iORM.Where.Interfaces.pas` / `iORM.Where.pas` | API pubblica | `function ToMemTable: TFDMemTable` — usata dal codice applicativo per ottenere un dataset scollegato dai risultati di una Where. Vedi §9. |
| `iORM.DB.SQL.Destination.Interfaces.pas` | API pubblica | Stesso `ToMemTable: TFDMemTable` su `IioSQLDestination`. |
| `iORM.PersistenceStrategy.Interfaces.pas` | interfaccia core | `LoadDataSet(…: TFDDataSet)` sulla strategia CRUD — stesso problema, superficie più ampia (virtual, non abstract, quindi già con un default). |
| `iORM.DB.Connection.pas` | implementazione | Nonostante il nome generico, è interamente FireDAC: `TFDGUIxWaitCursor`, `FConnection.Commit/Rollback/StartTransaction`. Andrebbe rinominato `iORM.DB.FireDAC.Connection.pas`. |
| `iORM.DB.FireDAC.Query.pas` / `.Script.pas` | implementazione | Già correttamente isolate per nome; punto di partenza naturale per il pacchetto FireDAC dedicato. |
| `iORM.DB.Factory.pas` | factory centrale | Il vero collo di bottiglia per Connection/Query/Script: `NewConnection` chiama `TioInternalSqlConnection.Create(nil)` e imposta `ResourceOptions.MacroCreate`, `Params.MonitorBy` (API FireDAC); `Query` istanzia `TioFDQuery.Create`; `Script` istanzia `TioFireDACScript.Create` — tutto hardcoded, nessun punto di estensione. |

Per contro, `iORM.LiveBindings.*` (adapter per grid/binding), i generatori SQL per-motore (`iORM.DBBuilder.SqlGenerator.*`, `.Strategy.*`, `.DBAnalyzer.*`, `iORM.DB.*.SqlDataConverter.pas`) e `IioQuery`/`IioScript` — a parte i due varchi elencati — sono già puliti: nessuno di questi riferisce FireDAC, verificato riga per riga.

---

## 3. Attenzione — collisione di nomi: due concetti si chiamano entrambi «Persistence Strategy»

> **Da chiarire prima di scrivere codice**
>
> Il branch attuale ha già una classe `TioPersistenceStrategyIntf` (in `iORM.PersistenceStrategy.Interfaces.pas`), nata dal merge di `development`: rappresenta **come** un oggetto viene salvato/caricato — le due implementazioni oggi sono *DB* e *HTTP* (`iORM.PersistenceStrategy.DB.pas` / `.Http.pas`), con concetti come `Intent`, `BlindLevel`, sincronizzazione.
>
> Il concetto del PDF è un altro asse completamente ortogonale: **quale libreria** parla fisicamente col database quando la strategia è «DB» (FireDAC oppure Zeos). Riusare lo stesso nome per i due creerebbe ambiguità permanente nel codice e nelle conversazioni future.
>
> Il nuovo concetto si chiama **Access Layer**; `PersistenceStrategy` resta esattamente dov'è, col significato che ha oggi.
>
> **✅ Corretto durante l'implementazione della Fase 4a**: "Access Layer" è un concetto generale — qualunque modo di accedere ai dati, non solo un DB diretto — esattamente come `IioConnection` ha le specializzazioni sorelle `IioConnectionDB`/`IioConnectionHttp`. Il registro e l'interfaccia base sono quindi generici: `IioAccessLayer` (marker, `iORM.AccessLayer.Interfaces.pas`) e `TioAccessLayerRegistry` (`iORM.AccessLayer.pas`), entrambi nel core, nessun riferimento DB. `IioDBAccessLayer` (`iORM.DB.AccessLayer.Interfaces.pas`) è la specializzazione DB, `interface(IioAccessLayer)`, con `NewConnection`/`NewQuery`/`NewScript`. Verificato nel codice: `TioHttpConnectionDef` discende direttamente da `TioCustomConnectionDef` (non da `TioDBConnectionDef`) — quindi anche `AccessLayerID` doveva salire alla base comune: `property AccessLayerID` vive ora su `IioConnectionInfo`/`TioConnectionInfo` e su `TioCustomConnectionDef` (get-only, default `''` — non astratto, per non rompere `TioHttpConnectionDef` che oggi non partecipa ancora al routing Access Layer), non più sulle sole specializzazioni DB.

---

## 4. Correzione — `TioConnectionType` non va mantenuto

> **🔴 Sezione precedente da correggere**
>
> Una prima versione di questa analisi indicava che l'asse «motore» (`TioConnectionType` + le classi `TioFirebirdConnectionDef`/`TioSQLiteConnectionDef`/…) fosse già ben modellato e non andasse toccato. Il principio giusto è invece che il core non deve sapere *quali* database esistono — questo lo sa solo la libreria scelta, che può supportarne alcuni e non altri. Un enum chiuso nel core è esattamente l'opposto di questo principio, e il problema è più profondo di un enum.
>
> **`TioConnectionType` è già codice morto nei percorsi reali.** L'unico metodo che lo consuma, `TioPersistenceStrategyFactory.ConnectionTypeToStrategy`, non è chiamato da nessuna parte nel repo; i due riferimenti in `iORM.Connection.pas` sono dentro commenti disattivati. La scelta reale strategia-DB-vs-HTTP passa già per `Supports(FConnectionInfo, IioDBConnectionInfo)`/`IioHTTPConnectionInfo`, non per l'enum. Rimuoverlo costa sostanzialmente zero.
>
> **Il problema vero è più a fondo**: `IIoConnectionDef = IFDStanConnectionDef` (`iORM.DB.ConnectionDef.Interfaces.pas`) è un alias diretto all'interfaccia nativa di FireDAC, e `TioConnectionManager.NewConnectionDef` chiama letteralmente `FDManager.ConnectionDefs.AddConnectionDef` (`iORM.ConnectionContainer.pas`). Tutte e quattro le classi `TioFirebirdConnectionDef`/`TioSQLiteConnectionDef`/`TioMySqlConnectionDef`/`TioMSSQLServerConnectionDef` scrivono parametri nel vocabolario nativo di FireDAC dentro quell'oggetto: `TioFirebirdConnectionDef.InitConnectionDef` fa `ConnectionDef.Params.DriverID := 'FB'` e poi `Values['Protocol']`, `['OSAuthent']`, `['SQLDialect']`, `['OpenMode']` — tutti nomi che significano qualcosa solo per FireDAC. Con una libreria diversa (Zeos) lo stesso motore Firebird avrebbe un `DriverID` e dei nomi di parametro diversi. Queste quattro classi, oggi, **sono** implementazione FireDAC con un vestito di componente generico.

### Cosa invece è già pulito, verificato riga per riga

`IioDBConnectionInfo` (aggiunta in questo stesso branch) espone già il pattern giusto per l'Access Layer: proprietà che sono *riferimenti a classe* risolti per connessione — `DBBuilderStrategy`, `DBBuilderSqlGenerator`, `DBBuilderDBAnalyzer`, `SqlDataConverter`, `SQLGenerator`. Queste classi generano *testo* SQL nel dialetto di un motore (sintassi Firebird, sintassi SQLite, …) — verificate tutte le unit coinvolte (`iORM.DBBuilder.SqlGenerator.Firebird/.SqLite.pas`, `.Strategy.Firebird/.SqLite.pas`, `.DBAnalyzer.Firebird/.SqLite.pas`, `iORM.DB.Firebird.SqlDataConverter.pas`) e **nessuna** riferisce FireDAC. Questo è un asse diverso dal `DriverID`: la sintassi SQL di Firebird è la stessa sia che la esegua FireDAC sia che la esegua Zeos. Il problema non è che iORM «sa che Firebird esiste» per generare SQL corretto — è che oggi lo *stesso* nome «Firebird» viene usato anche per scrivere dentro l'oggetto nativo FireDAC, confondendo i due piani.

> **✅ Già allineato, da non ributtare via**
>
> **`IioQuery` e `IioScript` quasi del tutto agnostici** — `IioScript` è già ridotta a `function Execute: Boolean`. `IioQuery` passa tutto tramite `IioProperty`/`IioContext`/`TValue`; l'unico varco è `GetQuery: TioInternalSqlQuery`, usato internamente più che dal codice applicativo.
>
> **Auto-registrazione già in uso come pattern** — `TioCustomConnectionDef` si registra da sé nel `TioConnectionManager` quando il componente viene creato/caricato. È lo stesso meccanismo che serve per far sì che un Access Layer si registri da sé quando la sua unit/package viene linkata.

### Seconda correzione: anche il bag generico è più di quanto serve al core

> **🔴 Seconda correzione**
>
> Verifica di ogni lettura reale (non solo le scritture) di `Database`/`Server`/`Port`/`UserName`/`Password`/`Pooled` in tutto `Source/`, per rispondere alla domanda: perché il core dovrebbe conoscerle? La risposta, dai fatti, è che non dovrebbe:
>
> - `Port` e `Pooled`: scritti dai ConnectionDef verso FireDAC, **mai letti** da nessuna parte — puro passthrough.
> - `IioConnectionInfo.UserName`/`.Password` (le proprietà già esistenti sull'interfaccia generica, distinte da quelle native FireDAC): scritte da tutti e quattro i ConnectionDef leaf, **mai lette** in nessun punto del repo — peso morto già presente su questo branch, indipendente da questa proposta.
> - `ConnectionDef.Params.UserName`/`.Password`/`.Server` (nativi FireDAC): lette in un **solo** punto, `iORM.DBBuilder.SqlGenerator.MSSqlServer.pas`, per aprire una connessione amministrativa su `master` prima di un `CREATE DATABASE`.
> - `Database`: letto in due punti, entrambi generatori DDL per-motore — `iORM.DBBuilder.Strategy.SqLite.pas` (`FileExists` prima di creare lo schema) e lo stesso generatore MSSQLServer (`CREATE DATABASE`/`USE`).
>
> Nessuna di queste proprietà serve al motore ORM generico: factory, CRUD, context/property mapping non le toccano mai. Portarle nel core, anche solo come voci convenzionali di un dizionario aperto, significherebbe comunque far sapere al core *quali nomi di parametro esistono* — esattamente il tipo di conoscenza che deve restare privato di ogni libreria. Il core non deve conoscere **nessuna forma** del connection-def, generica o no. Deve conoscere solo il contratto operativo della connessione (`IioConnectionDB`: `Open`/`Close`/…, già così oggi) e, quando serve un risultato che dipende dalla configurazione, chiederlo all'Access Layer come operazione a scatola nera.

### Modello corretto: il core non vede il connection-def, in nessuna forma

Il connection-def — qualunque forma abbia, tipizzata o generica — è interamente di proprietà e responsabilità di ciascun Access Layer. Il core non lo legge, non lo enumera, non conosce nemmeno i nomi dei parametri che contiene: sa solo che, per una data connessione, esiste un Access Layer responsabile di aprirla. L'unica informazione che il core continua a portare è `AccessLayerID` — non come parte della configurazione, ma come **chiave di instradamento**: dice a `TioDbFactory` quale registro interrogare, esattamente come un'interfaccia si risolve con un GUID senza che il chiamante sappia cosa c'è dietro.

> **✅ Implementato in Fase 4a (non solo previsto)**: `TioDBConnectionDef` (core, `iORM.DB.ConnectionDef.pas`) non ha più `ConnectionDef`/`GetConnectionDef`/`FConnectionDef` in nessuna forma — nemmeno come interfaccia iORM minimale. Analisi fatta durante l'implementazione: nessun codice core legge mai il connection-def per un motivo generico (le uniche letture reali — `Database`, `Server`/`UserName`/`Password` — sono comunque destinate a diventare chiamate a scatola nera `DatabaseExists`/`OpenAdminConnection`, vedi sotto). Il campo/property/metodo si sono spostati interamente in `TioFireDACConnectionDef` (nuova base intermedia, nel pacchetto FireDAC), che internamente usa ancora `IIoConnectionDef` (= `IFDStanConnectionDef`) — questo alias **resta** dichiarato in `iORM.DB.ConnectionDef.Interfaces.pas` (core) solo perché `TioConnectionManager.NewConnectionDef`/`GetConnectionDefByName`/`GetCurrentConnectionDef` (`iORM.ConnectionContainer.pas`) lo usano ancora come tipo di ritorno e non sono stati toccati in questa fase (vedi nota Fase 4b sotto). Non serve alcun wrapper: il tipo non cambia, si sposta solo chi lo referenzia.
>
> **✅ Chiuso in Fase 4c**: `TioConnectionManager.NewConnectionDef`/`GetConnectionDefByName`/`GetCurrentConnectionDef` sono stati rimossi da `iORM.ConnectionContainer.pas` — l'equivalente (`TioFireDACConnectionDefs`) vive ora interamente nel pacchetto FireDAC. `iORM.DB.ConnectionDef.Interfaces.pas` continua a esistere in core con l'alias `IIoConnectionDef = IFDStanConnectionDef`, ma da questo punto in poi è referenziato solo da `TioFireDACConnectionDef` (pacchetto FireDAC) — nessun consumatore core rimasto.

Quando il DBBuilder ha bisogno di qualcosa che dipende dalla configurazione — esiste già il database? apri una connessione amministrativa con le stesse credenziali ma puntata altrove — non legge alcun dato: chiama un metodo dell'Access Layer che restituisce già il risultato. L'Access Layer FireDAC, ad esempio, sa che per SQLite «esiste il database» significa `FileExists` su un percorso che solo lui conosce, e che per MSSQLServer significa aprire una connessione su `master` con credenziali che solo lui conosce: il DBBuilder riceve un `Boolean` o una connessione già pronta, mai i dati con cui sono stati calcolati. Forma concreta del contratto in §5.

### Chi possiede i componenti ConnectionDef: interamente l'Access Layer

Con il connection-def fuori dal core, la domanda «componente generico o specializzato» si scioglie da sola: non c'è più nessun contratto condiviso da rispettare, quindi non c'è più motivo per un componente generico. Ogni Access Layer possiede le proprie classi tipizzate e trascinabili — per FireDAC, le quattro classi esistenti (`TioFirebirdConnectionDef`/`.SQLite`/`.MySql`/`.MSSQLServer`) si spostano quasi identiche nel pacchetto `iORM_FireDAC_RT` (stesse proprietà pubbliche: `Server`/`Port`/`Protocol`/`SQLDialect`/`OSAuthent` per Firebird, niente `Server`/`Port` per SQLite, e così via) — cambia solo cosa fanno internamente: invece di scrivere in `IFDStanConnectionDef`/`FDManager`, si registrano nella mappa privata `ConnectionName → definizione` del proprio Access Layer. Zeos, se vorrà supportare Firebird, scriverà la propria versione con le proprietà che il suo modello richiede, nella forma che preferisce: il core non la vedrà mai, quindi non ha bisogno di somigliare a quella FireDAC.

> **✅ Pattern già in uso, solo esteso**
>
> È lo stesso meccanismo di auto-registrazione già presente oggi (`TioCustomConnectionDef` si registra da sé in `TioConnectionManager` alla creazione), generalizzato: invece di scrivere se stesso in un registro condiviso e tipizzato-FireDAC, il componente scrive se stesso (nella forma che vuole) nella mappa privata del proprio Access Layer, e comunica al core solo `ConnectionName` + `AccessLayerID` per l'instradamento.

### Nomi con prefisso di libreria, non prefisso di motore

> **⚠️ Correzione**
>
> I nomi delle quattro classi non restano invariati spostandosi nel package FireDAC. Con più librerie installate **contemporaneamente**, due classi non possono chiamarsi entrambe `TioFirebirdConnectionDef` nello stesso progetto (collisione nel component palette, nella registrazione dei componenti, in qualunque `uses` che le importi entrambe). Il prefisso deve essere della **libreria**, non del motore: `TioFireDACFirebirdConnectionDef`, `TioFireDACSQLiteConnectionDef`, … per FireDAC; `TioZeosFirebirdConnectionDef`, … per Zeos. Conseguenza pratica: chi adotta il nuovo pacchetto FireDAC dovrà comunque rinominare i componenti nei propri `.pas`/`.dfm` esistenti — una modifica meccanica (cerca/sostituisci sul nome classe), non un redesign, ma non a costo zero.
>
> **✅ Applicato già in Fase 4a**, non rimandato alla Fase 5 come originariamente pianificato: `TioFirebirdConnectionDef`/`TioSQLiteConnectionDef`/`TioMySQLConnectionDef` sono già state rinominate `TioFireDACFirebirdConnectionDef`/`TioFireDACSQLiteConnectionDef`/`TioFireDACMySQLConnectionDef` (unit `iORM.DB.AccessLayer.FireDAC.ConnectionDef.Firebird/.SQLite/.MySql.pas`), coerentemente con l'esempio Zeos sopra. I 6 `.dfm`/`.fmx` dei Samples che li usano sono stati aggiornati nello stesso passaggio.

---

## 5. Architettura proposta

### Un registry tra la factory e le classi concrete

L'idea centrale non cambia rispetto al PDF: inserire un punto di indirezione tra `TioDbFactory` e le classi concrete di connessione/query/script, risolto tramite un identificatore di libreria portato dalla connessione. Cambia dove si inserisce il punto di indirezione (nel factory, non in una gerarchia di classi visuali parallela) e il nome (`AccessLayer`, per il motivo del §3).

```
OGGI
  ConnectionDef (Firebird/SQLite/…)
        │
        ▼
  TioDbFactory.NewConnection/Query/Script
        │
        ├──► TioInternalSqlConnection = TFDConnection   (hardcoded)
        ├──► TioFDQuery                                  (hardcoded)
        └──► TioFireDACScript                             (hardcoded)

  Un solo percorso possibile: sempre e solo FireDAC, istanziato
  direttamente dal factory.

PROPOSTO
  ConnectionDef (AccessLayerID: 'FireDAC'; resto: privato dell'Access Layer)
        │
        ▼
  TioDbFactory ──resolve(ID)──► TioDBAccessLayerRegistry.GetAccessLayer(ID)
                                        │
                          ┌─────────────┴─────────────┐
                          ▼                            ▼
                 FireDAC AccessLayer            Zeos AccessLayer (fase 7)
                 (iORM_FireDAC_RT)               (iORM_Zeos_RT)

  Ogni libreria si registra da sé all'avvio (initialization); più librerie
  coesistono nello stesso processo, ognuna usata dalle connessioni che
  dichiarano il suo AccessLayerID.
```

In termini di codice, la parte nuova si riduce a poco:

```delphi
// interfaccia generica, radice comune a DB e (in futuro) HTTP/altro
IioAccessLayer = interface
  ['{...}']
end;

// specializzazione DB, una per libreria di accesso
IioDBAccessLayer = interface(IioAccessLayer)
  ['{...}']
  // Il core passa solo il nome della connessione: Database, Server, credenziali,
  // DriverID, ... restano privati dell'Access Layer, che li conserva quando il
  // proprio componente ConnectionDef tipizzato si auto-registra (vedi §4).
  function NewConnection(const AConnectionName: string): IioConnectionDB;
  function NewQuery(const AConnection: IioConnectionDB): IioQuery;
  function NewScript(const AConnection: IioConnection; const AScript: TStrings): IioScript;

  // Operazioni DDL "a scatola nera": il DBBuilder chiede il risultato,
  // non i dati con cui calcolarlo.
  function DatabaseExists(const AConnectionName: string): Boolean;
  procedure CreateDatabase(const AConnectionName: string);
  function OpenAdminConnection(const AConnectionName, ATargetDatabase: string): IioConnectionDB;
end;

// registry globale, popolato per auto-registrazione
TioDBAccessLayerRegistry = class
  class procedure RegisterAccessLayer(const AID: string; const ALayer: IioDBAccessLayer);
  class function GetAccessLayer(const AID: string): IioDBAccessLayer;
end;

// iORM_FireDAC_RT, unit di registrazione, sezione initialization:
initialization
  TioDBAccessLayerRegistry.RegisterAccessLayer('FireDAC', TioFireDACAccessLayer.Create);
  // TioFireDACAccessLayer mantiene, privatamente, sia la mappa
  // ConnectionName -> proprio ConnectionDef (popolata quando TioFDFirebirdConnectionDef/
  // .SQLite/... si auto-registrano) sia la tabella motore -> dialetto SQL.
  // Il core non vede né l'una né l'altra.
```

`TioDbFactory.NewConnection/Query/Script` smette di istanziare `TioInternalSqlConnection`/`TioFDQuery`/`TioFireDACScript` direttamente e chiede l'Access Layer al registry usando `AConnectionInfo.AccessLayerID` — una pura chiave di instradamento: `TioConnectionManager` la associa a `ConnectionName` quando il componente ConnectionDef si registra, ma il core non la usa mai per interpretare la configurazione, solo per scegliere quale Access Layer interrogare. L'uso simultaneo di più librerie è una conseguenza diretta di questo disegno, non una feature a parte da costruire: due connessioni con `AccessLayerID` diverso convivono nello stesso processo perché ciascuna passa dal proprio Access Layer registrato.
>
> **✅ Implementato, con una correzione**: **nessun default `'FireDAC'` nel core** — `AccessLayerID` (su `IioConnectionInfo`/`TioCustomConnectionDef`, non solo sulle specializzazioni DB, vedi §3) è get-only, senza valore iniziale significativo (stringa vuota finché non impostata). È ciascun ConnectionDef leaf FireDAC a scriverla esplicitamente in `BuildConnectionInfo`, mai il core a presumerla — coerente col principio "il core non deve sapere che FireDAC esiste, nemmeno come valore di ripiego".

Il connection-def smette di scrivere dentro `IFDStanConnectionDef`/`FDManager`, ma non migra verso una struttura generica di iORM: semplicemente esce dal core. Ogni Access Layer conserva le proprie definizioni di connessione — nella forma che preferisce, tipizzata quanto vuole — indicizzate per `ConnectionName`, popolate quando il proprio componente si auto-registra. Il core non legge mai un `Database`, uno `Server` o una `Password`: passa un nome, riceve indietro una connessione già aperta che rispetta il contratto `IioConnectionDB`.

### Il DBBuilder non legge la configurazione: chiede il risultato

I due punti reali del codice attuale che oggi leggono `Database`/`Server`/`UserName`/`Password` direttamente dal connection-def diventano chiamate a metodi dell'Access Layer, non letture di dati:

| Oggi | Con il contratto a scatola nera |
|---|---|
| `iORM.DBBuilder.Strategy.SqLite.pas` legge `.Params.Database` e fa `FileExists` | Chiama `AccessLayer.DatabaseExists(ConnectionName)` — l'Access Layer FireDAC sa che per SQLite significa verificare un file, senza che il DBBuilder lo sappia |
| `iORM.DBBuilder.SqlGenerator.MSSqlServer.pas` legge `.Server`/`.UserName`/`.Password` per aprire una connessione admin su `master` | Fuori scope (MSSQLServer già rotto/Enterprise-only) |

> **✅ Implementato, forma diversa dallo schizzo iniziale**: `DatabaseExists`/`CreateDatabase` **non** sono finiti su `IioDBAccessLayer` come metodi a scatola nera generici — dipendono sia dal motore (Firebird: trucco `OpenMode`; SQLite: `FileExists` — algoritmi del tutto diversi, non solo parametri diversi) sia dalla libreria, quindi metterli su un solo asse (l'Access Layer) avrebbe comunque costretto quell'asse a discriminare per motore. Vivono invece su **`IioConnectionDB`**, implementati da due classi connessione specifiche per motore nel pacchetto FireDAC (`TioFireDACFirebirdConnection`/`TioFireDACSQLiteConnection`, mirror della gerarchia già esistente lato ConnectionDef). Problema di circolarità risolto con un secondo percorso di costruzione, `IioDBAccessLayer.NewProbeConnection` — non apre subito la connessione (a differenza di `NewConnection`), lasciando che `DatabaseExists`/`CreateDatabase` tentino l'apertura guardata al proprio interno. `TioDbFactory.ProbeConnection` espone il tutto al core; `TioDBBuilderStrategyBase.DatabaseExists`/`CreateDatabase` non sono più astratti, delegano lì di default — Firebird/SqLite Strategy non hanno più bisogno di un proprio override.

Il principio si generalizza a qualunque futura esigenza dello stesso tipo: se un domani un motore avesse bisogno di un'altra informazione di configurazione per una decisione DDL, la risposta è un nuovo metodo sul contratto `IioDBAccessLayer`, mai un nuovo campo letto da una struttura condivisa.

### Il DBBuilder come caso di studio: quasi tutto resta comune

Verifica delle tre interfacce che compongono il DBBuilder (`iORM.DBBuilder.Interfaces.pas`), per capire cosa deve restare nel livello comune e cosa deve invece specializzarsi per Access Layer:

| Interfaccia | Cosa fa | Dove vive |
|---|---|---|
| `IioDBBuilderSqlGenerator` | `BuildCreateTableSql`, `BuildAddFieldSql`, … — puro testo: prende i descrittori di schema, restituisce stringhe SQL. Non tocca mai una connessione. | **Comune** — conoscenza di dialetto (Firebird/SQLite/…), non di libreria, come i generatori di query già verificati al §4. |
| `IioDBBuilderStrategy` | `CreateTable`, `AlterTable`, `CreateForeignKeys`, … — orchestra l'esecuzione usando il testo prodotto dal generator. Include anche `DatabaseExists`/`CreateDatabase` (Access Layer, tabella sopra) e `FieldExists`/`FieldModified` (introspezione via `IioQuery`, già agnostico). | **Comune**, con le sole due eccezioni già isolate sopra. L'ordine in cui un motore vuole le operazioni DDL è ancora dialetto, non libreria. |
| `IioDBBuilderDBAnalyzer` / `IioDBBuilderEngine` | Confrontano lo schema mappato con quello reale del database e orchestrano gli altri due. | **Comune**, nessun punto di contatto con una libreria specifica. |

Conclusione pratica: il DBBuilder **non si duplica per Access Layer**. Resta un'unica implementazione per motore nel pacchetto comune (`iORM_CORE_RT`), che per le due-tre operazioni realmente legate alla libreria fisica chiama `IioDBAccessLayer` invece di leggere direttamente la configurazione.

---

## 6. Il secondo punto: la formattazione del testo SQL

### L'interfaccia agnostica esiste già, è solo incompleta

Sul tema delle virgolette doppie per i nomi degli oggetti Firebird: oggi, generando una query normale (non lo schema), iORM non tiene conto di nessuna impostazione del genere per alcuni motori. Seguendo la catena di chiamate reale: **il punto di estensione esiste già**, è solo incompiuto.

> **✅ Già core-agnostico, già per-connessione**
>
> `TioProperty.GetSqlFieldName` e `.GetSqlQualifiedFieldName` (`iORM.Context.Properties.pas:655,663-667`) non concatenano il nome del campo direttamente: passano già per `TioDbFactory.SqlDataConverter(ConnectionDefName).FieldNameToSqlFieldName(AFieldName)` — un metodo dichiarato sull'interfaccia agnostica `IioSqlDataConverter` (`iORM.DB.SQL.DataConverter.Interfaces.pas`) e risolto per connessione tramite lo stesso meccanismo DI di `SqlGenerator`/`DBBuilderStrategy` già visto. `TioTrueClass.GetSqlFieldName` (`iORM.Context.Table.pas:495`) fa lo stesso.

| Motore | Implementazione di `FieldNameToSqlFieldName` |
|---|---|
| Base (`TioSqlDataConverterBase`) | `Result := AFieldName;` — no-op, comportamento di default. |
| MSSQLServer | `Result := '[' + AFieldName + ']';` — parentesi quadre **sempre**, a prescindere da `QuotedIdentifiers`: non si può nemmeno disattivare. |
| SQLite | Override tentato e poi **commentato** in `iORM.DB.SqLite.SqlDataConverter.pas` (corpo: `inherited; Result := AFieldName;`, mai completato) — coerente con la vecchia nota di commit «Initial try to update … to respect QuotedIdentifiers», mai finita. |
| Firebird, MySQL | Nessun override: ereditano il no-op della base. `QuotedIdentifiers` impostato su `TioFirebirdConnectionDef` oggi non produce alcun effetto sulle query. |

Non è un'architettura da inventare: è una wiring da completare, motore per motore, dentro l'interfaccia che già esiste ed è già nel posto giusto (risolta per connessione, non nel core).

> **✅ Chiuso: il nome tabella nella FROM non è un buco**
>
> Un punto lasciato aperto in una versione precedente di questa analisi — se `TioTable` (clausola `FROM`) bypassasse `FieldNameToSqlFieldName` — è verificato: non lo bypassa. `TioTable.GetSql` (`iORM.Context.Table.pas:374-378`) chiama `TioDBFActory.SqlDataConverter(GetConnectionDefName).FieldNameToSqlFieldName(Result)`, e tutti i call site reali della FROM/UPDATE/INSERT/DELETE (`iORM.DB.SQL.Generator.Interfaces.pas`) usano questo `.GetSql`, mai la variante grezza `.TableName`. Lo stesso vale per il campo discriminatore `ClassInfo`: `TioTrueClass.GetSqlFieldName` passa dallo stesso convertitore, quindi viene già quotato coerentemente con la connessione, esattamente come un campo mappato qualunque — nessun trattamento speciale, né in bene né in male.
>
> Il motivo per cui funzionava è emerso a posteriori: è un fix pragmatico già applicato durante il lavoro su questo branch, che riusa `FieldNameToSqlFieldName` (pensato per i campi) anche per il nome tabella. Funziona perché oggi la trasformazione testuale è identica per campi e tabelle, ma il nome del metodo mente su cosa sta quotando — e se in futuro un motore avesse regole diverse tra i due (lunghezza massima, parole riservate), non ci sarebbe modo di distinguerli.
>
> **Correzione proposta**: aggiungere `TableNameToSqlTableName` a `IioSqlDataConverter`, speculare a `FieldNameToSqlFieldName` (l'implementazione di base può condividere lo stesso helper privato di quotatura sotto il cofano — non è duplicazione di logica, è un contratto pubblico separato e onestamente nominato), e far chiamare quello a `TioTable.GetSql` al posto del metodo dei campi.

Il principio si generalizza bene oltre le virgolette: la stessa interfaccia può crescere con altri metodi per altre varianti testuali specifiche del motore (segnaposto dei parametri, sintassi `LIMIT`/`TOP`/`FETCH`, formato dei literal di data) se e quando servono, senza cambiare il meccanismo — core con l'interfaccia astratta, ogni motore con la propria implementazione concreta.

### Un secondo gap, distinto e volutamente rimandato: la DDL non quota nulla

Tutto quanto sopra riguarda il testo delle *query* (SELECT/INSERT/UPDATE/DELETE/WHERE). La generazione DDL (`CREATE TABLE`/`ALTER TABLE`, in `iORM.DBBuilder.SqlGenerator.*.pas`) è una gerarchia di classi completamente diversa (`IioDBBuilderSchemaField`/`IioDBBuilderSchemaTable`, non `TioProperty`/`TioTable`) e **non passa mai da `IioSqlDataConverter`**, per nessun campo. Verificato nei generatori che compilano (Firebird, SQLite):

| Motore | Nome campo in DDL | Nome tabella in DDL |
|---|---|---|
| Firebird | `AField.FieldName` grezzo, mai quotato | `ATable.Name` grezzo, mai quotato |
| SQLite | `"%s"` — doppi apici **sempre**, hardcoded, indipendenti da `QuotedIdentifiers` | `ATable.Name` grezzo, mai quotato |

Ogni generatore decide da sé, con una regola scritta a mano e diversa dalle altre — non è un problema di `ClassInfo` o di un campo specifico, è strutturale e riguarda ugualmente ogni campo e ogni tabella. Concettualmente la soluzione naturale è la stessa già decisa per il connection-def: un contratto comune per connessione invece di N implementazioni scollegate. Ma è deliberatamente **un problema separato** da quello di questa sezione: la DDL si genera una tantum (schema/migrazione), non ad ogni CRUD, ha un ciclo di vita diverso dalla query, e provare a farla passare dallo stesso `IioSqlDataConverter` ora significherebbe forzare insieme due cose che oggi non condividono nulla. Resta un capitolo a parte, da disegnare quando ci si arriva — vedi Fase 3 al §10.

---

## 7. Anche l'HTTP è un access layer

Stesso pattern, superficie molto più piccola. iORM non parla solo con un DB locale: `iORM.PersistenceStrategy.Http.pas` permette l'accesso remoto tramite un server HTTP, e anche questo lato dovrebbe restare sostituibile con librerie diverse in futuro.

> **✅ Client: un solo file da isolare**
>
> Tutta la dipendenza da un framework HTTP concreto è concentrata in `iORM.Http.Connection.pas`, che usa `REST.Client`/`REST.Types` (il framework REST nativo di Delphi — sotto usa Indy, ma iORM non lo tocca mai direttamente): `TRESTClient`/`TRESTRequest`/`TRESTResponse` compaiono solo lì. Il resto del layer HTTP — `iORM.Http.Interfaces.pas`, `.Body.Request/Response.pas`, `.Factory.pas`, `.ConnectionInfo*.pas` — non ha alcun `uses` verso un framework HTTP: solo JSON/RTTI. Basta lo stesso trattamento riservato a FireDAC (un `IioHTTPAccessLayer` con `NewConnection`, registrato per `AccessLayerID` es. `'REST.Client'`), applicato a un solo file invece che a un factory centrale.

> **✅ Server: già multi-libreria oggi**
>
> Il lato server ha già **tre adapter di trasporto intercambiabili** che convergono tutti su `TioHttpServerExecutor.Execute(ARequestBodyAsString: String): String` — già completamente agnostico dal trasporto: `iORM.Http.WebBroker.Producer.pas` (RTL puro), `iORM.Http.Server.DMVC.Controller.pas`, `iORM.Http.Server.WiRL.Resource.pas`. Oggi la scelta è «quale unit includo nel progetto»; formalizzarla come registrazione è un rifinimento, non una riscrittura — e comunque, a differenza del DB, un server tipicamente espone un trasporto alla volta, non ha bisogno dell'uso simultaneo che invece è il punto per le connessioni DB lato client.

---

## 8. Pacchettizzazione — separare i `.dpk`, non solo le unit

Oggi `iORM_CORE_RT.dpk` richiede incondizionatamente `FireDAC`, `FireDACCommon`, `FireDACIBDriver`, `FireDACSqliteDriver` — anche per un progetto che usasse solo HTTP o volesse Zeos. «Caricare una libreria all'occorrenza» richiede che sia un package separato, non solo un'unit separata.

| Package | Contenuto | Dipende da |
|---|---|---|
| `iORM_CORE_RT` | Motore ORM, interfacce, DBBuilder, Context, LiveBindings, `TioDBAccessLayerRegistry`, layer HTTP tranne il client REST. Zero riferimenti a FireDAC/Zeos/REST.Client. | `rtl`, `dbrtl` |
| `iORM_FireDAC_RT` *(nuovo)* | `iORM.DB.FireDAC.Connection.pas` (ex `iORM.DB.Connection.pas`), `.FireDAC.Query.pas`, `.FireDAC.Script.pas`, `ConnectionMonitor`, `MemTable` — più `IIoConnectionDef`/`FDManager` e la logica di `TioFirebirdConnectionDef`/`.SQLite`/`.MySql`/`.MSSQLServer` che oggi scrive parametri FireDAC-nativi (§4); si registra in `initialization`. | `iORM_CORE_RT`, `FireDAC*` |
| `iORM_Http_REST_RT` *(nuovo)* | Solo `iORM.Http.Connection.pas` (client REST.Client), si registra in `initialization`. Piccolissimo: un file spostato, non un sottosistema da riscrivere. | `iORM_CORE_RT`, REST client/types |
| `iORM_Zeos_RT` *(futuro)* | Stessa forma del pacchetto FireDAC, con le classi Zeos equivalenti. Prova che l'astrazione regge con una seconda libreria reale. | `iORM_CORE_RT`, `Zeos*` |

---

## 9. Decisione aperta — cosa fare di `ToMemTable`

Secondo lo sviluppatore originale, `ToMemTable` servirebbe solo per la connessione HTTP. Verifica di ogni chiamata reale nel repo: l'affermazione regge quasi del tutto, ma non completamente.

| Call site | Natura | Cosa fa |
|---|---|---|
| `iORM.Http.Server.Executor.pas:178` | HTTP server | `LMemTable := AioRequestBody.Where.ToMemTable`, poi `.SaveToStream(…, sfJSON)` — serializza il risultato per il client. |
| `iORM.Http.Server.Executor.pas:255` | HTTP server | Stesso pattern per `IioSQLDestination`. |
| `Test/Model_PhoneContacts/SampleData.pas:26` | controesempio | Query raw ad-hoc («il DB è vuoto?») su connessione diretta Firebird/SQLite — non HTTP. In una cartella di test, sostituibile con una query scalare in due righe. |
| `iORM.DB.MemTable.pas` | controesempio | `TioMemTable = class(TFDMemTable)`: componente visuale drop-on-form, non un uso di `ToMemTable`. Registrato in `iORM.Core.DT.Register.pas` ma con **zero riferimenti** in Samples/Test — sembra codice orfano. |

I due call-site reali e strutturali sono lato server HTTP, e in entrambi il `TFDMemTable` viene creato solo per essere immediatamente serializzato in JSON e buttato via — non viene mai mostrato in una grid, non viene mai fatto `ApplyUpdates`. Un uso di gran lunga più leggero di quello che l'interfaccia `TDataSet` lascia intendere.

> **ℹ️ Sulle tre opzioni valutate**
>
> **1 (rimandare l'HTTP)** non sembra necessario: l'accoppiamento reale è due chiamate in un solo file, non un problema strutturale che blocca il resto.
>
> **2 (un `TioMemTable` vero, indipendente da FireDAC)** risolverebbe il problema in generale, ma qui sarebbe lavoro sproporzionato al bisogno reale: significa reimplementare da zero un dataset in memoria compatibile con `TDataSet` (buffer, bookmark, filtri, …) per un caso d'uso che in pratica ha bisogno solo di produrre JSON da un cursore, mai di essere navigato o modificato. Il nome è anche già «occupato»: `iORM.DB.MemTable.pas` esiste già con quel nome, come componente diverso.
>
> **3 (rimuoverla) è la strada che i fatti suggeriscono**, ma in due mosse distinte: per i due call-site HTTP-server, sostituire `ToMemTable` con una serializzazione diretta «cursore → JSON» che non passa mai da un `TDataSet` concreto (elimina l'accoppiamento invece di nasconderlo dietro un'astrazione); per `IioWhere`/`IioSQLDestination`, rimuovere `ToMemTable` dall'interfaccia pubblica. Il call-site di test si aggiusta con una query scalare al posto del memtable.

> **⚠️ Da confermare**
>
> `iORM.DB.MemTable.pas`/`TioMemTable` sembra orfano in questo repo, ma potrebbe essere usato in progetti applicativi esterni non visibili da qui. Se conta come API pubblica da mantenere, resta semplicemente un componente *FireDAC-only, opzionale* nel package `iORM_FireDAC_RT` — non blocca nulla del resto, perché non sta su nessuna interfaccia core.

---

## 10. Se approvato — ordine di lavoro proposto

| Fase | Titolo | Contenuto |
|---|---|---|
| **1** | Rimuovere `TioConnectionType`, isolare il connection-def dal core | Eliminare l'enum e il metodo morto `ConnectionTypeToStrategy`. Smettere di far dipendere qualunque interfaccia core da `IIoConnectionDef = IFDStanConnectionDef`: il tipo resta, ma diventa un dettaglio privato di FireDAC, non più visibile fuori da lì. Verificabile a compilazione: nessun comportamento cambia ancora, cambia solo dove vive il dato. |
| **2** | Completare la quotatura del testo delle query | Indipendente dal resto: implementare `FieldNameToSqlFieldName` secondo `QuotedIdentifiers` in `TioSqlDataConverterFirebird`/`SqLite`/`MySql`, correggere MSSQL perché la rispetti invece di forzare sempre le parentesi quadre, aggiungere `TableNameToSqlTableName` (speculare, §6) e farlo chiamare da `TioTable.GetSql` al posto del riuso provvisorio del metodo dei campi. Nessuna dipendenza dall'Access Layer: si può fare da subito. |
| **3** | Quotatura della DDL (separata, non urgente) | Disegnare e uniformare la quotatura di `CREATE`/`ALTER TABLE` (oggi tre regole scollegate: Firebird nessuna, SQLite sempre sui campi, MSSQL sempre sulle tabelle — §6). Deliberatamente dopo la Fase 2 e su un meccanismo proprio, non condiviso con `IioSqlDataConverter`: la DDL ha un ciclo di vita ed esigenze diverse dalla query. Da riprendere quando le Fasi 1-2 sono chiuse, non bloccante per il resto. |
| **4a** ✅ | Access Layer dietro FireDAC — solo factory (connessione/query/script) | **Fatto, poi rivisto** (`IioAccessLayer`/`TioAccessLayerRegistry` generalizzati, `AccessLayerID` spostato alla base comune — vedi §3) prima di iniziare la Fase 4b. `IioDBAccessLayer`/`TioDBAccessLayerRegistry` (generici, core), `AccessLayerID` su `IioDBConnectionInfo`/`TioDBConnectionDef` (get-only su interfaccia/core, impostata da ciascun ConnectionDef leaf FireDAC, **nessun default nel core** — se una connessione non la imposta il lookup fallisce esplicitamente, non silenziosamente). `TioDbFactory.NewConnection/Query/Script` instradano tramite il registry. Tutto ciò che è FireDAC-specifico (`TioFireDACAccessLayer`, `TioFireDACConnectionDef` e le tre classi leaf rinominate con prefisso libreria, vedi §4) è stato spostato/rinominato fuori dal pacchetto core — pronto per un pacchetto Delphi dedicato (creazione del `.dpk`/`.dproj` a cura dell'utente). `TioDBConnectionDef` (core) non ha più `ConnectionDef`/`GetConnectionDef` in nessuna forma. |
| **4b** ✅ | `DatabaseExists`/`CreateDatabase` per motore | **Fatto**: si spostano su `IioConnectionDB`, implementati da `TioFireDACFirebirdConnection`/`TioFireDACSQLiteConnection` (pacchetto FireDAC), costruiti via il nuovo `IioDBAccessLayer.NewProbeConnection`/`TioDbFactory.ProbeConnection` (connessione non aperta subito, per risolvere la circolarità apri-per-verificare-se-esiste). `TioDBBuilderStrategyBase.DatabaseExists`/`CreateDatabase` non più astratti, Firebird/SqLite Strategy non hanno più override propri. `OpenAdminConnection`/MSSQLServer resta fuori scope (già rotto/Enterprise-only, non più ripreso in nessuna fase successiva). |
| **4c** ✅ | `TioConnectionManager` smette di parlare con `FDManager` | **Fatto**: `NewConnectionDef`/`GetConnectionDefByName`/`GetCurrentConnectionDef`/`GetDatabaseFileName` rimossi da `iORM.ConnectionContainer.pas` (core) e spostati/ricreati come `TioFireDACConnectionDefs` nel pacchetto FireDAC (`iORM.DB.AccessLayer.FireDAC.ConnectionDefs.pas`), unico chiamante rimasto dopo la Fase 4b. I due residui cosmetici in `iORM.DBBuilder.Strategy.Base.pas` (`Params.DriverID` per il commento d'intestazione dello script generato) sono stati eliminati insieme al parametro `ADriverID` di `IioDBBuilderSqlScript.ScriptBegin`, invece di essere trasformati in una chiamata a scatola nera. `CheckConnectionName` non valida più contro `FDManager.ConnectionDefs` (ridondante, dimostrato dall'ordine di popolamento in `InitConnectionDef`/`InternalRegisterConnectionDef`). `iORM.ConnectionContainer.pas` non ha più alcun `uses FireDAC.Comp.Client` né riferimento a `FDManager`. ⚠️ **Rivisto in Fase 4d**: l'affermazione "il core è ora completamente privo di riferimenti FireDAC" era prematura — misurava solo `iORM.ConnectionContainer.pas`, non l'intero pacchetto `iORM_CORE_RT`. La rimozione manuale di `FireDAC`/`FireDACCommon`/ecc. da `requires` in quel `.dpk` (fatta dall'utente, non in questa fase) ha fatto emergere molti altri residui — vedi §11. |
| **4d** 🔍 (parziale) | Ultimi residui FireDAC nel core, emersi dalla pacchettizzazione manuale | Vedi §11. **§11.2/§11.3 fatte** (non committate): rinomine/spostamenti FireDAC + `TioFireDACConnectionDB` per il wait-cursor; estrazione completa del monitor SQL (`TioMonitorMode`/`TioSQLMonitor`/`TioConnectionMonitor`). **§11.1 aperta**: decisione di design su `TioInternalSqlConnection`/`TioInternalSqlQuery` e sul `NestedLoadToMemTable` di `iORM.PersistenceStrategy.DB.pas` — vero blocco residuo per una build reale di `iORM_CORE_RT.dpk`. **§11.4 aperta**: smontaggio blocco alias di `iORM.pas`, verifica cicli già fatta (§11.4), nessun rischio trovato. |
| **5** | Estrarre FireDAC e il client HTTP nei rispettivi package, rinominare i componenti | Spostare le unit implementative in `iORM_FireDAC_RT.dpk`/`iORM_Http_REST_RT.dpk`; rinominare le quattro classi `TioXxxConnectionDef` con prefisso di libreria (`TioFDFirebirdConnectionDef`, …) per convivere con altre librerie nello stesso progetto. `iORM_CORE_RT` smette di richiedere pacchetti FireDAC o REST. **Parzialmente sovrapposta alla 4d** (l'utente ha già creato `iORM_FireDAC_RT.dpk` a mano) — le due fasi confluiscono. |
| **6** | Chiudere `ToMemTable` | Serializzazione diretta cursore→JSON nei due call-site HTTP-server; rimozione di `ToMemTable` da `IioWhere`/`IioSQLDestination`; sistemare il call-site di test. Decisione su `TioMemTable` orfano (§9) presa insieme all'utente prima di toccarlo. |
| **7** | Prova con Zeos | Implementare `iORM_Zeos_RT` per almeno un motore (es. SQLite o Firebird via ZeosDBO), coi propri componenti `TioZeosXxxConnectionDef`, come verifica reale dell'astrazione — compreso un `DriverID` diverso da quello FireDAC per lo stesso motore. Qui si scoprono eventuali assunzioni rimaste nascoste. |

---

## 11. Fase 4d — ultimi residui FireDAC nel core, emersi dalla pacchettizzazione manuale

L'utente ha creato a mano `iORM_FireDAC_RT.dpk`/`.dproj` e tolto `FireDAC`/`FireDACCommon`/`FireDACCommonDriver`/`FireDACIBDriver`/`FireDACCommonODBC`/`FireDACSqliteDriver` da `requires` in `iORM_CORE_RT.dpk` (`contains` non ancora toccato). Il pacchetto core non compila più: `E2003 Undeclared identifier: 'IioQuery'` in `iORM.SynchroStrategy.EtmBased.pas`. L'errore è solo il sintomo più a valle di una catena di rotture — analisi completa qui.

### 11.1 La causa diretta: alias FireDAC dentro una unit altrimenti generica

`iORM.DB.Interfaces.pas` (core, ancora in `contains`) ha `FireDAC.Comp.Client`/`FireDAC.Stan.Param` nella `interface uses` solo per 4 alias:

```delphi
TioInternalSqlConnection = TFDConnection;
TioInternalSqlQuery = TFDQuery;
TioParam = TFDParam;
TioParams = TFDParams;
```

Il resto della unit (`IioTransactionCollection`, `TioLogicRelation`, `TioCompareOperator`, le costanti `KEY_*`) è genuinamente core. Questi 4 alias sono usati come **tipo di ritorno pubblico** in due interfacce core: `IioConnectionDB.GetConnection: TioInternalSqlConnection` (`iORM.DB.Connection.Interfaces.pas`) e `IioQuery.GetQuery: TioInternalSqlQuery` (`iORM.DB.Query.Interfaces.pas`). Rimossa la disponibilità di `FireDAC` dal `requires`, `iORM.DB.Interfaces.pas` non compila più, e la rottura si propaga a cascata a ogni unit che lo usa — compreso `iORM.SynchroStrategy.EtmBased.pas`, che con l'errore riportato non ha alcun legame diretto.

Codice core che usa membri FireDAC-specifici **oltre** il tipo di ritorno, non solo tramite la firma: `iORM.PersistenceStrategy.DB.pas`, `NestedLoadToMemTable` (~riga 947-965) chiama `LQry.GetQuery.FetchOptions.Unidirectional`, `.FetchAll`, `.Data` — stessa famiglia del tema `ToMemTable`/`TFDMemTable` già discusso e accantonato in §9, mai risolto fino in fondo.

> **Non ancora deciso**: che tipo usare al posto di `TioInternalSqlConnection`/`TioInternalSqlQuery` sulle interfacce core (`TObject`? un wrapper?), e come riscrivere `NestedLoadToMemTable` senza toccare membri FireDAC-specifici. Serve una decisione di design prima di implementare — non affrontato in questa sessione.
>
> **Aggiornamento — perimetro confermato dopo §11.2/§11.3**: con quelle due fasi chiuse, un grep mirato (`FireDAC\.|TFD[A-Z]`, esclusi i file già nel pacchetto FireDAC) lascia solo questi file, tutti riconducibili a §11.1 o alla famiglia `ToMemTable`/§9: `iORM.DB.Interfaces.pas`, `iORM.PersistenceStrategy.DB.pas` (i due già noti sopra); `iORM.Where.Interfaces.pas`/`iORM.Where.pas`, `iORM.DB.SQL.Destination.Interfaces.pas`/`.pas`, `iORM.PersistenceStrategy.Interfaces.pas`/`.Http.pas` (tutti `ToMemTable: TFDMemTable` sulle interfacce pubbliche `IioWhere`/`IioSQLDestination` — stesso tema già in §9, non nuovo ma ora confermato più esteso di quanto lì descritto); `iORM.Http.Server.Executor.pas`/`http_server_units\iORM.Http.Server.WiRL.Resource.pas` (i due call-site reali, già noti). **Novità non ancora vista prima**: `iORM.Abstraction.VCL.pas`/`.FMX.pas` usano `FireDAC.VCLUI.Wait`/`FireDAC.FMXUI.Wait` — da capire se stesso pattern del wait-cursor appena risolto in §11.2 o altro; non approfondito. `iORM.DB.ConnectionDef.MSSQLServer.pas` confermato fuori scope (già escluso dal `contains` Professional, non un problema reale). Questo è ora l'intero residuo — nessun'altra fuga FireDAC nel core oltre a questo elenco.

### 11.2 ✅ Unit interamente FireDAC ancora nel `contains` di `iORM_CORE_RT.dpk`

**Fatto.** Spostate in `iORM_FireDAC_RT.dpk`, rinominate secondo lo schema `iORM.DB.AccessLayer.FireDAC.*`:

| Nome attuale | Nuovo nome | Note |
|---|---|---|
| `iORM.DB.FireDAC.Query.pas` | `iORM.DB.AccessLayer.FireDAC.Query.pas` | solo rinomina, classe `TioFDQuery` invariata |
| `iORM.DB.FireDAC.Script.pas` | `iORM.DB.AccessLayer.FireDAC.Script.pas` | solo rinomina |
| `iORM.DB.MemTable.pas` | `iORM.DB.AccessLayer.FireDAC.MemTable.pas` | solo rinomina; `TioMemTable` — possibile componente orfano, vedi §9, non toccato |
| `iORM.DB.ConnectionDef.MSSQLServer.pas` | *(non rinominata)* | confermato già escluso dal `contains` Professional (commento header del `.dpk`) — non è mai stato un problema reale, fuori scope |
| `iORM.DB.ConnectionDef.Interfaces.pas` | `iORM.DB.AccessLayer.FireDAC.ConnectionDef.Interfaces.pas` | solo rinomina |

`iORM.DB.Connection.pas` confermato **non** spostata (resta core, `TioConnectionDB` genuinamente generica). Risolto il problema distinto: i 10 import di registrazione driver (`FireDAC.Stan.Def`, `.Phys.SQLite`, `.Phys.SQLiteWrapper.Stat`, `.Phys.FB`, `.Stan.ExprFuncs`, `.Stan.Intf`, `.Phys`, `.DApt`, `.UI.Intf`, `.ConsoleUI.Wait`, `.Stan.Async`) rimossi dall'`interface uses`, spostati in `iORM.DB.AccessLayer.FireDAC.pas` (l'unit "entry point" del pacchetto). Il campo `FFDGUIxWaitCursor: TFDGUIxWaitCursor` non è stato semplicemente rimosso: dato che `TioConnectionDB` viene istanziata **direttamente** da `TioFireDACAccessLayer.NewConnection` (non solo tramite le sottoclassi Firebird/SQLite), si è creata una nuova sottoclasse intermedia `TioFireDACConnectionDB(TioConnectionDB)` (nuovo file `iORM.DB.AccessLayer.FireDAC.Connection.pas`, pacchetto FireDAC) che aggiunge solo il wait-cursor; `TioFireDACFirebirdConnection`/`TioFireDACSQLiteConnection` ora derivano da questa invece che direttamente da `TioConnectionDB`; `NewConnection` costruisce `TioFireDACConnectionDB` invece di `TioConnectionDB`.

### 11.3 ✅ Il monitor SQL è un concetto FireDAC, non un concetto core — va spostato per intero

**Fatto.** `iORM.DB.ConnectionMonitor.pas` → `iORM.DB.AccessLayer.FireDAC.ConnectionMonitor.pas` (pacchetto FireDAC), che ora contiene anche `TioMonitorMode` (spostato da `iORM.CommonTypes.pas`) e `TioSQLMonitor` (spostato da `iORM.DB.ConnectionDef.pas`) — colocati nello stesso file poiché `TioSQLMonitor` esiste solo per esporre `TioConnectionMonitor` come componente drag-on-form. `TioSQLMonitor.SetMode` ora chiama `TioConnectionMonitor.Mode` direttamente (stessa unit) invece di passare per `TioConnectionManager.Monitor` (rimosso da `iORM.ConnectionContainer.pas`, core — nessun consumatore rimasto). Il re-export di `TioMonitorMode` nel facade `iORM.pas` (righe 114-117, 291-292) rimosso di conseguenza. Registrazione palette spostata da `iORM.Core.DT.Register.pas` a `iORM.DB.AccessLayer.FireDAC.DT.Register.pas` (insieme a quella di `TioMemTable`, stesso motivo). Effetto collaterale: `iORM.DB.ConnectionDef.pas` e `iORM.DB.AccessLayer.FireDAC.pas` hanno perso anche `iORM.CommonTypes` dalle rispettive `uses` (nessun altro identificatore di quella unit era più usato, verificato per confronto con le dichiarazioni reali di `iORM.CommonTypes.pas`).

Verificato via compilazione standalone (stesso comando `dcc32 -NS...` di Round 10) di tutte le 13 unit toccate/nuove nel pacchetto FireDAC — pulita, solo gli hint/warning di base già noti. **Nota sui limiti di questa verifica**: `dcc32` grezzo non applica i vincoli di appartenenza a pacchetto (`requires`/`contains`) — una chiusura pulita di `iORM.pas` con questo metodo non garantisce che una build reale di `iORM_CORE_RT.dpk` (in IDE/msbuild) compili, perché quella verifica gli E2161-style "unit appartiene a un pacchetto non richiesto" che `dcc32` da riga di comando ignora. Per questo, il vero blocco residuo di compilazione reale del pacchetto resta §11.1 (`iORM.DB.Interfaces.pas`), verificato per lettura del codice, non per compilazione.

| Elemento | File | Ruolo |
|---|---|---|
| `TioMonitorMode` (enum) | `iORM.CommonTypes.pas:130` | dichiarazione — porta già nel codice il commento originale `// FD monitor and trace mode` |
| Re-export nel facade | `iORM.pas:114-117` (`mmDisabled`/`mmRemote`/`mmFlatFile`) e `:292` (`TioMonitorMode = iORM.CommonTypes.TioMonitorMode`) | assorbito dalla rimozione del blocco alias, §11.4 |
| `TioSQLMonitor` (componente drag-on-form) | `iORM.DB.ConnectionDef.pas:125-135,152-173` | isolato — nessun'altra classe del file lo referenzia; `SetMode` chiama `io.Connections.Monitor.Mode` |
| Registrazione palette | `iORM.Core.DT.Register.pas:90` | `RegisterComponents('iORM - Connections', [TioSQLMonitor]);` |
| `TioConnectionManager.Monitor` | `iORM.ConnectionContainer.pas:133,475` | unico chiamante è `TioSQLMonitor.SetMode` — rimosso quello, il metodo non serve più in core |
| `TioConnectionMonitor` (classe FireDAC) | `iORM.DB.ConnectionMonitor.pas` | già `{$IFDEF MSWINDOWS}`, usa `FireDAC.Moni.Base/.RemoteClient/.FlatFile/.Comp.Client` |

Uso reale nel repo: **zero** in Samples/Test/IDE_Expert. Effetto collaterale utile: rimosso `TioSQLMonitor`, `iORM.DB.ConnectionDef.pas` perde anche il bisogno di `uses iORM.ConnectionContainer` in implementation — nessun altro punto del file lo usa.

Decisione dell'utente: `TioSQLMonitor` diventa una feature specifica del pacchetto FireDAC (non un contratto generico sull'Access Layer, per ora — «poi vedremo come utilizzarlo in futuro»); `TioMonitorMode` si sposta con lui, fuori da `iORM.CommonTypes.pas`.

### 11.4 `iORM.pas` non è un facade puro — decisione: separare l'alias-block dalla classe `io`

Verifica riga per riga di `iORM.pas` (2337 righe): il file ha due parti nettamente diverse, non un blocco omogeneo di re-export.

1. **Righe ~51-827**: blocco `const`/`type` di puri alias verso altre unit (es. `TioSameVersionWin = iORM.ConflictStrategy.SameVersionWin.TioSameVersionWin;`), incluso un sotto-blocco esplicitamente commentato dall'autore originale — *"Attributes aliases to make sure you have to include fewer units (in practice only the iORM unit) in the uses part of the units that use iORM"* — che copre gli shortcut degli attributi di mapping (`ioField`, `ioID`, `ioOID`, `ioSkip`, …) quasi certamente usati nelle dichiarazioni `[ioField]`/`[ioID]` di ogni classe modello, in Samples/Test e potenzialmente in progetti esterni dell'utente.
2. **Righe ~830-2337 (la maggioranza del file)**: l'implementazione reale della classe `io` — `io.Load`, `io.Where`, `io.PersistObject`, `io.Show`, `io.RefTo`, `io.SQL`, `io.StartTransaction`, centinaia di metodi. Non è re-export di nulla: è il punto d'ingresso fluent dell'intero framework, non ha un'altra "casa".

**Decisione dell'utente**: rimuovere il blocco 1 (alias/attributi), mantenere il blocco 2 (classe `io`) intatto. Riconciliare tutte le unit che oggi si affidano al blocco 1 tramite `uses iORM` — verificato che sono **almeno 66 unit** in `Source\` (senza contare Samples/Test/IDE_Expert) che referenziano la unit `iORM` nuda, non ancora analizzate identificatore per identificatore per sapere quali si affidano davvero al blocco alias piuttosto che alla classe `io`.

> **✅ Prerequisito verificato — nessun riferimento circolare trovato.** Metodo: classificati tutti i 66 file per uso di `iORM` nudo in `interface` vs. solo `implementation` (prima classificazione grezza aveva 6 falsi positivi da commenti/licenza con "iORM," a metà frase, corretti a mano). Risultato: **solo 4 file su 66** usano `iORM` nella propria `interface` — gli altri 62 lo usano solo in `implementation`, dove Delphi non può mai generare un ciclo (una dipendenza reciproca fra due sezioni `implementation` è sempre ammessa; il vincolo vale solo fra due sezioni `interface`). Per questi 62, qualunque unit reale sostituisca `iORM`, zero rischio strutturale.
>
> I 4 casi `interface` reali, verificati singolarmente:
>
> | File | Identificatore da facade usato | Fix |
> |---|---|---|
> | `iORM.Http.Body.Request.pas` | nessuno in realtà — `IioWhere`/`TioPersistenceIntentType`/`TioNullable*` risolvono già tramite import diretti già presenti (`iORM.Where.Interfaces`, `iORM.CommonTypes`) | rimuovere `iORM`, nessuna sostituzione |
> | `iORM.Where.NestedProp.Resolver.pas` | idem — tutto risolve già (in un caso, `IioProperty`, transitivamente tramite `iORM.Context.Map.Interfaces`, che la importa a sua volta) | rimuovere `iORM`, nessuna sostituzione |
> | `iORM.DB.DataSet.Master.pas` | `IioWhere` (da `iORM.Where.Interfaces`), non ancora importata direttamente | aggiungere `iORM.Where.Interfaces` |
> | `iORM.LiveBindings.PrototypeBindSource.Master.pas` | `IioWhere`, stesso caso | aggiungere `iORM.Where.Interfaces` |
>
> Per i due che richiedono un nuovo import diretto, verificata la `interface uses` di `iORM.Where.Interfaces.pas` stessa (`System.Classes`, `System.Rtti`, `Data.Bind.ObjectScope`, `iORM.Context.Properties.Interfaces`, `iORM.Context.Table.Interfaces`, `iORM.Where.SqlItems.Interfaces`, `iORM.Interfaces`, `iORM.CommonTypes`, `iORM.Resolver.Interfaces`, `iORM.Where.Destinations`, `iORM.Context.Map.Interfaces`, `iORM.StdActions.Interfaces`, più `FireDAC.Comp.Client` — vedi nota sotto): nessun riferimento a LiveBindings/DataSet, quindi nessun percorso di ritorno verso i due file consumatori. Confermato anche che nessuno dei 4 file usa la classe `io` nella propria `implementation` — il fix è isolato, non tocca altro.
>
> **Ancora da fare, non bloccante**: per i 62 file solo-`implementation`, determinare per ciascuno quali identificatori del blocco alias usano davvero (alcuni potrebbero non usarne nessuno — solo la classe `io` — e restare invariati con `uses iORM;`); è il lavoro di riconciliazione vero e proprio, distinto dalla verifica di circolarità ora chiusa.

> **Effetto collaterale trovato durante la verifica, non ancora approfondito**: `iORM.Where.Interfaces.pas` ha `FireDAC.Comp.Client` nella propria `interface uses` — un'altra fuga FireDAC nel core, distinta da quelle già elencate in §11.1-11.3.

Per lo scope attuale (FireDAC fuori dal core): confermato che l'unico contenuto FireDAC-correlato in tutto `iORM.pas` è il re-export di `TioMonitorMode` (§11.3) — nessun altro riferimento FireDAC nel file. Lo smontaggio completo del blocco alias è quindi una questione più ampia e in parte indipendente, che l'utente ha comunque deciso di affrontare ora.

---

*Fasi 1-3 (rimozione codice morto, quotatura query, quotatura DDL) e 4a-4c (Access Layer dietro FireDAC, `DatabaseExists`/`CreateDatabase`, disaccoppiamento completo di `TioConnectionManager` da `FDManager`) implementate e committate su `ref_Refactoring_Connection_Classes`. Fase 4d (§11): §11.2 (rinomine/spostamenti FireDAC, incluso il nuovo `TioFireDACConnectionDB` per il wait-cursor) e §11.3 (estrazione completa del monitor SQL) implementate, non ancora committate. §11.1 (alias `TioInternalSqlConnection`/`ToMemTable`) e §11.4 (smontaggio blocco alias `iORM.pas`, verifica cicli già completata senza rischi) restano da fare. In sospeso da prima, indipendenti da questa proposta: il file `Server.Form.Main.pas` (sample WiRL) e il generatore DBBuilder per MSSQLServer.*

*Questo file è uno snapshot in Markdown della discussione; la versione più aggiornata e navigabile resta l'[artifact "iORM Access Layer"](https://claude.ai/code/artifact/de7af12e-2880-4644-a290-0e5cc799a740).*
