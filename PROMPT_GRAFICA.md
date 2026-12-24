# Obiettivo

Porta la grafica di **1916** (Godot 4.8, Forward+, cartella `godot/`) il più vicino possibile a un Battlefield moderno. Il riferimento è Battlefield 1: luce naturale e contrastata, aria piena di polvere e fumo, fango bagnato credibile, esplosioni pesanti. È un riferimento di qualità, non materiale da copiare: niente risorse, loghi o interfacce di Battlefield.

Il gioco deve restare lo stesso: cambia come si vede, non come si gioca.

# Cosa non deve cambiare

- **Gore:** ferite, smembramenti, sangue, pozze, agonia, corpi a terra. Puoi renderli più realistici nei materiali, mai ridurli, censurarli o renderli meno frequenti.
- **Logica:** danni, IA, armi, tempi, rinculo, artiglieria, gas, medici, crolli, crateri, obiettivi, comandi, menu, testi, suoni.
- **Leggibilità:** un nemico visibile oggi a una certa distanza deve restare visibile, e uno nascosto deve restare nascosto. Non cambiare la visibilità dei quattro fronti (a Douaumont circa 100 m) né la copertura data da fumo e gas.
- **Identità dei fronti:** Somme all'alba, Somme al tramonto, Caures con la neve, Douaumont con nebbia e pioggia. I colori di base stanno in `sc.look` e `sc.ground` dentro `data/*.world`.
- **Collisioni:** terreno, trincee e bunker mantengono forma e fisica. Lo spostamento solo visivo del suolo resta entro 3 cm.
- **Qualità "bassa" e "media":** devono restare veloci come ora.

Se un miglioramento richiede di toccare uno di questi punti, non farlo: scrivilo nel resoconto finale.

# Com'è fatto il progetto (verifica prima di fidarti)

- Quasi tutto nasce da codice: `main.tscn` contiene solo `src/main.gd`. Non cercare scene da modificare nell'editor.
- `src/env.gd`: cielo, sole, AgX, SSAO, SSIL, SSR, glow, nebbia volumetrica. `src/fx.gd`: particelle, decal, luci brevi. `src/world.gd`: terreno, erba, zolle, oggetti, crolli. `src/sbody.gd` e `shaders/soldier.gdshader`: soldati e ferite. `shaders/screen.gdshader`: passaggio finale. `src/arms.gd` e `shaders/gun.gdshader`: aspetto delle armi, lavoro recente.
- Le qualità sono in `QS`, in `src/main.gd`. Ci sono tre trappole:
  - `att`, `def`, `dead`, `rag` e il numero di medici (`nmed()` in `fer.gd`, che usa `qi`) cambiano il gioco, non la grafica. Non toccarli.
  - `env.gd` legge array di 4 elementi con `[q]`: un quinto livello li manda fuori indice.
  - Il menu crea i pulsanti da `QS`.
- Il terreno prende l'altezza da una texture dentro `vertex()`, e i crateri la modificano durante la partita. Lightmap e VoxelGI vedrebbero una mesh piatta, quindi non usarle per il terreno.
- `godot/dev/test.tscn` è il banco di prova: posiziona la camera, scatta foto, misura gli fps, simula una partita. Se manca, recuperalo da `_backup/WWI_codice_2026-12-24_1910.zip`.

# Skill da usare

Sono in `.claude/skills`. Carica quella giusta all'inizio di ogni fase, non tutte insieme.

| Fase | Skill |
|---|---|
| Luce, cielo, nebbia | `godot-lighting-environment`, `3d-essentials` |
| Esplosioni, fumo, fuoco | `particles-vfx`, `shader-basics` |
| Terreno, acqua, materiali | `shader-basics`, `3d-essentials`, `assets-pipeline` |
| Erba e alberi | `godot-vegetation-shaders` |
| Camera, antialiasing, finale | `godot-lights-camera-post`, `rendering-pipeline` |
| Prestazioni, dopo ogni fase | `godot-render-performance`, `godot-optimization`, `godot-ai-code-perf` |

