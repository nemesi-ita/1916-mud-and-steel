# Note per il multiplayer di 1916

Scritto il 26 dicembre 2026, insieme alla squadra d'artiglieria. Il gioco oggi è solo per un giocatore: qui c'è ciò che è già pronto e ciò che manca.

## Artiglieria: la regola

- Una squadra per fazione (`g.cm.batt[0]` e `g.cm.batt[1]`, classe in `godot/src/batt.gd`), al massimo **un** giocatore artigliere per squadra.
- `batt[fazione].man` è il giocatore artigliere. Se è `null` **la squadra la serve il gioco** e risponde da sola agli ordini di comandante e fanti.
- I colpi stanno solo in `batt.shells` (shrapnel, granata a percussione, granata ritardata). Il comandante legge gli stessi numeri: niente secondo contatore.
- Se l'artigliere lascia il pezzo, muore o si scollega basta rimettere `man = null`: gli ordini in coda li finisce la squadra.

## Da dove arrivano gli ordini

| Chi | Dove nel codice |
|---|---|
| Comandante, dalla carta o a vista | `Cmd.ask()` |
| Chiunque, dal periscopio accanto al rifugio del comandante | `Cmd.ask()` con `pl.peri` |
| Fanti inchiodati dal fuoco | `Cmd._soldiers()` |
| Comandante guidato dal gioco | `Cmd.update()` |
| L'artigliere stesso, dalla carta | `Cmd.ask()` con `pl.bt` |

Tutti passano da `Cmd.call_()`: con un artigliere umano diventano `batt.order()`, altrimenti `Cmd.auto()`.

## Stato da trasmettere

- Batteria: `man, shells, queue, single, az, el, k, ready`.
- Colpo partito: `Art.coda` (`t, b, x, z, shr`). Il punto di caduta lo calcola `Batt.impact()` con numeri casuali: deve farlo **solo il server**.
- Errore costante della batteria (`bL`, `bD`): lo tira a sorte il server all'inizio.

## Cosa va cambiato prima di andare in rete

1. `g.pl` è uno solo e fa sempre parte della fazione 0. Serve un elenco di giocatori con la fazione.
2. Limite "un artigliere, due comandanti per fazione": oggi il menu non deve controllarlo, in rete sì (vedi `Cmd.MAXC` per i comandanti).
3. `Pezzo` (la postazione che si vede) va creato per ogni artigliere, sul proprio computer: è solo grafica e comandi. `World.pad` è uno solo e dovrà diventare uno per fazione.
4. Il campo nasce da numeri casuali non fissati. Rifugi dei comandanti, arredo e barricate usano già un seme fisso; oggetti, macchie e soldati no.
5. Decisioni a caso del gioco (rese, trasporto dei caduti, cariche) vanno prese dal server: `src/umano.gd`.

## Aggiunte del 26 dicembre 2026, notte

- **Meteo** (`src/meteo.gd`): `st`, `tr`, `dur`, `prox`, `bag`, `nev` li decide il server; i computer interpolano da soli.
- **Rese e fughe**: stati `resa`, `pris`, `fuga` e dati `chi`, `verso`, `att` del soldato vanno decisi dal server.
- **Mischia**: `Player.stab()` e `Player._blade()` estraggono a sorte danni e zona: solo sul server.
- **Depositi e tetti**: `hp`, `smk`, `doom` dei depositi, `gone` dei tetti e `rotto` dei ricoveri sono lo stato da trasmettere.
- **Rinascita**: in difesa si rientra nella linea contesa (`Game.home()`), il comandante accanto al suo rifugio.
- **Telecamera sul proietto**: solo grafica, resta sul computer dell'artigliere.

## Aggiunte del 26 dicembre 2026, sera

- **Tiri del comandante**: i colpi delle squadre del gioco passano ora da `Art.coda` (campo `m` = missione) e volano 5-7,5 secondi (`Cmd.VOLO`). Il punto di caduta è deciso alla partenza: solo sul server.
- **Telecamera sul pezzo** (`Pezzo` con `osp=true`, `Player.guarda`): solo grafica, una per ogni comandante umano. Usa anch'essa `World.pad`, che è uno solo.
- **Ricoveri**: `Sol.rm` e `Player.rm` (+n camera, -n scala) si ricalcolano dalla posizione con `World.sotto()`: non serve trasmetterli.
- **Rese**: `Umano.resaT` (pausa fra una resa e l'altra) va tenuto sul server.
- **Bersaglio consigliato** (`Cmd.mira`) e obiettivi del comandante (`Cmd.compito()`): calcolati sul suo computer.

## Scelte del 27 dicembre 2026

- **Si parte dalla cooperativa**: 2-4 giocatori contro il gioco, partita ospitata sul computer di uno di loro. Lo scontro fra giocatori viene dopo.
- **Chi ospita decide tutto**: soldati, colpi, danni, rese, artiglieria, meteo. Gli altri mandano i comandi e disegnano il risultato. Corpi che cadono, sangue e fumo restano sul computer di ognuno.
- **Ordine**: 1) piu' giocatori nello stesso gioco, senza rete; 2) rete locale con movimento, spari e soldati; 3) crateri, porte, tetti, mitragliatrici, feriti, ingresso a partita iniziata; 4) Internet; 5) fazione contro fazione.
- **Fazione opposta** (`verdun_fr_r`, `World._gira()`): il campo viene girato di mezzo giro e chi gioca resta la fazione 0. Va bene per la cooperativa. Nello scontro fra giocatori i due lati avranno coordinate girate: vanno convertite, oppure `pl` deve avere la sua fazione.
- **Vista** (`Game._foe2`, `vede`, `visto`): gira solo su chi ospita. Con piu' giocatori l'elenco dei bersagli deve contenerli tutti.
- **Stato nuovo da trasmettere**: `Sol.morto`, `stage/atk/own/tgt`, `rov`, e il lancio dei corpi (`Game.lancia`) come evento.
