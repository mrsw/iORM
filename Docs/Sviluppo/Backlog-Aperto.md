# Backlog dei punti aperti - iORM (fork iORM_MrSw)

Stato al 2026-11-17. Raccoglie i punti ancora aperti di iORM (fork iORM_MrSw) ricavati dalla memoria di lavoro (note di
progetto) e da git. Nasce il 2026-10-13 dal backlog di Exigit (`Docs\Sviluppo\Backlog-Aperto-Non-GitLab.md`
nel repo Exigit), da cui sono state spostate le voci che riguardano questo repo: gli ID sono propri di
questo documento e, tra parentesi, c'è l'ID che la voce aveva in Exigit.

**Legenda.** `[M]` = ricavato dalla memoria di lavoro, `[G]` = ricavato da git. Le voci marcate
*(da verificare)* hanno una nota che potrebbe essere superata dal codice.

**Come si aggiorna.** Quando un punto si chiude, si sposta nella sezione "Chiusi di recente" in
fondo (non si cancella in silenzio) e si aggiorna la data in testa. Lo stato reale resta nel codice
e in git: questo documento è un promemoria derivato.

**Versione stampabile.** `Backlog-Aperto.html` si rigenera da questo file con
`python backlog-md-to-printable.py` (nella stessa cartella; accetta il percorso del `.md` e `-o` per
l'uscita; richiede anche `gitlab-work-items-to-printable.py`, che fornisce il modello della pagina). Va
rigenerato e committato insieme al `.md` a ogni modifica delle tabelle (gli ID delle voci non si
rinumerano: una voce chiusa si sposta in fondo; una riga con più argomenti si divide in voci con ID a
lettera, per esempio `A1a` e `A1b`, perché ogni scheda dell'HTML ha un solo argomento).

## A. Bug e qualità

| # | Punto | Fonte |
|---|---|---|
| A1 | **`Reload` non notifica mai i controlli collegati (ex D2a):** confermato nel sorgente (`iORM.LiveBindings.CommonBSAPersistence.pas`, riga 400: `GetReloadTerminateMethod(..., False); // Notify = false (verificar`). | M, G |
| A2 | **Audit del pattern "`Result` non inizializzato" (ex D2b):** da fare dopo il bug di `TioPersistenceStrategyDB.Count`, già corretto con `Result := 0;` subito dopo `inherited;` (a luglio faceva rispondere `True` a `io.Exists<T>` con zero righe). Cercare nella libreria le funzioni con `Result` numerico o booleano che lo accumulano o lo assegnano solo in alcuni rami. | M, G |
| A3 | **Errore `GetBSA` con `TypeName` vuoto in chiusura (ex D2c):** visto una volta il 2026-10-02 in Exigit, da riprodurre. Sospetto, non verificato: le modifiche del fork +mrsw.30-32 contro i riferimenti dangling. | M, G |

## B. Miglioramenti futuri

| # | Punto | Fonte |
|---|---|---|
| B1 | **`ORDER BY` e paginazione non globali nei caricamenti per interfaccia su più tabelle:** quando un'interfaccia è implementata da classi su tabelle diverse, senza un antenato comune mappato sulla stessa tabella, `TioPersistenceStrategyDB._DoLoadList` (e `LoadDataSet`) esegue una query per ogni tabella risolta (`rmAllDistinctByConnectionAndTable`) e accoda i risultati. L'`ORDER BY` e il limite (`SELECT FIRST %d SKIP %d` in `TioSqlGeneratorFirebird.GenerateSqlSelect`) valgono dentro ciascuna query: l'elenco esce ordinato a blocchi, uno per tabella, e con la paginazione progressiva ogni pagina aggiunge un pezzo di ciascun blocco. Correzione possibile: una sola select con `UNION ALL` dei rami (colonne mancanti a `NULL`, discriminatore della classe per riga come nel TrueClass), `ORDER BY` e limite sull'insieme; da valutare anche `Count`, `Max`/`Min` e le WHERE con proprietà annidate. Caso noto in Exigit: `ICadastralLocation` (`Municipalities` + `BirthLocations`), oggi non usato da nessuna lista (le liste caricano `IBirthLocation`, su una sola tabella), quindi non urgente. Il caso con antenato comune mappato sulla stessa tabella è già corretto (`Upstream/29-Polymorphic-Loads-With-A-Mapped-Common-Ancestor.md`), e dal 2026-11-17 anche quello di classi sorelle sulla stessa tabella senza antenato comune mappato: una sola query, con una condizione TrueClass per classe in `OR` (`Upstream/31-Polymorphic-Loads-Of-Sibling-Classes-On-One-Table.md`). Resta aperto solo il caso con tabelle diverse. | M, G |
| B2 | **Dimensione di una colonna condivisa decisa dalla prima classe visitata dal DBBuilder:** quando più classi mappate sulla stessa tabella hanno una property sullo stesso campo con definizioni diverse (per esempio `ioVarchar(11)` e `ioVarchar(16)`), `TioDBBuilderSchemaBuilder.BuildSchemaTable` aggiunge il campo per ogni mappa e `TioDBBuilderSchemaTable.AddField` tiene la prima definizione (confronto solo sul nome), scartando le altre senza avviso. L'ordine di visita è quello del dizionario delle mappe (`TioMapContainer.GetContainer`), non quello di dichiarazione: può cambiare aggiungendo o rinominando una classe. Correzione possibile: tenere la dimensione maggiore (e la precisione/scala maggiori) oppure sollevare un errore o un avviso quando le definizioni differiscono; da valutare anche tipo, `NotNull` e default diversi. Workaround: dichiarare la colonna uguale in tutte le classi, con una costante condivisa per la dimensione. | M |

## Chiusi di recente (non più da fare)

- Nessuna voce chiusa: il backlog nasce il 2026-10-13.
