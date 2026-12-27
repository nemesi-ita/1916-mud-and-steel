# Obiettivo

Rendi **1916** (Godot 4.8, cartella `godot/`) ultra realistico: una schermata presa durante il gioco deve poter passare, a prima vista, per una fotografia a colori del fronte.

Luce, cielo, fumo, fango ed effetti sono già stati rifatti (vedi `_confronto/PIANO.md`). Ciò che oggi tradisce il computer sono soprattutto **i modelli e i materiali visti da vicino**. Il lavoro è lì: volti, divise, mani, trincee. Non ricominciare dalle luci e non aggiungere effetti per coprire modelli poveri.

# Cosa non deve cambiare

- **Gore:** ferite, smembramenti, sangue, agonia, corpi a terra. Stessa quantità e stessi eventi; possono solo diventare più credibili.
- **Gioco:** danni, IA, armi, tempi, artiglieria, comandante, medici, meteo, comandi, menu, testi, suoni.
- **Forme che contano per il gioco:** collisioni, coperture, ingombri, altezza dei parapetti, linee di mira.
- **Visibilità dei nemici:** misurala con `run:vista` prima e dopo.
- **Numeri di gioco in `QS`** (`src/main.gd`): `att`, `def`, `dead`, `rag`, `deb` e `i`.

# I difetti da eliminare

Vengono dalle foto del 25 e 26 dicembre. Rifai le foto e verifica che ci siano ancora, poi correggi l'ordine se serve.

1. **Volti di cera.** Sopracciglia e baffi sembrano incollati e virano al grigio-blu, gli occhi sono spenti, lo sporco è a macchie sfumate, manca il passaggio fra pelle e capelli.
2. **Divise come tubi lisci.** Niente pieghe vere, cuciture, bottoni, tasche con spessore, orli. In prima persona la manica è un cilindro. Il fango su gambe e stivali è una sfumatura scura che cancella la forma.
3. **Mani lisce.** Nocche, unghie, tendini e pieghe quasi assenti, eppure sono sempre sullo schermo.
4. **Trincee fatte di pannelli.** Assi e lamiere sono lastre piatte con lo spigolo vivo; la lamiera ondulata non ha onde; le pareti di terra hanno la trama stirata; alcuni sacchi sporgono nel vuoto invece di pesare su quelli sotto.
5. **Terreno a ritagli.** Confine netto fra erba, gesso e cratere; chiazze di neve dal bordo ritagliato; orme nere uguali fra loro; fondo dell'erba arancione e uniforme.
6. **Lontananza da plastico.** Alberi a grumi, campo color sabbia senza dettagli, linea dell'orizzonte tagliata.
7. **Fumo a palle.** Nella colonna dell'esplosione si riconoscono le singole sfere, di un solo beige.
8. **Tronchi** troppo lisci e simili fra loro.
9. **Sangue a terra** di un rosso uniforme, steso sopra l'erba invece che dentro.
10. **Fango di Douaumont**: riflessi a puntini che sfarfallano e trincee così scure che i materiali spariscono.

# Come spendere le risorse

Ryzen 7, 32 GB di RAM, Radeon RX 580 da 8 GB. Le ultime misure dicono due cose:

- **Il tempo della scheda video è quasi finito:** in `massima` 21-26 ms per fotogramma, 32-47 fps.
- **La memoria video è quasi tutta libera:** circa 1,3 GB su 8.

Quindi il realismo va **cotto nelle texture e nella geometria**, non calcolato negli shader. Pieghe, cuciture, pori, usura e occlusione si modellano ad alta definizione e si trasferiscono in mappe normali, di rugosità e di occlusione. Dove una mappa può sostituire rumore calcolato in tempo reale, sostituiscilo: si vede meglio e costa meno.

Obiettivi di fluidità, a 1920×1080, rispetto alle misure che farai all'inizio:

- `bassa`, `media`, `alta`, `massima`: non più del 5% di fps in meno.
- `cinema`: tutta la qualità che riesci a ottenere, almeno 20 fps.
- Memoria video: al massimo 4 GB in `alta`, 6 GB in `cinema`. Texture più piccole per `bassa` e `media`.

# Skill

Stanno in `.claude/skills`. Carica solo quelle della fase in corso. Prima di iniziare controlla quali ci sono: `aaa-realism-persistence` e quelle che iniziano con `blender-` potrebbero non essere installate. Se mancano, dimmelo nel primo messaggio, non scaricarle da solo e lavora con le altre: il metodo essenziale è già scritto in questo documento.