Le skill sono generiche e in parte scritte per versioni precedenti. Se contraddicono il codice del progetto o la documentazione di Godot 4.8, valgono questi ultimi. Molte loro indicazioni di base, come AgX e SSAO, qui ci sono già: non riapplicare i loro preset sopra valori già curati.

# Fase 0: sicurezza e punto di partenza

1. Controlla che nessun'altra sessione stia modificando il progetto (guarda le date dei file). Se succede, fermati e dimmelo.
2. Crea un nuovo backup completo in `_backup/`, con data e ora nel nome, escludendo `_backup`, `node_modules` e `godot/.godot`. Verifica che lo zip si apra e che il numero di file coincida. Non toccare i backup già presenti.
3. Se non c'è un repository git, crealo in locale, senza remoto, con `.gitignore` per `_backup/`, `_confronto/`, `node_modules/` e `godot/.godot/`. Fai un commit iniziale, poi uno per ogni fase riuscita.
4. Trova l'eseguibile di Godot 4.8 (il percorso è in `Gioca 1916.bat`; preferisci la versione `_console` se c'è). Leggi `dev/test.gd` e lancia il banco così:
   `<godot> --path godot res://dev/test.tscn -- <cartella assoluta>/ win:1920,1080 q:alta go:somme_uk w:5 shot:nome fps:300`
5. Scegli almeno 12 inquadrature ripetibili: per ogni fronte una veduta larga, una in trincea e una con soldati vicini; poi esplosione (`boomg`), ferite (`shootgal`), volti (`parade`, `face`), interno di un ricovero, acqua, arma in mano. Salvale in `_confronto/00_prima/`.
6. Misura fps medio, peggior 5% e tempo GPU per ogni fronte e per ogni qualità, con vsync spento. Annota anche l'esito di una partita simulata (`bot`) per fronte.
7. **Guarda le immagini** e scrivi in `_confronto/PIANO.md` i 10 difetti che più le separano da Battlefield 1, in ordine di impatto visivo. Usa quell'ordine per decidere dove spendere più tempo nelle fasi seguenti.

# Fasi di lavoro

Le voci sono punti di partenza ricavati dal codice. Se le immagini dicono altro, seguile.

**1. Luce e atmosfera**
- Attiva e valuta le novità di 4.8: ombre di contatto per la luce direzionale e occlusione ambientale multi-rimbalzo, che nei progetti già esistenti va accesa a mano. Cerca i nomi esatti nella documentazione 4.8.
- `fogH` è nei dati dei fronti ma la versione Godot non lo usa: prova una foschia bassa che ristagna in buche e trincee, senza ridurre la visibilità.
- Interni bui e uscita all'aperto credibili, con un adattamento dell'esposizione lieve e limitato.
- Cieli a risoluzione più alta da Poly Haven (ora sono 2048×1024), con il sole allineato alla luce. Una correzione colore per fronte.
- Prova SDFGI solo per il livello più alto: controlla che veda il terreno deformato dallo shader e i crateri nuovi. Se sbaglia o costa troppo, scartalo.

**2. Esplosioni, fumo, fuoco, impatti** (di solito il salto più visibile)
- `smoke.png` e `flame.png` sono atlanti 4×4 da 1024 e ogni particella tiene un solo fotogramma fisso. Passa a sequenze animate con sfumatura tra i fotogrammi, più dettagliate, illuminate dal sole e dalle esplosioni.
- Esplosione a strati: lampo, fiamma breve, colonna di terra, zolle, anello di polvere, fumo che resta. Diversa per calibro e per suolo (gesso, fango, neve, acqua).
- Vampate varie, fumo dalla canna, polvere sollevata dai colpi, traccianti e razzi con `Trail3D` se conviene.
- Il fumo scenico non deve coprire la vista più a lungo di ora.

**3. Terreno, fango, acqua**
- Vicino alla camera: più rilievo (parallasse o maglia più fitta), fusione tra materiali basata sull'altezza, orme e fango lucido, bordi dei crateri con terra smossa.
- Ripetizione delle texture invisibile a media distanza. Il terreno lontano (`_far()`) usa un solo materiale semplice: rendilo coerente con quello vicino, senza stacco.
- Acqua torbida con riflessi, bordo bagnato, sangue diluito come ora.

