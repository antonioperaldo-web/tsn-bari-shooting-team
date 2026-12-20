# TSN Bari Shooting Team

PWA open source per la community sportiva del settore giovanile TSN Bari. Interfaccia mobile-first, autenticazione Supabase, database PostgreSQL, ruoli tecnico/atleta/genitore, sfide con approvazione del tecnico, XP, achievement, calendario, bacheca moderata e note riservate del tecnico.

## Stato del progetto

Questo pacchetto è uno **starter deployabile**: include frontend, schema SQL con Row Level Security e istruzioni di pubblicazione. Non è ancora online e non contiene account o dati reali. Prima di invitare i ragazzi, completa configurazione, test e verifica delle policy con account di prova.

## Stack gratuito iniziale

- **GitHub**: repository pubblico e codice open source.
- **Cloudflare Pages**: hosting statico e URL `*.pages.dev`.
- **Supabase**: autenticazione e PostgreSQL.

I piani gratuiti hanno limiti e non equivalgono a un servizio con SLA. Supabase Free può sospendere i progetti dopo una settimana di inattività; controlla sempre i limiti e le condizioni aggiornate. Per un servizio essenziale per un'organizzazione sportiva, pianifica backup e un eventuale piano a pagamento se la continuità diventa necessaria.

## 1. Crea Supabase

1. Vai su <https://supabase.com/> e crea un account.
2. Crea un nuovo progetto personale, ad esempio `tsn-bari-shooting-team`.
3. Scegli una password robusta per il database e conservala in un password manager.
4. Quando il progetto è pronto, apri **Project Settings → API** (o **Connect**) e copia:
   - Project URL
   - anon/public key (può essere esposta nel browser perché le tabelle sono protette da RLS)
5. Non copiare mai la `service_role` key nel sito, in GitHub o in `config.js`.

## 2. Crea le tabelle e le regole di sicurezza

1. Nel progetto Supabase apri **SQL Editor → New query**.
2. Apri `schema.sql` da questo pacchetto, copia tutto il contenuto e incollalo nell'editor.
3. Premi **Run** e verifica che termini senza errori.
4. In **Authentication → Providers / Sign In** disabilita la registrazione pubblica (Allow new users to sign up), così gli account saranno invitati dal responsabile e non creati liberamente.

## 3. Crea il primo account tecnico

1. In Supabase apri **Authentication → Users → Add user → Create new user** oppure invita il tuo indirizzo email.
2. Usa un indirizzo email controllato da te e imposta una password robusta. Se Supabase richiede conferma email, completa la procedura.
3. In **Authentication → Users**, copia l'UUID del tuo account.
4. Torna in **SQL Editor** ed esegui, sostituendo l'UUID:

```sql
update public.profiles
set role = 'coach', display_name = 'Tecnico TSN Bari'
where id = 'INCOLLA-QUI-UUID-DEL-TUO-ACCOUNT';
```

Il trigger crea automaticamente il profilo base al momento della creazione dell'utente. Il primo account deve essere promosso a `coach` da SQL Editor: non esiste una registrazione pubblica che possa autoassegnarsi il ruolo di tecnico.

## 4. Configura l'app

Apri `config.js` e sostituisci i due valori segnaposto:

```js
window.TSN_CONFIG = {
  url: "https://IL-TUO-PROJECT-REF.supabase.co",
  anonKey: "LA-TUA-CHIAVE-ANON-PUBLIC"
};
```

La chiave anon/public è destinata al client. **Non usare la service_role key.** Le policy RLS in `schema.sql` sono essenziali: non pubblicare l'app se le tabelle non hanno RLS attiva.

## 5. Pubblica il codice su GitHub

1. Vai su <https://github.com/> e crea un account.
2. Crea un repository nuovo chiamato `tsn-bari-shooting-team`.
3. Imposta il repository come **Public** per renderlo open source.
4. Carica i file e le cartelle contenuti in questa directory (non caricare il file ZIP come unico file): `index.html`, `config.js`, `schema.sql`, `README.md`, `LICENSE`, `manifest.webmanifest`, `sw.js`, `icon.svg`.
5. Verifica che `index.html` sia nella radice del repository.
6. Per una licenza open source permissiva è incluso il file MIT `LICENSE`. Puoi cambiarla se il titolare del progetto preferisce un'altra licenza.

## 6. Pubblica su Cloudflare Pages