| Quando | Skill |
|---|---|
| Sempre, come metodo di lavoro | `aaa-realism-persistence` |
| Per capire perché un'immagine sembra finta | `blender-hyperrealism` |
| Prima di ogni lavoro in Blender | `blender-core` |
| Divise e pieghe | `blender-clothing`, `blender-simulation`, `blender-sculpting` |
| Volti, mani, capelli, baffi | `blender-sculpting`, `blender-hair-grooming` |
| Assi, lamiere, sacchi, tronchi | `blender-hardsurface-modeling`, `blender-sculpting`, `blender-pbr-materials` |
| Trasferire il dettaglio nelle mappe | `blender-retopology-uv`, `blender-texture-baking` |
| Portare i modelli nel gioco | `blender-game-optimization`, `blender-export-pipelines`, `blender-asset-qa`, `assets-pipeline` |
| Terreno, fumo, erba, sangue | `shader-basics`, `3d-essentials`, `particles-vfx`, `godot-vegetation-shaders` |
| Fluidità, dopo ogni fase | `godot-render-performance`, `godot-optimization` |

Le skill danno regole generali. Se contraddicono il codice del progetto, `PIANO.md` o la documentazione di Godot 4.8, valgono questi. Quando `blender-hyperrealism` parla di resa in Blender, prendi i criteri per giudicare e i materiali, non i parametri del motore. Se una skill parla di armi, volti o oggetti di altri giochi, ignora gli esempi.

# Regole tecniche del progetto

- Leggi `_confronto/PIANO.md` per intero: contiene prove già scartate (SDFGI, sfocatura di movimento, supercampionamento) e lezioni già pagate. Non ripeterle.
- **Soldati:** i file di partenza delle animazioni mancano. Scheletro (22 ossa in `res/soldier.json`), nomi, posa di riposo e animazioni restano identici. Puoi cambiare mesh e texture, non lo scheletro.
- **Ferite e smembramenti dipendono dai dati nascosti nelle mesh:** `CUSTOM0`, `CUSTOM1`, `COLOR` e i pesi delle ossa. Ogni mesh nuova deve averli tutti, con lo stesso significato. Le teste hanno anche forme miste che il gioco usa per volti, urlo e occhi: conserva numero e ordine. Studia `tools/godot/soldiers.mjs`, `tools/godot/teste.mjs`, `godot/tools/bake.gd` e `bake_teste.gd` prima di modellare.
- **Terreno:** l'altezza nasce in `vertex()` da una mappa che cambia con i crateri. Lo spostamento solo visivo resta entro 3 cm.
- **Sonde dei riflessi:** oltre 20 visibili Godot 4.8 si chiude. Rispetta `_near_probes`.
- **Shader:** dopo ogni modifica lancia `tools/godot/scalda.sh` e lascialo finire.
- **Prove:** usa gli script già pronti (`rapide.sh`, `foto.sh`, `misura.sh`, `alterna.sh`, `partite.sh`, `errori.sh`), che lavorano su una copia nascosta in `build/prove`. Il gioco nasce da codice: il server MCP di Godot può servire per la documentazione, non per modificare scene.

# Blender

Serve Blender 5.2 o 5.3, usato senza finestra. Cercalo in `C:/Program Files/Blender Foundation` oppure, se c'è la skill `blender-core`, con il suo `scripts/run_in_blender.py --which`. Se non c'è, chiedimi una sola volta il permesso di scaricare la versione portatile da blender.org in `tools/blender/` (esclusa da git), poi prosegui. Se dico di no, usa gli strumenti Node e Python del progetto e dimmi quali risultati ne risentono.

Tieni i file di lavoro in `assets/blender/` e scrivi uno script per ogni modello, così si può rigenerare.

# Riferimenti

- Per ogni fase raccogli in `_confronto/riferimenti/` almeno 5 fotografie vere: divise e trincee della Grande Guerra per le forme, autocromie dell'epoca per i colori, foto moderne di lana, fango, legno marcio, lamiera e pelle per i materiali. Usa archivi pubblici o con licenza libera e annota la pagina.
- Servono solo per guardare e misurare: non entrano nel gioco e non copiare volti di persone reali.
- Lavora con la foto accanto, mai a memoria.
- Nel gioco entrano solo materiali CC0 (Poly Haven, ambientCG, MakeHuman) o creati da te. Per CC BY chiedi prima. Niente materiale estratto da altri giochi. Aggiorna `godot/CREDITI.md`.

# Fasi

**0. Sicurezza e punto di partenza**
- Controlla che nessun'altra sessione stia modificando il progetto; se succede, fermati e dimmelo.
- Ci sono modifiche non ancora salvate in git. Prima di toccare qualsiasi cosa fai uno zip completo in `_backup/`, verificalo, e crea un'etichetta git con lo stato attuale, come le precedenti. Aggiorna `_backup/LEGGIMI.txt`. Non inviare nulla al repository remoto.
- Rifai foto e misure in `_confronto/70_prima/`: i quattro fronti, più primi piani di volto, busto, mani con l'arma, assi, lamiera, sacchi, bordo di un cratere, corpo a terra. Aggiungi le inquadrature che mancano al banco di prova.

