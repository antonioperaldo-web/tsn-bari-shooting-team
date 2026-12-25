# TSN Bari Shooting Team

PWA mobile-first per la squadra sportiva TSN Bari. Il progetto usa HTML/CSS/JavaScript senza framework, Supabase per autenticazione e database e Cloudflare Pages per la pubblicazione.

## Funzioni

- Accesso privato: gli account sono invitati dal responsabile, senza registrazione pubblica.
- Ruoli tecnico, atleta e genitore.
- Gestione profili, specialità, sesso e anno di nascita; categoria UITS 2026 calcolata automaticamente.
- Calendario gestito dal tecnico con distinzione tra allenamenti e gare.
- **Risultati inseriti dall'atleta**: scelta della gara già presente nel calendario, specialità ISSF, inserimento delle singole serie e totale calcolato automaticamente.
- L'atleta può riaprire e modificare liberamente le proprie serie.
- Il risultato resta collegato all'evento/gara e alla specialità, evitando duplicati per la stessa combinazione atleta-gara-specialità.
- Storico risultati consultabile dall'atleta, dal genitore collegato e dal tecnico secondo il ruolo.
- Pistola con punteggio intero; carabina con decimali.
- Regole di colpi per le categorie giovanili: Giovanissimi 20, Allievi 30; Ragazzi, Juniores, Seniores e Master normalmente 60, con programmi specifici per alcune specialità.
- Sfide con approvazione del tecnico, XP, achievement, bacheca moderata e note riservate del tecnico.
- PWA installabile su smartphone.

## Catalogo sportivo UITS 2026

Il catalogo iniziale comprende le specialità elencate nel Titolo 2, Art. 2 del Programma Sportivo Federale ISSF 2026: carabina, pistola, bersaglio mobile, 300 m Open, Open VI e specialità Para. Le specialità disponibili nella tendina sono filtrate in base alla categoria dell'atleta. Target Sprint è una prova a tempo e non viene trattata come somma di serie in questa maschera.

Categorie 2026 e anni di nascita:
- Giovanissimi: 2015–2016
- Allievi: 2013–2014
- Ragazzi: 2011–2012
- Juniores: 2005–2010
- Seniores: 1976–2004
- Master: 1975 e precedenti

Per Juniores, Seniores e Master viene mantenuta la distinzione Uomini/Donne. Le categorie speciali Para, Open VI e Open 300 m possono essere impostate manualmente dal tecnico. Le sottofasce Junior 1/Junior 2 e Master/Gran Master/Veterani non sono gestite come categorie separate nel profilo: il PSF prevede che siano applicate solo a determinate competizioni. Il programma specifico della gara prevale sul numero standard di colpi; il catalogo potrà essere aggiornato se UITS pubblicherà integrazioni o rettifiche.

