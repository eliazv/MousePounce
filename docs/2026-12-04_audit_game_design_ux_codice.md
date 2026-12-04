# SlapCards — audit UX, game design, rendering e architettura
**Data:** 2026-12-04 · **Base analizzata:** master, `efda8b7fa38446a6af21db13b391c09484cda187`  
**Tipo:** code review statica e analisi prodotto; nessuna modifica al codice applicativo.

## 1. Sintesi e decisione di prodotto
SlapCards ha un core semplice e riconoscibile: girare carte, riconoscere combinazioni, battere l'avversario sul tempo e conquistare il mazzo. Il progetto deriva da Egyptian Mouse Pounce e oggi mescola una mascotte felina, sfondi camera da letto, tappeto verde, decorazioni marrone/oro, pulsanti Material blu e modali bianchi. Il problema principale non è la mancanza di modalità: è rendere immediatamente comprensibili turni, sfide delle figure, schiaffi e conseguenze, con un feedback coerente e affidabile. Prima del rilancio risolvere la correttezza del motore e la gestione del tempo: un gioco di riflessi non può dipendere dalla velocità del rendering o da callback obsolete.

**Proposta:** casual arcade di carte, identità “Slap!” con gatti rivali; mantenere offline e multiplayer locale, evitare account, multiplayer online, valute, paywall e progressioni complesse in questa release. Non sostituire le carte francesi con mazzi regionali senza prima definire e testare le regole corrispondenti. Non presentare ERS, Slapjack e Straccia Camicia come regole identiche: spiegare che questa è una variante basata sulle battaglie di figure e sugli schiaffi.