**1. Il campione**
- Porta al massimo realismo **un solo angolo**: la trincea britannica della Somme, con un soldato a due metri, le mani con l'arma e un tratto di parete con assi, lamiera, sacchi e terra.
- Serve a trovare il metodo giusto e a misurarne il costo prima di estenderlo.
- Poi **fermati e mostrami** prima, dopo, foto di riferimento e fps. Continua solo dopo il mio sì.

**2. Soldati**
- Divise: modello ad alta definizione con pieghe simulate su più pose, cuciture, bottoni, tasche, cinghie che premono sulla stoffa; mappe trasferite sulla mesh di gioco. Le quattro divise restano riconoscibili e fedeli al 1916.
- Volti: pelle con pori, vene e rossori, occhi umidi con palpebre che fanno ombra, barba di giorni, sopracciglia e baffi con ciocche e radice, sporco nelle rughe. Più varietà fra gli uomini.
- Fango a strati: crosta secca, schizzi, bagnato, senza nascondere la forma sotto.
- Prova ogni mesh in tutte le animazioni, da ferito, smembrato, in fiamme e a terra.

**3. Mani e armi in prima persona**
- Mani con nocche, unghie sporche, tendini e pieghe che seguono la presa. Manica con pieghe, polsino e spessore. Armi con usura dove si toccano davvero.

**4. Trincee e oggetti**
- Assi con spessore, venature, chiodi, spacchi e bordi rotti. Lamiera con onde vere. Sacchi schiacciati uno sull'altro e sempre appoggiati. Pareti di terra senza trama stirata, con radici, sassi e segni di vanga. Almeno quattro varianti per pezzo.
- Tronchi con corteccia, spaccature e bruciature diverse.

**5. Terreno e lontananza**
- Passaggi irregolari e in rilievo fra erba, gesso, neve e fango; orme di profondità diversa; steli secchi, sassi e detriti sul confine.
- Alberi lontani con sagoma credibile, campi con siepi, solchi e crateri, orizzonte che si perde nella foschia.
- Riflessi del fango stabili quando la camera si muove.

**6. Fumo, esplosioni e sangue**
- Colonna di terra unica e frastagliata, con parti scure, zolle e polvere chiara: nessuna sfera riconoscibile. Copertura visiva uguale a quella attuale (`opacita.mjs`).
- Sangue che bagna steli e terra, più scuro dove si raccoglie e secco ai bordi.

**7. Insieme**
- Solo adesso ritocca esposizione e colore, per far emergere i materiali nelle zone scure. Controlla tutti i fronti, le qualità e il meteo.

# Come giudicare

Per ogni inquadratura ripeti questo ciclo:

1. Guarda la foto del gioco a dimensione piena e poi ingrandita, accanto al riferimento.
2. Scrivi **la cosa che più tradisce il computer** e la sua causa probabile: forma, materiale, luce, contatto o scala.
3. Correggi quella, una sola per volta, e rifai la stessa foto.
4. Tieni la modifica solo se il confronto è chiaramente migliore. Se dopo due tentativi non lo è, cambia metodo invece di regolare numeri.
5. Verifica in movimento: niente sfarfallii, scie o salti fra i livelli di dettaglio.

Alla fine di ogni fase fai giudicare le immagini a un agente separato, che veda solo le foto e i riferimenti e non sappia cosa hai cambiato. Chiedigli di elencare che cosa sembra finto. La fase è chiusa quando i difetti di quella fase non compaiono più fra i primi tre.

Poi, sempre: `errori.sh` senza errori, `partite.sh` fino in fondo su tutti i fronti, `misura.sh` entro gli obiettivi, prove di gore (`shootgal`, `boomg`), un'etichetta git e poche righe in `PIANO.md`.

# Autonomia

Dopo il mio sì al campione procedi da solo da una fase all'altra. Fermati solo se devi violare un vincolo, se serve una licenza diversa da CC0 o se una strada fallisce tre volte. Non dichiarare risolto un difetto che non hai ricontrollato in una foto nuova.

# Consegna

- Pagina `_confronto/ultrarealismo.html` con prima, dopo e riferimento affiancati.
- Tabella di fps e memoria video, prima e dopo, per fronte e qualità.
- Che cosa sembra ancora finto, in ordine, e che cosa servirebbe per risolverlo.
- Come tornare alla versione di partenza.

Comincia dalla Fase 0, poi fai il campione e fermati.
