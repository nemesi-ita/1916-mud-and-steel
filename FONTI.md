# 1916: note e fonti

## Come si gioca
Apri `1916.html` con Chrome, Edge o Firefox. È un file unico, funziona senza internet.

## I quattro assalti
| Fronte | Data e ora | Condizioni |
|---|---|---|
| Somme, britannici | 1° luglio 1916, 7:30, 36ª Divisione (Ulster), bosco di Thiepval | sole basso, terreno di gesso |
| Somme, tedeschi | 1° luglio 1916, sera, contrattacco alla Schwaben Redoubt | tramonto |
| Verdun, tedeschi | 21 febbraio 1916, tardo pomeriggio, Bois des Caures | neve, bosco distrutto |
| Verdun, francesi | 24 ottobre 1916, 11:40, Douaumont | nebbia, visibilità circa 100 m |

Consultate:
- [First day on the Somme](https://www.wikipedia.org/wiki/First_Day_of_the_Somme), [36th (Ulster) Division](https://en.wikipedia.org/wiki/36th_(Ulster)_Division), [Schwaben Redoubt](https://en.wikipedia.org/wiki/Schwaben_Redoubt)
- [La bataille du Bois des Caures](https://www.defense.gouv.fr/chemins-memoire/histoire-memoires/ressources-historiques/premiere-guerre-mondiale/combattre-combats/fronts-11) (Ministero della Difesa francese)
- [Fort Douaumont](https://en.wikipedia.org/wiki/Fort_Douaumont), [RICM, 24 ottobre 1916](https://www.anciens-du-ricm.org/2020/2-actu/7-salonlecture/doc/2020.10.24-douaumont.pdf)

Perdite, uniformi e dati delle armi vengono in parte da conoscenze generali, non ricontrollate una per una.

## Licenze d'uso rispetto alla storia
- I nomi dei soldati sono inventati.
- **Somme:** il rilievo è reale (la strada incassata di Thiepval è quella vera), ma i campi arati hanno cancellato buche e trincee. Quelle sono ricostruite: linea britannica sul margine del bosco, linea tedesca vicino all'attuale Ulster Tower. Distanza in gioco circa 250-280 m, contro i circa 400 yard (365 m) riportati dalle guide.
- **Bois des Caures:** la trincea francese segue quella ancora visibile nel LiDAR; la linea di partenza tedesca è in parte dedotta. Molte buche sono quelle vere, riportate a una profondità plausibile.
- **Douaumont:** pendici a sud-est del forte, buche vere; il tracciato delle due linee è ipotetico.
- Le tracce LiDAR mostrano il terreno di oggi: includono opere e strade successive al 1916.
- La trincea può cadere in pochi minuti; nella realtà gli assalti durarono ore o giorni.
- La granata a manico scaricata è di un modello generico, vicino ma non identico a quelle del 1916.

## Trincee, mitragliatrici, coltelli
- Ogni parte ha una prima linea a traverse e una linea di sostegno circa 25-27 m più indietro, unite da camminamenti a zig-zag, con sappe e ricoveri coperti. È lo schema tipico del 1916, non la pianta esatta dei luoghi: di reale ci sono solo i tratti indicati sopra.
- Alla distanza reale la linea di sostegno era spesso più arretrata.
- Cartelli: nomi verosimili, non verificati uno per uno.
- Mitragliatrici: Vickers e MG 08 con nastri da 250 colpi e raffreddamento ad acqua, Hotchkiss Mle 1914 con lastrine da 24. Cadenza circa 470 colpi al minuto. Surriscaldamento e tempi di ricarica sono semplificati.
- Coltelli: modelli generici ispirati a quelli da trincea dell'epoca, non copie di un esemplare preciso.

## Classi di soldato e lanciafiamme
- **Fanteria:** armi del 1916.
- **Assaltatore: armi fuori epoca**, inserite su richiesta e segnalate anche nel gioco. L'[MP 18](https://en.wikipedia.org/wiki/MP_18) arrivò al fronte nella seconda metà del 1918; il Winchester M1897 da trincea è legato all'esercito americano (1917-18, data da conoscenze generali). Nel gioco le può usare ogni esercito, cosa che non avvenne. I soldati guidati dal computer hanno solo armi del 1916.
- **Lanciafiamme:** quelli tedeschi portatili furono usati a Verdun nel 1916; portata di circa 20 metri e 20 secondi di getto, come riportato per il [Kleif](https://theodora.com/encyclopedia/f/flamethrowers.html). Gli inglesi ne ebbero di portatili in uso limitato da luglio 1916 ([Western Front Association](https://www.westernfrontassociation.com/world-war-i-articles/2008/may/liquid-fire-on-the-western-front/)). Il modello 3D è quello tedesco per tutti; il nome dell'apparecchio francese non è stato riverificato.
- L'incendio del serbatoio colpito è più frequente che nella realtà.

## Materiali
- Terreno: LiDAR HD, © IGN, [Licence Ouverte 2.0](https://geoservices.ign.fr/lidarhd).
- Corpi, volti, pelle, occhi, denti, tessuto della divisa e scarponi: [MakeHuman](https://static.makehumancommunity.org/assets/assetpacks/index.html), CC0 (scarponi di Margaret Toigo, baffi di Rehman Polanski).
- Texture, cieli, tronchi, ceppi, casse, lanterne e granata a manico: [Poly Haven](https://polyhaven.com), CC0.
- Elmetti, buffetterie, falde, colletti, mollettiere, fucili, mitragliatrici, trincee, esplosioni e suoni: creati per questo gioco.
- Motore: [three.js](https://threejs.org), MIT.

## Ricompilare
`npm install`, poi `node build.mjs` (sorgenti in `src/`). Per rigenerare soldati, texture e terreno: `node tools/make_soldiers.mjs`, `node tools/make_textures.mjs`, `node tools/make_terrain.mjs`.

## Artiglieria
Ogni batteria ha calibro, cadenza, dispersione e angolo di caduta propri. Chi difende apre il fuoco solo se un osservatore vivo vede l'attacco: prima un razzo rosso, poi lo sbarramento, oppure tre colpi di aggiustamento e il tiro d'efficacia. Se l'osservatore muore, la missione di solito si ferma. Le schegge colpiscono secondo distanza, area esposta e ripari. A Douaumont l'assalto segue una cortina mobile. I valori sono stime plausibili, non tavole di tiro.

## Versione Godot
La cartella `godot` contiene una copia del gioco rifatta per Godot 4.8, con gli stessi campi di battaglia, reparti, date e regole. Si avvia con `Gioca 1916.bat`, oppure si apre `godot/project.godot` nell'editor. Autori e licenze di modelli, suoni e animazioni sono in `godot/CREDITI.md`. Gli script che hanno preparato i materiali sono in `tools/godot`.

### Verdun, 24 ottobre: contrattacco e ripiegamento (solo versione Godot)
- I contrattacchi tedeschi attorno a Douaumont dopo la riconquista sono riferiti dai comunicati francesi riportati dalla [stampa dell'epoca](https://dynamic-rsnz.natlib.govt.nz/newspapers/DOM19161028.2.43.2) (27-28 ottobre 1916), che li danno per respinti. Non ho trovato conferma del giorno esatto di ciascuno.
- Nel gioco si possono anche perdere: ripiegare e ridifendere la trincea di partenza e' una scelta di gioco, non un fatto. Le tre linee tedesche ravvicinate sono ricostruite, non prese da una mappa.
- Nastro bianco nei varchi del proprio reticolato, taglio del filo, granate nei ricoveri, barricate di sacchi: pratiche comuni nella guerra di trincea (conoscenze generali, non verificate una per una).
- I nemici che si fanno saltare con la granata sono rari e inseriti su richiesta: non sono documentati qui come pratica abituale.
- I bunker di cemento con feritoia sono dalla parte tedesca; ai francesi del bosco di Caures ho dato ripari di tronchi.

### Ferite, medici e armi aggiunte (solo versione Godot)
- Il Chauchat fu adottato nel 1915 e distribuito regolarmente alla fanteria francese dal [giugno 1916](https://en.wikipedia.org/wiki/Chauchat); altre fonti spostano la diffusione vera all'[autunno](https://americanrifleman.org/content/this-old-gun-csrg-1915-chauchat).
- I Lewis assegnati ai battaglioni britannici nel luglio 1916 erano fra quattro e otto, secondo le fonti ([The Long, Long Trail](https://www.longlongtrail.co.uk/army/regiments-and-corps/machine-gun-corps-in-the-first-world-war/), [Great War Forum](https://www.greatwarforum.org/topic/307974-british-platoon-structure-in-mid-1916/)).
- Fino a cinque medici armati di pistola per ondata, ferite curate in pochi secondi e uomini rimessi subito in linea sono scelte di gioco. Nella realta' i feriti venivano sgomberati verso le retrovie.
- L'uccisione dei feriti nemici e il suicidio dei moribondi sono stati inseriti su richiesta: non ho cercato fonti sulla loro frequenza.
- Gli arti strappati da un singolo proiettile di fucile sono piu' frequenti che nella realta'.

### Attacchi con il gas (solo versione Godot)
- Verdun: l'impiego tedesco di granate al fosgene ("Croce verde") il 22-23 giugno 1916 verso Fleury e Souville e' [ben documentato](https://en.wikipedia.org/wiki/Battle_of_Verdun). Chi lo abbia usato per primo, e quando, e' discusso.
- Non ho trovato conferma di granate a gas nei giorni rappresentati nel gioco (21 febbraio e 24 ottobre 1916): li' il gas e' plausibile, non accertato.
- Somme, 1 luglio 1916: la storia ufficiale britannica parla di gas uscito da bombole nella terra di nessuno verso Thiepval prima dell'assalto, ma [altri lo contestano](https://www.greatwarforum.org/topic/247545-gas-at-thiepval-171916/) e datano le ultime bombole a fine giugno.
- Il fosgene era [incolore e sapeva di fieno appena tagliato](https://pmc.ncbi.nlm.nih.gov/articles/PMC5131841/); il cloro si riconosceva dalle nubi giallo-verdi e dall'odore pungente. Per questo nel gioco le granate a gas non lasciano quasi nulla da vedere: avvisano il tonfo sordo, l'odore, l'allarme e le maschere degli altri.
- Sulla Somme la nube e' una miscela di cloro e fosgene in parti uguali, la ["White Star"](https://en-academic.com/dic.nsf/enwiki/11525563). Le fonti lette non ne danno il colore: il giallo-verde pallido che sbiadisce e' dedotto dalla presenza del cloro.
- Tosse e morte in pochi secondi sono un'accelerazione di gioco.

### Com'e' fatta la trincea (solo versione Godot)
- Linea di fuoco spezzata da traverse, linea di sostegno dietro, camminamenti a zig-zag che le collegano: e' la pianta descritta dalle fonti generali sulla guerra di trincea ([Wikipedia](https://en.wikipedia.org/wiki/Trench_warfare), [Spartacus](https://spartacus-educational.com/FWWtrenchsystem.htm)).
- I camminamenti restano liberi: niente ostacoli, ripari o depositi in mezzo al passaggio.
- Munizioni e bombe stanno in nicchie aperte sulla parete di fondo, vicino agli sbocchi dei camminamenti, con sopra una copertura di travi. Le fonti d'epoca che ho potuto leggere non danno misure di queste nicchie: forma e dimensioni sono una ricostruzione.
- Brande, cucina e posto di medicazione sono in ricoveri interrati, con una scala che scende dal corridoio. I ricoveri tedeschi scendono piu' in basso di quelli francesi e inglesi, come riportato per la [Somme](https://www.historyskills.com/classroom/year-9/german-trenches/) (fino a una decina di metri nei casi estremi, qui molto meno).
- Nel gioco la scala e' corta e la camera e' subito sotto: un ricovero vero a venti o trenta gradini renderebbe il gioco scomodo.
- Le trincee cominciano intatte: i tratti franati, le assi spezzate e i sacchi sventrati compaiono solo dove cadono le granate.
- Il tasto che evidenzia le due trincee (Tab) e' un aiuto di gioco: in trincea nessuno sapeva dove fosse la linea nemica guardandola attraverso la terra.

## Carri e cannoni (solo versione Godot)
- Mark I: equipaggio di otto, corazza da 6 a 12 mm, versione "maschio" con due pezzi da 6 libbre, esordio il 15 settembre 1916 con 49 carri assegnati e circa 25 partiti: [Tank Museum](https://tankmuseum.org/tanks-of-the-world/mark-i/), [Imperial War Museums](https://www.iwm.org.uk/history/how-britain-invented-the-tank-in-the-first-world-war), [Wikipedia](https://en.wikipedia.org/wiki/British_heavy_tanks_of_World_War_I). Le fonti non concordano sul modello delle mitragliatrici: nel gioco si chiamano solo "mitragliatrice".
- Schneider CA1: 6,32 per 2,05 m, un 75 corto e due Hotchkiss, equipaggio di sei, esordio a Berry-au-Bac il 16 aprile 1917: [Wikipedia](https://en.wikipedia.org/wiki/Schneider_CA1), [Tank Museum](https://tankmuseum.org/french-first-world-war-tanks/).
- A7V: 7,34 per 3,1 per 3,3 m, un 57 mm Maxim-Nordenfelt e sei mitragliatrici, almeno 18 uomini, esordio il 21 marzo 1918: [Wikipedia](https://en.wikipedia.org/wiki/A7V), [Tank Museum](https://tankmuseum.org/action-debut-of-the-a7v-tank/).
- 3,7 cm TAK 1918, primo cannone anticarro tedesco (agosto 1918): [Wikipedia](https://en.wikipedia.org/wiki/3.7_cm_TAK_1918).
- Le forme dei carri e dei pezzi sono semplificate; profili, posizione delle armi e mimetica sono ricostruzioni.