Fonte: [Programma Sportivo Federale UITS ISSF 2026](https://cdn.tsnbagheria.it/docs/programmi-sportivi/2026/UITS-ProgrammaSportivoFederale2026.pdf).

## Aggiornamento di un progetto Supabase già esistente

1. Prima di tutto fai un backup del database da Supabase.
2. Apri **Supabase → SQL Editor → New query**.
3. Apri `upgrade.sql`, copia tutto il contenuto e premi **Run**. Questo aggiunge i campi categoria, il tipo evento e la tabella risultati con le policy RLS.
4. Verifica che `config.js` contenga il Project URL e la chiave pubblica/anon del tuo progetto. Non inserire mai `service_role`.
5. Carica i file aggiornati su GitHub mantenendo `index.html` e `config.js` nella radice del progetto.
6. Cloudflare Pages eseguirà il nuovo deploy dopo il push su `main`.

**Importante:** il file `upgrade.sql` è destinato a un database che contiene già le tabelle della versione precedente (`profiles`, `events`, `parent_links` e le tabelle delle funzioni già presenti). Non eseguirlo su un progetto Supabase vuoto.

## Installazione da zero

Per una nuova installazione, esegui `schema.sql` in Supabase SQL Editor. Poi:
1. Configura `config.js` con Project URL e chiave pubblica.
2. Disabilita la registrazione pubblica in Supabase Authentication.
3. Crea/invita il primo utente da Authentication → Users.
4. Promuovi il primo utente a tecnico dal SQL Editor:

```sql
update public.profiles
set role='coach', display_name='Tecnico TSN Bari'
where id='UUID-DEL-TECNICO';
```

5. Invita gli atleti e i genitori da Authentication → Users. Per i genitori imposta il ruolo `parent` dal pannello o tramite SQL; il tecnico potrà poi collegarli agli atleti da Gestione squadra.

## Creazione di una gara e inserimento dei punteggi

1. Il tecnico apre **Calendario**, seleziona il tipo evento **Gara**, inserisce titolo, data e luogo e salva.
2. L'atleta apre **Risultati** e sceglie la gara dal calendario.
3. Seleziona la specialità proposta per la propria categoria.
4. Inserisce il punteggio di ogni serie. Il totale si aggiorna automaticamente.
5. Salva. In seguito può selezionare **Modifica serie** per correggere liberamente i propri valori.

Le gare passate restano selezionabili nello storico e per l'inserimento dei risultati.

## Pubblicazione Cloudflare Pages

- Framework preset: `None` / `No framework`.
- Build command: nessuno (oppure `exit 0` se richiesto dalla dashboard).
- Build output directory: `/` oppure `.` secondo la dashboard.
- I file statici devono rimanere nella radice pubblicata.

## Sicurezza e privacy

- Le chiavi `service_role`, password e token non devono mai essere pubblicati.
- La chiave pubblica/anon in `config.js` è utilizzabile nel browser; la protezione dei dati dipende dalle policy RLS.
- Le policy consentono all'atleta di leggere e modificare solo i propri risultati; il genitore collegato può consultarli; il tecnico può consultarli tutti. La scrittura dei risultati è riservata all'atleta.
- Gli account dei minori vanno gestiti secondo le procedure dell'associazione e con le autorizzazioni dei genitori/tutori.
- Prima dell'uso reale, verifica informativa privacy, base giuridica, autorizzazioni, tempi di conservazione e trattamento dei dati dei minori.
- Esegui backup periodici. I piani gratuiti possono avere limiti e condizioni che cambiano nel tempo.

## Verifiche prima della messa online

Esegui i test con account separati tecnico, atleta e genitore:
- Il tecnico crea un evento di tipo Gara.
- L'atleta vede la gara nella tendina Risultati.
- Carabina: inserimento serie con decimali e somma automatica.
- Pistola: inserimento serie con numeri interi e somma automatica.
- L'atleta salva, ricarica la pagina e ritrova il risultato.
- L'atleta modifica una serie e il totale si aggiorna.
- Il genitore collegato vede il risultato senza poterlo modificare.
- Il tecnico vede i risultati di tutta la squadra.
- Un atleta non può leggere o modificare i risultati di un altro atleta.


## Configurazione recupero password (Cloudflare Workers)

Nel pannello Supabase apri **Authentication → URL Configuration** e imposta:

- **Site URL**: `https://tsn-bari-shooting-team.antonio-peraldo.workers.dev`
- **Redirect URLs**: aggiungi `https://tsn-bari-shooting-team.antonio-peraldo.workers.dev/**` (oppure, se il pannello non accetta il carattere jolly, aggiungi l'URL esatto `https://tsn-bari-shooting-team.antonio-peraldo.workers.dev/`).

Il link di recupero deve tornare al dominio pubblico del sito, non a `localhost`. Dopo aver salvato queste impostazioni, richiedi nuovamente l'email di recupero password.


## Correzione permessi e ruoli (bugfix)

Prima di usare la gestione squadra, apri Supabase → SQL Editor ed esegui tutto il file `fix-permessi-ruoli.sql`. La correzione assegna al tecnico i permessi RLS necessari per leggere e aggiornare i profili, salvare le categorie e assegnare i ruoli Tecnico/Atleta/Genitore. Non modifica password o dati degli atleti. Dopo l'esecuzione, esci e rientra nel sito.


## Aggiornamento risultati (25/12/2026)

- L'atleta visualizza tutte le gare del calendario, comprese quelle già concluse, e può inserire o modificare le proprie serie in qualsiasi momento.
- Ogni gara mostra il pulsante **Inserisci / modifica risultato** per l'atleta.
- Il tecnico dispone del quadro generale dei risultati della squadra e di una scheda individuale per ciascun atleta, con storico delle gare, serie e punteggi.
- I risultati sono univoci per atleta + gara + specialità: il salvataggio aggiorna la scheda esistente.
- La compilazione e la modifica restano riservate all'atleta; il tecnico consulta i risultati.

Per aggiornare un database già esistente, esegui `risultati-coach-migration.sql` in Supabase → SQL Editor. Poi sostituisci i file del repository con quelli di questo pacchetto. Conserva in `config.js` i tuoi valori Supabase già configurati: non sovrascriverli con segnaposto.