Fonti: [repository](https://github.com/eliazv/MousePounce/tree/efda8b7fa38446a6af21db13b391c09484cda187), [App Store Italia](https://apps.apple.com/it/app/slapcards-straccia-camicia/id6756782906), README, TODO, rules.md, varianti.md, assets/doc/about.md e file Dart in lib/test. Inventario asset e configurazioni Android/iOS ispezionati; immagini binarie e screenshot non renderizzati, nessuna build, test, playtest o profiling eseguiti. I bug indicati sono percorsi ricavati staticamente, da riprodurre in test; le durate e i colori sono proposte da validare.

## 2. Criticità verificate e priorità
| ID | Priorità | Evidenza | Intervento |
|---|---|---|---|
| G01 | P0 | game.dart: canPlayCard non controlla che la mano sia non vuota; gameWinner restituisce null finché il piatto non è vuoto; playCard usa removeAt(0). Con tutte le 52 carte nel piatto, oppure dopo una penalità che svuota la mano di turno, possibile RangeError. | Definire risoluzione esplicita di mano vuota/piatto finale, controlli per indice, proprietà di conservazione delle 52 carte; nessun deadlock. |
| G02 | P0 | main.dart:268–323, 391–420, 478–496: Future.delayed non cancellabili; thisGame == game non distingue partite perché startGame muta la stessa istanza. Callback non tutte protette da mounted/sessione/fase. | Scheduler cancellabile con generation token per partita e revision per piatto; invalidare pause, reset, dispose; commit unico per vincitore. |
| G03 | P0 | main.dart:865–895: pausa imposta menuOpen ma _shouldAiPlayCard e le callback non lo consultano; _continueGame non ripianifica. | Stato paused reale, freeze timer e animazioni, resume una sola volta, lifecycle app/background. |
| G04 | P0 | main.dart:293–323: CPU può schiaffare senza isPlayerAllowedToSlap; mentre aspetta una combinazione valida non viene pianificata la normale carta successiva; CPU riconosce sempre la combinazione. | AI deve usare stessi comandi e vincoli del giocatore; finestra di reazione e probabilità esplicite; se CPU salta opportunità riprendere il turno. |
| G05 | P0 | main.dart:97–150: prefs late final inizializzate in async, sheet aperto nel primo frame e riceve preferences; possibile LateInitializationError e caricamento impostazioni tardivo. | Bootstrap Future una sola volta; UI iniziale stabile; inizializzare prefs e audio prima di interagire; error handling, mounted. |
| G06 | P0 | main.dart:432–440 e animation_helpers.dart PileCardWidget: attribuzione locale tramite global dy contro metà altezza utile; safe area/orientamento possono disallineare il confine; hit target dipende dalle carte. | Due target di schiaffo espliciti, simmetrici, hit test locale, timestamp monotono; evitare sovrapposizioni e doppi esiti. |
| G07 | P1 | GameRules parte senza varianti e senza penalità; main.dart:136–150 defaults false/none; store pubblicizza sandwich e penalità. | Preset classico SlapCards con doppie+sandwich e una penalità chiara; migrazione delle preferenze rispettando scelte esistenti. |
| G08 | P1 | main.dart:535–651 renderizza tutte le carte; scatter casuale fino al 10% del lato min e rotazione ±15°, carte sovrapposte possono nascondere le combinazioni. | Piatto compatto, ultimi 2–3 ranghi leggibili (4 per variante), max 4–6 sprite visibili, contatore reale, sfondo del mazzo sintetico. |
| G09 | P1 | main.dart:167–241 preloading ripetuto a didChangeDependencies: carica byte SVG, non garantisce decodifica; prova 20 gatti/galline non esistenti quasi tutti e non dichiarati nel pubspec. | Catalogo asset unico, warm-up cache SVG/vec oppure WebP secondo profiling, un solo preload prioritario, dimensioni decode, fallback immediatamente leggibile. |
| G10 | P1 | soundeffects.dart: init async void, caricamento sequenziale 13 player circa, startBackgroundMusic può essere chiamato prima di soundsLoaded; nessun tap.wav registrato; main non chiama dispose. | AudioService.init Future, music/SFX separati, lifecycle, errori isolati, dispose garantito, pool SFX per tap rapidi. |
| G11 | P1 | main.dart:1189–1278 altezza fissa 120 per ogni player e height - 240, su landscape/schermi piccoli comprime il tavolo; fullscreen manuale. | LayoutBuilder + SafeArea, breakpoints tablet/landscape, test ingombri, ripristino system UI se opportuno. |
| G12 | P1 | main.dart 1311 righe + game_state_manager.dart 232: duplicazione enum, stato, RNG, AI, menu; manager non importato da main. animation_helpers contiene widget animazione duplicati inline. | Una sola sorgente di verità, estrazione incrementale; cancellare dead code solo dopo ricerca riferimenti. |
| G13 | P1 | test/widget_test.dart cerca 5 ElevatedButton ma home è sheet asincrono con InkWell/FilledButton, nessuna dipendenza iniettata. | Riscrivere smoke/widget test usando fake prefs/audio e chiavi/semantica, non tipi interni dei pulsanti. |
| G14 | P1 | android/app/build.gradle release signingConfig debug; verificare effettivo percorso pubblicazione, manifest, versione e signing sicuro senza segreti nel repo. | Release firmata con configurazione di produzione, fail esplicito se assente, CI analyze/test/build. |
| G15 | P1 | appTitle Egyptian Mouse Pounce, appVersion 1.4.0, pubspec 1.0.0+2, listing 1.3; README titolo upstream, menu inglese. | Brand SlapCards e versioning da build/package info, IT/EN con ARB, README aggiornato e attribuzioni conservate. |

### Casi limite ulteriori da testare
- Penalità opponent_wins_pile e penalty_card con piatto vuoto, ultima carta o schiaffo ripetuto; challengeChanceOwner/numChallengeChances quando finisce una mano. Definire comportamento compatibile con le regole scelte prima di correggere.
- Schiaffo errato durante attesa premio figure: callback AI precedente può cambiare animationMode; validare una sola transizione.
- AI vs AI: _movePileToWinner pianifica restart dopo 2 s; _endGame e _startNewGame riutilizzano lo stesso Game e non azzerano tutte le proprietà transitorie (pileMovingToPlayer, badSlapPileWinner, penaltyCard, aiSlapPlayerIndex, moods); reset atomico.
- _playCardIfPlayerTurn chiama setState(_playCard) ma _playCard usa già setState; accorpare. _playCard imposta animazione anche se motore non ha prodotto carta; se nessuna carta l'onEnd non parte. Rendere esplicito l'esito.
- game.dart mischia random offset/rotazione e shuffle con lo stesso RNG: separare RNG cosmetico e gameplay per replay riproducibili.
- Round lunghi o ciclici: misurare durata; nessun limite arbitrario nella modalità classica senza dichiararlo.
- Regole docs: rules.md indica asso=1 nella somma 10, sequenza di 4, Joker, top-bottom; codice implementa asso=14, run of 3, nessun Joker/top-bottom e quattro stesso seme. assets/doc/about.md descrive meglio il codice ma omette alcune penalità. Sorgente unica RuleDefinition con descrizione localizzata ed esempi verificati; non cambiare comportamento senza decisione esplicita.

## 3. Nuovo sistema visivo “Arcade Table”
Direzione proposta: feltro scuro e ambiente caldo, silhouette del gatto rivale, carte avorio pulite, accenti corallo, oro tenue per premi. Nessuna estetica da app gestionale e niente effetto vetro su ogni elemento.
| Token | Valore proposto | Uso |
|---|---|---|
| background | #192B37 | home, esterno tavolo |
| felt | #205A46 → #102D29 | tavolo statico, vignetta |
| primary | #F4744F / #D84132 | azione primaria e slap |
| surface | #243C44 | pannelli e modali |
| card | #FFF3DB | facce carta |
| text | #F7F1E5 | testo su scuro |
| reward | #BB9660 | premio, bordo sottile |
| success/error | #78D6A0 / #FF7777 | insieme a icona/testo, mai solo colore |

Tipografia: una sans rotonda ad alta leggibilità (font sistema inizialmente; eventuale font OFL con licenza), peso 700–800 titoli e numeri tabulari; corpo 15–17 sp; scale 12/14/16/20/28/36. Spacing 4/8/12/16/24/32; raggio 14–22; aree touch almeno 48dp. Pill solo per stato breve, no testo contornato sovrapposto in due widget (main_menu_sheet.dart). Pulsanti profondità 3–4dp, pressed scale .97 e depressione 2–3dp, feedback senza delay. Dialoghi compatti con stesso GamePanel; contrasto da verificare. Testo avorio su corallo chiaro potrebbe non raggiungere contrasto AA: usare testo scuro o corallo più scuro per label.
Componenti: GameButton, GameIconButton, GamePanel, CardFace, CardBack, DeckCounter, PlayerHud, PileView, SlapZone, ChallengeIndicator, RoundFeedback, DifficultyCard, RuleExample, ResultCard, AudioToggle; ThemeExtension per token e motion. Ridurre duplicazioni in main, preferences, rules e paused sheet.

## 4. Flussi e schermate
### Home
Schermata vera, non AI-vs-AI in esecuzione sotto uno sheet. Mascotte e logo, piccolo payoff “Gira. Schiaffa. Conquista.”; primaria Gioca (contro CPU), secondaria Due giocatori (stesso dispositivo), link Come si gioca, ingranaggio impostazioni. Niente demo CPU in background; se mantenuta renderla preview statica o demo facoltativa non interattiva. Riprendi solo se esiste una partita realmente salvata. Desktop max width 480–560dp.
### Setup CPU
Tre card compatte Facile/Normale/Difficile, con descrizione di una riga e pulsante Gioca; preselezione ultima difficoltà. Preset regole “Classico” (doppie+sandwich), “Solo doppie”, “Personalizzato”. Le regole avanzate vivono in un pannello separato, non in una lista di impostazioni miste con audio. Tutte le difficoltà disponibili da subito; non richiedere vittorie per sbloccare un controllo di base.
### Tavolo CPU
Dall'alto: HUD avversario (avatar, nome, carte, indicatore turno), stato della sfida solo quando attivo, piatto con ultime carte visibili e contatore, zona slap esplicita “SCHIAFFA!”, HUD utente e pulsante “Gira carta” raggiungibile col pollice. HUD CPU oggi assente come contatore esplicito (main _aiPlayerWidget). Il tasto gira deve comunicare “Tocca a te / Turno CPU”; non permettere di giocare per la CPU. Schiaffo sul piatto anche supportato; un solo hit target logico. In partita normale non mostrare glow che rivela la combinazione valida prima del tap: è il cuore della sfida. In tutorial/allenamento sì. Per evitare confusione fra pulsanti, separare fisicamente Gira carta e Schiaffa, con label e forma distinte.
Esempio wireframe:
```
[ Pausa ]      CPU • Milo       26 carte
              [ gatto ]
        Rispondi con una figura: 2
             [ 7 ] [ Q ] [ 7 ]
                 8 nel piatto
               [ SCHIAFFA! ]
          Tu • 18 carte   [ Gira carta ]
```
Numeri esemplificativi (26+18+8=52). Figura: mostrare chi deve rispondere, A=4 K=3 Q=2 J=1 e chance rimanenti con pallini/icone e testo. Esito “Sandwich! +8 carte”, “Sfida vinta! +6”, “Schiaffo errato: −1 carta”, “Troppo tardi”; non coprire le carte con messaggi.
### Due giocatori
Tavolo simmetrico, HUD e pulsanti del secondo ruotati 180°, due SlapZone distinte ai lati del piatto, niente deduzione da coordinate globali. Entrambi vedono valori delle ultime carte; i ranghi negli angoli opposti devono essere grandi. Due tocchi quasi simultanei: primo evento accettato vince, timestamp monotono e stato bloccato; test multitouch. Per landscape preferire lati sinistro/destra con layout esplicito oppure dichiarare portrait se non supportato e verificare requisiti iPad. Nessun gatto o sfondo camera obbligatorio nei match locali.
### Tutorial guidato e regole
Primo avvio: invito breve, sempre saltabile, richiamabile da home. Mini-partita deterministica senza penalità: (1) gira una carta, (2) doppia 7–7, (3) sandwich 6–2–6, (4) Q con due tentativi, (5) esempio schiaffo errato e penalità, (6) vittoria di un piccolo piatto e obiettivo 52. Step ancorati al widget interessato con evidenziazione e guida contestuale, non solo carosello statico. Avanza solo sull'azione corretta; nessun timer CPU nel tutorial salvo demo controllata. Regole: esempi visuali compatti, varianti espandibili, schermata localizzata, testo tecnico completo disponibile separatamente. Se si cambia preset durante una partita, applicare solo alla prossima.
### Pausa
Freeze reale, Riprendi come primaria, audio/musica/vibrazione in riga, Ricomincia e Esci con conferma se in partita; regole consultabili senza cambiare match. Tap fuori/back = riprendi oppure esplicito dismiss, un solo flusso. Pausa e home con componenti condivisi, no modali bianchi generici.
### Fine partita
Risultato chiaro (Hai vinto!/Hai perso!/Giocatore 2 vince), mascotte, carte finali, 2–3 statistiche utili (schiaffi corretti, errori, miglior tempo valido), Rigioca primaria, Cambia difficoltà / Home secondarie. Non mostrare dashboard enorme. Salvare stats solo per partite completate non tutorial, separare CPU e locale. Win animation una volta; niente auto restart in match umano.

## 5. Game design e bilanciamento
- Distinguere le regole dalla difficoltà AI: stessa penalità/preset a tutte le difficoltà per confronto equo. Default proposto penalità di una carta, anche se non si dispone di carte bisogna definire comportamento; valutare cooldown brevissimo anti-spam indipendente dal preset se dichiarato.
- Oggi _aiSlapDelayMillis: medium circa 300–799ms, fast 180–479ms, slow 600–1598ms. Prototipo: facile 700–1300ms e 65–80% riconoscimento; normale 400–850ms e 85–95%; difficile 250–550ms e 95–100%. Parametri iniziali, da calibrare con telemetria/playtest, includendo chance di errore CPU solo se desiderata; nessun accesso privilegiato al piatto.
- Finestra di reazione deve partire quando rango visibile, non all'inizio dell'animazione; input disponibile allo stesso istante per entrambi. CPU sceglie una volta per revisione piatto; se manca l'occasione si continua a giocare. Non attendere indefinitamente. Risolvere sfida figure dopo finestra esplicita e cancellabile, in modo uguale a tutti.
- Modalità classica conserva 52 carte e regole. Opzionale P2 “Partita rapida” con mazzo ridotto o obiettivo di piatti/punti dichiarato, non cambiare il core; scegliere una soluzione dopo misurazione durata. P2 allenamento riflessi: sequenza di esempi con errori, tempo mediano e miglior record locale. Niente grind o monete.
- Progressione leggera opzionale: record personali, vittorie per difficoltà, streak, avversari cosmetici. Prima misurare completamento partite; non implementare negozio o login ora.

## 6. Animazione, rendering, audio e asset
| Evento | Motion proposta | Feedback |
|---|---|---|
| Gira carta | 130–180ms traiettoria dal mazzo, flip prospettico e settle 40ms; faccia/rango pronto prima del reveal | place.wav e haptic leggero opzionale |
| Schiaffo corretto | 80–110ms squash/impact, zampa o stamp breve, 180–260ms raccolta | tap + deck_redraw, haptic medio, +N |
| Errato | shake 100–160ms e stamp non invasivo; animazione carta penalità 160ms | click secco, testo motivo, haptic distinto |
| CPU | zampa coerente 100–180ms, espressione successiva 500–800ms | mai blocco 1000ms fisso dopo l'impatto |
| Cambio turno | glow discreto HUD 100ms | testo turno, nessuna animazione continua |
| Fine | 400–650ms reveal, breve burst limitato | win.wav solo se appropriato, haptic opzionale |

Durate proposte non misurate. Riduzione movimento: salta flip/shake, preserva stesso istante di fairness e stato; nessun lampeggio aggressivo. Rive/Lottie non necessari per MVP; Flutter Tween/AnimationController, AnimatedSwitcher e CustomPainter bastano. Eventuale Rive per un unico avatar espressivo dopo definizione asset, non introdurre Flame per un tavolo di carte.

**Render:** main.dart e animation_helpers.dart costruiscono un widget per ciascuna carta del piatto; tenere ultime N facce + profondità sintetica senza alterare la lista del motore. RepaintBoundary su carta/tavolo statico, non moltiplicare layer inutilmente; usare chiavi stabili per card/eventId, child statico nelle animazioni, evitare rebuild dell'intera schermata per sparkle. AnimatedBackgroundWidget ripete controller 8s e due SparkleBackground 3s; sostituire con texture statica e effetti a evento, TickerMode quando nascosti. FeltTableBorder ha 3 bordi, ombre e clip; semplificare a singolo frame. Evitare Opacity/blur multipli e backdrop filter a schermo intero durante match. Profilare in profile mode su device medio (frame build/raster p95 <=16,7ms a 60Hz come target, <=8,3ms a 120Hz dove supportato, non promessa), controllare memoria, jank, tempo reveal→input, cache fredda e warm.

**Asset da produrre:** 1 sfondo home (verticale e wide), 1 texture feltro tileable sottile, 1 dorso carte originale, 4 gatti coerenti con 3–4 espressioni ciascuno (idle, attento, felice, deluso), zampe corrispondenti, logo e icona coerenti, badge stamp e piccole particelle. Le figure non devono avere decorazioni che nascondono rango; mantenere 52 facce leggibili, non generare tutte come immagini AI con testi/ranghi potenzialmente errati: usare SVG validati o composizione programmatica. Se si rifanno le figure, creare template e QA per tutte. Usare trasparenze reali per mascotte, WebP/PNG a dimensioni controllate, SVG/vec per carte secondo benchmark.
Inventario: assets/faces contiene SVG e .vec ma CardImageWidget usa SVG, assets/cards contiene 52 WebP alternativi, assets/galline contiene solo gallina1.png, assets/gatti solo gatto-bar.png (entrambi non dichiarati nel pubspec), 2 sfondi, 4 gatti + 4 zampe, 3 bubble. Non precache 20 asset immaginari; rimuovere i duplicati solo dopo verifica riferimenti/licenza e misurazione dimensioni.
Audio: file tap.wav già presente ma non usato, place/deck_redraw/win e lo-fi 2,56MB. Caricare presto gli SFX essenziali, preferire sample brevi predecodificati o pool; mantenere just_audio per musica se adeguato, valutare backend SFX solo se latency misurata. Musica volume separato, mute immediato, pausa/interruzione audio app, no preview casuale di miagolio al toggle se non richiesto. HapticFeedbackManager interroga Vibration.hasVibrator ogni evento; cache capabilities e preferenza indipendente, fallback Flutter HapticFeedback, test device e web.

## 7. Architettura target incrementale
```
lib/
  app/                  # bootstrap, router, l10n, theme
  game/domain/          # card, immutable match state, rules, commands, results
  game/application/     # MatchController, AiPolicy, MatchScheduler, MatchClock
  game/presentation/    # table, hud, pile, slap zones, motion
  features/home/        # menu e setup
  features/tutorial/    # scenari deterministici
  features/settings/    # prefs e migrazioni
  features/results/     # stats locali
  shared/               # componenti, audio, haptic, asset catalog
```
Non introdurre uno state manager pesante solo per refactor: ChangeNotifier/ValueNotifier con snapshot immutabili e rebuild mirati è sufficiente; scegliere dopo test. Migrare prima GameStateManager (oggi non collegato a main) o sostituirlo con MatchController, non mantenerli entrambi. Il dominio deve restare Dart puro, indipendente da BuildContext, timer e animazioni.
Comandi playCard(player), slap(player, revision), resolveChallenge, pause/resume/restart; risultati tipizzati (CardPlayed, InvalidAction, PileAwarded, SlapRejected, MatchEnded). Fasi: idle → ready → revealing → reacting → collecting → ready/ended, paused overlay logico con tempo residuo. Distinguere “azione di dominio accettata” da “animazione terminata”; UI non decide vincitore. Clock monotono iniettabile, seed RNG separati. Ogni action/sessionId/revision rende idempotenti callback e tap concorrenti. Timer cancellabili e cancellazione anche all'uscita/lifecycle; dispose audio/ticker. Salvataggio locale opzionale solo su stato stabile, versione schema e ripristino senza timer obsoleti. Conservare compatibilità prefs attraverso migrazione, serializzare enum per name non toString per nuove chiavi.
Localizzazione IT/EN con flutter_localizations + gen_l10n/ARB; includere regole e feedback, non soltanto home. Numeri e plurali corretti. Semantics per carte, turni, bottoni e stato; TalkBack/VoiceOver, text scale 200%, tastiera desktop (spazio gira, tasto separato slap), riduzione movimento, no sola informazione cromatica. Valutare modalità allenamento accessibile senza reazione stretta.

## 8. QA, sicurezza release e pubblicazione
- Unit esistenti (test/game_test.dart): regole base, figure e varianti sono una buona base. Aggiungere casi mani vuote, piatto totale, reset, challenge e penalità, tutti i preset, AI che sbaglia o non schiaffa, carte conservate, nessun duplicato, esito idempotente. Simulazioni 500+ seed con limite di mosse e report di stallo (non assumere che tutte le partite classiche terminino).
- Fake clock per pausa e resume, callback scadute e background, tap multipli e simultanei, schiaffo prima/dopo reveal, CPU bloccata dalla penalità. Verificare che un cambio animazione/reduced motion non cambi esito logico. Tutorial fixture deterministica.
- Widget tests per bootstrap con servizi fake, home/setup/tutorial, turni e challenge, pausa, risultato, settings, errori asset; golden 320x568, 390x844, tablet e landscape, IT/EN, text scaling.
- Integration test su iOS/Android reali: app background/foreground, interruzione audio, multitouch, gameplay veloce, cold/warm start, memoria dopo 20 rematch, audio mute, web keyboard. Flutter analyze/test/build e CI; aggiungere analysis_options/lints se compatibili. Controllare compatibilità SDK e dipendenze con flutter pub outdated; aggiornare in batch testati, non al buio.
- Verificare min iOS/Android e toolchain, orientamenti dichiarati in Info.plist, AppDelegate/UIScene secondo SDK effettivamente usato; signing release Android e versioning. README cita Windows ma non esiste directory windows nella tree: documentare piattaforme realmente buildate.
- Store (consultato 04/12/2026): versione pubblica 1.3, lingua EN, app gratis, iOS 13+, dichiarazione ads e tracking, nessuna panoramica valutazioni, nessuna dichiarazione accessibilità. pubspec non mostra SDK pubblicitari: possibile differenza fra build distribuita e repo, non concludere assenza di tracking senza verificare archivio release. Allineare privacy/ads alle effettive dipendenze; evitare interstitial durante partita; se ads presenti preferire solo fuori match. Aggiornare schermate dopo redesign (gameplay con combo, figura/chance, modalità locale), testo italiano coerente con preset, metadati e localizzazioni. Richiesta review facoltativa dopo più partite completate, mai dopo una sconfitta frustrante.
- Licenza GPLv3 e crediti upstream: non rimuovere, aggiornare link sorgente della versione distribuita (assets/doc/about.md punta a dozingcat/MousePounce), conservare licenze carte LGPLv3, audit dei nuovi asset e musica e compatibilità distribuzione store. Verifica legale specifica prima del rilascio, non parere legale. Nessun segreto/chiavi signing nel repo.
- Telemetria facoltativa privacy-friendly: tutorial_start/complete, match_start/end/quit, ruleset/difficulty, durata, schiaffi corretti/errati, tempi aggregati; senza identificatori persistenti se non necessari, prima chiarire privacy. Non aggiungere SDK solo per raccogliere tutto. Metriche baseline prima/dopo, durata mediana, abbandono, completamento tutorial, rematch rate, frame time e latency input.

## 9. Backlog ordinato (criteri di accettazione)
### Fase A — P0 affidabilità e test
- [ ] A1: specificare regole edge case e preset; test riproduttivi G01/G04, conservazione 52 e no crash.
- [ ] A2: controller/scheduler, generazione sessione e revisione piatto; un esito per evento, zero callback dopo reset/dispose.
- [ ] A3: pausa e lifecycle reali, resume senza doppia AI; bootstrap prefs/audio senza race.
- [ ] A4: slap locale simmetrico e timing equo; validazione input CPU/umano, no false play card.
- [ ] A5: fix audio init/mute/dispose e test fake clock/servizi. CI analyze/test.
### Fase B — P1 redesign e chiarezza
- [ ] B1: GameTheme/token, componenti comuni, home dedicata e setup difficoltà.
- [ ] B2: tavolo HUD conteggi, turni, challenge, piatto leggibile, Gira/Schiaffa separati, layout locale/tablet.
- [ ] B3: pause, risultato, settings e regole coerenti; IT/EN, accessibility.
- [ ] B4: tutorial interattivo con preset e fixture; onboarding richiamabile, zero blocchi se saltato.
- [ ] B5: cache/render bounded, asset manifest e animazioni eventi, audio/haptic rifiniti, reduced motion.
### Fase C — P1 release
- [ ] C1: profiling fisico, golden e integration test, matrice piattaforme.
- [ ] C2: firma Android, versioni, audit asset/license/privacy, README e docs aggiornati.
- [ ] C3: screenshot/store localizzati, metriche essenziali, release controllata.
### Fase D — P2 dopo dati
- [ ] D1: modalità rapida prototipo, misurare durata e abbandono.
- [ ] D2: allenamento riflessi e statistiche leggere, avversari cosmetici.
- [ ] D3: eventuale mazzo alternativo o animazione Rive, solo con riscontro positivo.

**Definition of done:** nessun crash/stallo riproducibile nei casi coperti; in ogni fase l'utente capisce chi gioca, come rispondere a una figura e cosa è successo al piatto; input corretto e costante indipendentemente da frame rate, pausa o animazione; nessun blank frame carta su device testati; test e build verificati e risultati documentati; interfaccia visivamente coerente e localizzata; non confondere attività implementate con quelle in backlog.