**4. Trincee, oggetti, vegetazione**
- Legno, sacchi, lamiera, filo spinato: bordi consumati, umidità, fango che sale dal basso, niente oggetti che sembrano appoggiati.
- L'erba ora è a tinta unita, senza texture: ciuffi più vari, steli curvi, luce in trasparenza, vento coerente. Tronchi e rami spezzati più ricchi.

**5. Soldati, armi, gore**
- Pelle, occhi, lana, cuoio e metallo più credibili da vicino. Passaggi di LOD invisibili.
- Arma in prima persona: è ciò che si vede sempre, quindi merita il dettaglio più alto. Parti da `arms.gd` e `gun.gdshader`, non rifarli da zero.
- Sangue: fresco e lucido, poi scuro e opaco; assorbito da stoffa e fango; carne umida con dettaglio fine. Stessa quantità, stesse ferite, stessi eventi.

**6. Camera e immagine finale**
- Antialiasing pulito su filo spinato, erba ed elmetti, senza scie sui soldati in corsa.
- Mira: sfocatura leggera solo sull'arma vicina. Grana, aberrazione e vignettatura restano discrete.
- Eventuale sfocatura di movimento: lieve e disattivabile dal menu.

# Qualità e prestazioni

La mia macchina: Ryzen 7, 32 GB di RAM, Radeon RX 580. Niente ray tracing hardware.

- `alta` è la qualità predefinita. Non deve perdere più del 10% di fps rispetto alla misura iniziale; se ora è sopra i 60, resta sopra i 60.
- `massima` può costare di più, ma resta giocabile: almeno 45 fps di media a 1920×1080, o la misura iniziale se era più bassa.
- Aggiungi `cinema`, il livello con la grafica migliore possibile e senza obiettivo di fps. Copia da `massima` tutti i valori che influenzano il gioco e sistema gli array indicizzati.
- Per ogni effetto misura il costo da solo. Se costa molto e si nota poco, spostalo a un livello più alto o toglilo.
- Tieni d'occhio la memoria video: controlla quanta ne ha la scheda e lascia margine. Valuta lo streaming delle texture di 4.8, che è sperimentale.
- Niente scatti alla prima esplosione: precarica shader e particelle in `warm()`.

# Materiali esterni

Puoi scaricare texture, cieli e modelli **CC0**, soprattutto da Poly Haven e ambientCG. Per materiale CC BY chiedimi prima. Niente file estratti da giochi commerciali e niente siti che richiedono un accesso. Registra ogni file in `godot/CREDITI.md` con autore, licenza e pagina. Se una risorsa manca, creala con uno script in `tools/godot/`.

# Metodo per ogni fase

1. Carica le skill della fase e leggi il codice coinvolto.
2. Fai modifiche piccole, nello stile del progetto (commenti in italiano).
3. Lancia il gioco e controlla che non ci siano errori di script o di shader.
4. Rifai le stesse inquadrature in `_confronto/NN_fase/`, **guardale accanto a quelle iniziali** e giudica con severità. Se non è chiaramente meglio, correggi o annulla.
5. Controlla tutti e quattro i fronti, non solo quello su cui hai lavorato.
6. Misura gli fps e lancia `bot`: la partita deve arrivare in fondo senza errori e con un andamento simile a prima.
7. Verifica il gore con `shootgal` e `boomg`.
8. Fai il commit e scrivi due righe in `_confronto/PIANO.md`.

Procedi da solo da una fase all'altra. Fermati solo se devi violare un vincolo, se serve una licenza diversa da CC0 o se un controllo fallisce tre volte di fila. Non dichiarare riuscita una cosa che non hai visto in un'immagine o misurato.

# Fine del lavoro

Il lavoro è finito quando le sei fasi sono fatte o scartate con un motivo, i quattro fronti si giocano senza errori e gli obiettivi di fps sono rispettati. Consegnami:

- `_confronto/index.html` con le immagini prima e dopo, affiancate;
- una tabella degli fps prima e dopo, per fronte e qualità;
- cosa è cambiato, cosa hai scartato e perché;
- cosa separa ancora il gioco da Battlefield e che cosa servirebbe per arrivarci;
- come tornare alla versione di partenza.

Comincia dalla Fase 0.
