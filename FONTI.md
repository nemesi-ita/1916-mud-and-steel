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

## Batterie, periscopi e proietti (26 dicembre 2026)

- **Obice inglese da 6 pollici 26 cwt**: 10 serventi, 45,4 kg il proietto, da 0 a 45 gradi, 2 colpi al minuto. [Wikipedia](https://en.wikipedia.org/wiki/BL_6-inch_26_cwt_howitzer); ruoli numerati dei serventi: [British Artillery](https://britishartillery.co.uk/6inchsheet.htm)
- **155 C Schneider**: 43 kg, da 0 a 42 gradi, 3 colpi al minuto, freno sotto la canna. [Wikipedia](https://en.wikipedia.org/wiki/Canon_de_155_C_mod%C3%A8le_1917_Schneider). Il numero dei serventi non è riportato: nel gioco sono 8, **per ipotesi**.
- **15 cm sFH 13**: 42 kg, da -4 a 45 gradi, 7 cariche, 3 colpi al minuto. [Wikipedia](https://en.wikipedia.org/wiki/15_cm_sFH_13). Anche qui 8 serventi **per ipotesi**.
- **Pezzi da campagna**: 75 Mle 1897, 6 serventi ([Wikipedia](https://en.wikipedia.org/wiki/Canon_de_75_mod%C3%A8le_1897)); 18 libbre, 6 al pezzo ([Wikipedia](https://en.wikipedia.org/wiki/Ordnance_QF_18-pounder)); 7,7 cm FK 96 n.A., 5 ([Wikipedia](https://en.wikipedia.org/wiki/7.7_cm_FK_96_n.A.)).
- **Puntamento indiretto**: cannocchiale panoramico sui paletti per la direzione, livella e clinometro per l'alzo, tavole di tiro. [Western Front Association](https://www.westernfrontassociation.com/world-war-i-articles/2008/september/the-control-of-british-artillery-fire-on-the-western-front-in-the-great-war/)
- **Proietti visibili in volo**: raro ma testimoniato per gli obici. [Imperial War Museum](https://www.iwm.org.uk/podcasts/voices-of-the-first-world-war/ep-32-gunners). La scia di fumo della spoletta a tempo, che brucia polvere durante il volo, **non** ha trovato conferma in queste fonti: è una deduzione da come funzionava.
- **Adattamenti**: la batteria è calcolata a 3.200 metri ma nel paesaggio sta a circa 900; il caricamento degli obici dura 11-13 secondi invece dei 20-30 reali; velocità iniziali scelte perché alzo e durata tornino a quella distanza, senza resistenza dell'aria.

## Volti, meteo e mischia (26 dicembre 2026, notte)

- **Volti**: corpo, lineamenti e pelli di [MakeHuman](http://www.makehumancommunity.org/) (CC0), gia' presenti nel progetto. Forme, rughe, barba e baffi sono costruiti per il gioco: nessun viso e' quello di una persona reale. Non sono stati aggiunti modelli CC BY.
- **Suoni**: passi su terra e neve e tuono sono sintetizzati (`tools/godot/passi.py`).
- **Tempo che cambia**: gli stati di partenza seguono i dati gia' usati per ogni fronte (mattina serena sulla Somme, neve a tratti a Caures, nebbia a Douaumont). I passaggi successivi, pioggia e temporali compresi, sono **verosimili ma inventati**.
- **Colpi di lama**: numero di coltellate e reazioni alle ferite sono scelte di gioco, non dati storici.
- **Pistola nella fondina, mano sola**: resa plausibile dell'epoca, non ricavata da un manuale.

## Granate difettose e trincee ricostruite (26 dicembre 2026)

- **Mills No. 5**: scoppi prematuri e una sicura mal progettata, che poteva sfilarsi con poco. [Wikipedia](https://en.wikipedia.org/wiki/Mills_bomb). Leve difettose e percussore modificato dal 1916: [Great War Forum](https://www.greatwarforum.org/topic/282085-prematures/), discussione di appassionati, non fonte ufficiale.
- **F1 francese**: allumatore a percussione modello 1915 con tubi di cartone, sostituiti dall'ottone nel 1916. [Wikipedia](https://en.wikipedia.org/wiki/F1_grenade_(France)). Che l'umido li facesse cilecca più spesso è una **deduzione**.
- **Granata tedesca a manico, modello 1915**: innesco a frizione tirato da una cordicella, miccia da 5,5 o 7 secondi. [Wikipedia](https://en.wikipedia.org/wiki/Stielhandgranate). Il cedimento con l'umido è documentato per la granata a disco dello stesso anno, non per questa.
- **Quantità**: nessuna fonte trovata riporta percentuali di guasto. Quelle del gioco (dall'8 all'11 per cento, più alte col terreno bagnato) sono **una stima**.
- **Granate ributtate**: rischio noto delle micce lunghe; quanto spesso succeda nel gioco è una scelta.
- **Spinta dei proiettili**: ridotta alla quantità di moto reale di una pallottola di fucile, circa 10 newton per secondo.
- **Trincee ricostruite**: il terreno è quello vero, i tracciati nuovi sono **inventati** (`node tools/godot/run.mjs tools/godot/world.mjs fronte 1` oppure `2`, un fronte alla volta).
- **Suoni dell'acqua**: sintetizzati (`tools/godot/sfx3.mjs`).

## Fazione opposta (27 dicembre 2026)

- **Thiepval, 1° luglio 1916**: la Schwaben Redoubt era difesa dalla 26ª Divisione di riserva; la 36ª Divisione la prese al mattino e la perse dopo il tramonto. [Wikipedia](https://en.wikipedia.org/wiki/Schwaben_Redoubt). Le fonti non concordano sui singoli reggimenti attorno al villaggio: nel gioco compare solo la divisione.
- **Bosco di Caures**: circa 1.200 uomini del 56° e 59° battaglione cacciatori, un centinaio sfuggito a morte o cattura, Driant ucciso il 22 febbraio. [Wikipedia](https://en.wikipedia.org/wiki/Battle_of_Bois_des_Caures), [Ministère des Armées](https://www.defense.gouv.fr/chemins-memoire/histoire-memoires/ressources-historiques/premiere-guerre-mondiale/combattre-combats/fronts-11).
- **Douaumont, 24 ottobre 1916**: assalto alle 11:40 nella nebbia, forte ripreso in poche ore. [Anciens du RICM](https://www.anciens-du-ricm.org/2020/2-actu/7-salonlecture/doc/2020.10.24-douaumont.pdf), [Herodote](https://www.herodote.net/histoire/evenement.php?jour=19160221). I reparti tedeschi sulla linea non sono stati trovati: il gioco scrive solo "Fanteria della 5ª Armata".
- **Dopo la difesa**: ripiegare di linea in linea e contrattaccare è una **scelta di gioco**, non il racconto di quelle giornate.