1. Vai su <https://dash.cloudflare.com/> e crea un account.
2. Apri **Workers & Pages → Create application → Pages → Connect to Git** (la dicitura può variare).
3. Collega GitHub e seleziona `tsn-bari-shooting-team`.
4. Configura:
   - Production branch: `main`
   - Framework preset: `None` / `No framework`
   - Build command: `exit 0` (oppure nessun comando se la dashboard lo consente)
   - Build output directory: `/` oppure `.` secondo il formato richiesto dalla dashboard
5. Avvia il deploy. Cloudflare assegnerà un indirizzo `https://NOME-PROGETTO.pages.dev`.
6. Ogni modifica inviata al branch `main` di GitHub avvierà un nuovo deploy.

Segui la guida ufficiale: <https://developers.cloudflare.com/pages/framework-guides/deploy-anything/>.

## 7. Configura gli account dei ragazzi e dei genitori

Per ogni persona:

1. Il tecnico apre Supabase → Authentication → Users → **Invite user**.
2. Inserisce l'indirizzo email del genitore/tutore o l'indirizzo approvato per l'account dell'atleta. Per i minori, preferisci la gestione tramite genitore/tutore e rispetta le procedure dell'associazione.
3. Il trigger crea un profilo con ruolo `athlete` predefinito.
4. Per un account genitore, dopo aver copiato l'UUID dell'utente, il tecnico esegue:

```sql
update public.profiles set role = 'parent', display_name = 'Nome Genitore'
where id = 'UUID-ACCOUNT-GENITORE';
```

5. Per aggiornare il nome e la specialità dell'atleta, il tecnico può usare l'area **Gestione squadra** nell'app. I collegamenti genitore-atleta si creano dalla stessa area.
6. Se l'account genitore non compare nel menu, ricarica l'app dopo aver completato il suo invito e il primo accesso.

## 8. Test obbligatori prima dell'uso reale

Crea almeno tre account di prova (tecnico, atleta, genitore) e verifica:

- Il tecnico pubblica una sfida e l'atleta la vede dopo il refresh.
- L'atleta invia il completamento; solo il tecnico può approvarlo.
- Gli XP vengono aggiunti una sola volta all'approvazione.
- L'atleta vede solo i propri progressi e achievement.
- Il genitore vede solo i dati dell'atleta collegato.
- Le note riservate sono visibili solo al tecnico.
- Un atleta non può pubblicare avvisi, modificare ruoli o assegnare XP.
- Un genitore non può vedere i dati di altri atleti.

Non inserire i dati reali dei minori finché questi test non sono superati. Chiedi al responsabile della sezione/associazione di verificare informativa privacy, base giuridica, autorizzazioni dei genitori, tempi di conservazione e trattamento delle immagini. Il repository è pubblico, ma **il database e i dati degli utenti non lo sono**.

## Funzioni attualmente incluse

- Login e recupero password tramite Supabase Auth.
- Ruoli `coach`, `athlete`, `parent`.
- Profilo atleta con specialità.
- Sfide pubblicate dal tecnico e invio completamento da parte dell'atleta.
- Approvazione/rifiuto del tecnico con attribuzione transazionale degli XP.
- Achievement individuali e registro XP.
- Calendario degli allenamenti.
- Bacheca moderata, pubblicabile dal tecnico.
- Note private del tecnico.
- Collegamento genitore-atleta.
- PWA installabile; la consultazione e le modifiche richiedono connessione internet.

## Limiti noti della prima release

- La creazione/invito degli account si esegue dal pannello Supabase, non dall'app.
- Le notifiche push non sono incluse.
- La bacheca non è una chat: le pubblicazioni sono solo del tecnico per scelta di sicurezza.
- La risposta RSVP agli allenamenti e il caricamento di foto/video non sono inclusi.
- La pagina progressi mostra i dati XP e i riconoscimenti registrati; non raccoglie automaticamente punteggi tecnici da bersaglio elettronico.
- Per continuità operativa servono backup periodici: il piano gratuito non include backup automatici giornalieri.

## Sicurezza e segreti

- Non condividere password, token o chiavi `service_role`.
- La chiave anon/public in `config.js` è pubblica per definizione: la sicurezza dipende da RLS e dalle policy SQL.
- Non caricare nomi completi, date di nascita, fotografie o risultati personali nel repository GitHub.
- Non usare account condivisi tra più ragazzi.
- Revoca gli account non più necessari dal pannello Supabase.
