# Snjofokk

Eit originalt arkadespel i retro pikselstil, laga i Godot 4.8. Nissen forsvarer jula med snøballar. Sjangeren er vertikal skrollar, med eigne figurar, brett og grafikk.

**Spel i nettlesaren:** https://www.hausnes.no/snjofokk/ (krev tastatur eller handkontroll)

## Køyre spelet

```sh
godot --path .        # start spelet i menyen
godot --path . -- --boss  # hopp rett til bossen
godot --editor --path .   # opne prosjektet i editoren (F5 startar spelet, Cmd+B på Mac)
```

## Kontroll

| Handling | Tastatur | Handkontroll (Xbox-namn) |
|---|---|---|
| Gå | Piltastar | Styrekryss eller venstre stikke |
| Kast på skrå til venstre | Z | X |
| Kast rett fram | X | A |
| Kast på skrå til høgre | C | B |
| Kast kjempesnøball | Mellomrom | Y |
| Pause | Esc eller P | Start |
| Byt språk (i menyen) | L | LB |

**Hjelp** i menyen og i pause viser knappane, kombinasjonane og kva tinga på vegen gjer.

Handkontrollar blir oppdaga automatisk, òg om du koplar dei til undervegs. Knappenamna i hjelpa følgjer det du brukte sist: tastatur, Xbox, PlayStation eller Nintendo. Fell kontrollen ut, går spelet i pause. I nettlesaren må du trykkje på ein knapp før han blir synleg for spelet.

I menyen vel du med piltastar og Enter eller X, og går attende med Esc. **Øving** lèt deg gå rett til brett 2, brett 3 eller ein boss, og lyd og vibrasjon ligg under **Innstillingar**. Mus og handkontroll verkar òg.

Hald inne for å kaste fleire. Trykk knappane omtrent samtidig (innan 0,08 sekund) for kombinasjonar. Elles gjeld den siste knappen du trykte:

- Z + X: rett til venstre
- X + C: rett til høgre
- Z + C: begge skråretningane
- Z + X + C: tre ballar i vifte

## Reglar

- Skjermen skrollar oppover av seg sjølv. Blir du klemd mellom ei hindring og nedste kant, mistar du eit liv.
- Tre og vedstablar stoppar både nissen, fiendane og alt som blir kasta. Bruk dei som dekning.
- Mistar du eit liv, mistar du òg sparken og eitt hakk av sokkar og vottar.
- Ved enden av brettet stoppar skjermen, og Direktør Rabatt kjem.
- Du har tre liv, og er usårbar i to sekund etter eit treff.

### Historia
`scripts/story.gd` spelar korte scener med tekst: `INTRO` fyrste gong du vel **Nytt spel**, og `ENDING` etter siste boss. Kvar side er ei linje i ein tabell: teksten, og namnet på funksjonen som byggjer biletet. Alt på ei side ligg under `_stage`, og tweenane er bundne til den noden. Når sida blir sletta, stoppar difor alle rørslene av seg sjølve.

Kasteknappen går vidare, og Esc eller Start hoppar over alt. **Historia** i menyen viser introen på nytt.

### Språk
Spelet finst på nynorsk og engelsk. Alle tekstane ligg i `assets/tekstar.csv`, med ei kolonne per språk. Koden og scenene brukar berre nøklane:

```gdscript
_hud.show_notice(tr("LEVEL_START") % [level_number, tr(_level.NAME)])
```

`tr()` slår opp teksten, som `gettext` i Python eller `t()` i i18next. Tekst som står rett i ein `Label` eller `Button`, slår Godot opp sjølv.

**Rette ein tekst:** Endre CSV-fila og opne Godot-editoren, eller køyr `godot --headless --import`. Då blir `.translation`-filene laga på nytt, og dei skal òg vere med i git. `tests/test_language.gd` seier frå om ein tekst manglar, er for brei, eller brukar eit teikn pikselfonten ikkje har.

`scripts/language.gd` vel språk fyrste gong. Eitt av desse teikna er nok til å få norsk, elles blir det engelsk:

- norsk er blant språka i nettlesaren eller systemet, eller regionen er Noreg
- tidssona er Oslo (nettlesar, Mac og Linux)
- maskina har norsk tastaturoppsett (Mac og Windows)

Spelaren byter med **L** (LB på kontrollen), knappen øvst til høgre eller **Innstillingar**, og valet blir hugsa. `?lang=no` eller `?lang=en` i adressa styrer språket for dei som ikkje har valt sjølve.

### Global rekordliste
`scripts/online.gd` er ein autoload som snakkar med Firestore (Firebase) gjennom vanlege HTTPS-kall. Viktige val:

- **Spelet ventar aldri på nettet.** `submit()` og `refresh()` kjem attende med ein gong, og signalet `changed` seier frå når lista er klar.
- **Ingen rekord går tapt utan nett.** Han ligg i `user://pending_scores.json` og blir send neste gong.
- **Ingen doble rekordar.** Spelet lagar id-en sjølv, så same rekord trygt kan sendast to gonger.
- **Reglane bur på tenaren**, i `firestore.rules`. Alle kan lese og leggje til, men ingen kan endre eller slette.
- **Testane rører aldri den ekte lista.** Dei brukar ein falsk tenar i `tests/test_online.gd`.

Berre initialar, poeng, brett og tidspunkt blir lagra. Lista stoppar umoglege poengsummar, men ikkje ein som med vilje sender ein falsk, mogleg poengsum. Slike rader slettar du i konsollen.

Oppsett, éin gong:

1. Lag eit nytt prosjekt på [console.firebase.google.com](https://console.firebase.google.com). Google Analytics trengst ikkje.
2. Opne **Firestore Database** og lag ein database i **production mode**, med namnet `(default)`. Vel ein stad i Europa. Han kan ikkje endrast seinare.
3. Lim inn innhaldet i `firestore.rules` under **Rules**, og trykk **Publish**.
4. Legg til ein nettapp (`</>`) under **Project settings**. Kopier `projectId` og `apiKey` til `PROJECT_ID` og `API_KEY` øvst i `scripts/online.gd`.

### Rekordliste

Dei åtte beste resultata blir lagra med tre initialar. Pil opp og ned byter bokstav (hald inne for å bla fort), og kast rett fram går til neste. Pil til venstre eller Esc går attende. Øving på bossane tel ikkje.

### Fiendar

| Fiende | Treff | Poeng | Oppførsel |
|---|---|---|---|
| Reklameseljar | 1 | 100 | Går mot deg og kastar tilbodslappar |
| Pakkedrone | 2 | 250 | Flyg over hindringar og slepp tre kjempesnøballar |
| Robotnisse | 3 | 300 | Stoppar, ristar og spring rett mot deg. Tre stoppar han |
| Teiprull (brett 2) | 2 | 150 | Rullar fort og sprett i veggar og hyller |
| Skannar (brett 2) | 2 | 200 | Siktar med stipla linje og skyt laser. Hyller og esker stoppar strålen |
| Basill (brett 3) | 1 | 100 | Bøyer seg bakover og nys snørr |
| Spydrone (brett 3) | 2 | 300 | Hiv gørr som blir til ein sleip dam |
| Virus (brett 3) | 3 | 350 | Spring som robotnissen, og deler seg i to når du slår det |
| Dorull (brett 3) | 2 | 200 | Som teiprullen |
| Febertermometer (brett 3) | 2 | 250 | Som skannaren. Strålen kjem når kvikksølvet er på topp |

### Ting å plukke opp

| Ting | Verknad |
|---|---|
| Ullsokkar | Går raskare, opptil to hakk |
| Vottar | Kastar raskare, opptil to hakk |
| Spark | Toler eitt treff, men ikkje å bli klemd |
| Kakao | Eitt ekstra liv |
| Kjempesnøball | Granat som gjer 4 i skade i heile ringen. Du kan ha tre |

### Direktør Rabatt

Han tek berre skade når lokket er **ope**. Då angrip han òg.

| Angrep | Slik unngår du det |
|---|---|
| Lappevifte | Stå i opninga mellom lappane. Neste bølgje er forskyvd |
| Kjempesnøball | Kom deg ut av den raude ringen, og sjå opp for dei åtte isbitane |
| Stormløp | Han siktar seg inn og ristar fyrst. Gå til sida |

Under halv helse kastar han fleire lappar og snøballar, og alt går fortare. Eksplosjonar og stormløp knuser vedstablane, så dekninga varer ikkje evig.

### Brett 2: Gåvelageret

**Samlebanda** dreg både deg og fiendane i pilretninga. Hyller toler alt, medan pappesker kan sprengjast.

**Overpakkaren** er boss her. Han tek berre skade i den opne **luka**, og ho flyttar seg mellom tre stader.

| Angrep | Slik unngår du det |
|---|---|
| Pakkeregn | Stå i ei stripe utan varsel. Minst to av sju er alltid trygge |
| Laservifte | Gå ut av dei stipla linjene før dei blir til strålar |
| Teiprullar | Skyt dei eller vik unna. Dei gir ikkje poeng her |

Under halv helse snur han samlebanda heile tida og set opp farten på dei.

### Brett 3: Feberdraumen

Nissen har feber, og fiendane er sjuke versjonar av dei han alt har møtt. I dei grøne dammane får han dårleg grep.

**Omgangssjuka** kjem i tre omgangar, éin for kvar tredel av helsa. Ho tek berre skade når munnen er **open**.

| Angrep | Slik unngår du det |
|---|---|
| Klattar i vifte | Stå i opninga. Neste bølgje er forskyvd |
| Gørr i boge | Gå ut av ringen, og pass deg for dammen etterpå |
| Køyretur | Ho følgjer kanten, så midten av golvet er trygg |
| Dorullar | Skyt dei, eller hald avstand |
| Begge endar | Gå ut av det raude feltet. Strålen tek éi side om gongen, medan toalettet syg deg til seg |

Eit brett kan byte ut fiendar, kast og eksplosjonar med eigne konstantar i brettfila (`ENEMIES`, `FLYER`, `BOMB` og fleire i `level_3.gd`). `_style()` i `main.gd` brukar standarden når konstanten manglar. Fleire av fiendane er difor berre ei ny scene med eit gammalt skript. Golvet bølgjer med ein liten shader, `assets/fever.gdshader`.

Nytt brett tyder òg nye tak for brett og poeng i `firestore.rules`. Dei må publiserast i Firebase-konsollen før spelet.

## Filene

| Mappe | Innhald |
|---|---|
| `scenes/` | Scener: kva nodar som finst, og korleis dei er sette saman |
| `scripts/` | GDScript: korleis nodane oppfører seg |
| `assets/` | Bilete, font og lyd |
| `assets/tekstar.csv` | Alle tekstane, på nynorsk og engelsk |
| `tools/lag_grafikk.py` | Teiknar bileta frå tekstrutenett |
| `tools/lag_nisse.py` | Teiknar nissen og alle animasjonane hans |
| `tools/lag_lyd.py` | Lagar lydeffektar og musikk frå bølgjeformer |
| `tests/` | Automatiske testar utan vindauge |
| `project.godot` | Innstillingar, oppløysing og tastar |

`.import`- og `.uid`-filene lagar Godot sjølv. Dei skal vere med i git. Mappa `.godot/` er mellomlager og skal ikkje vere med.

## Viktige konsept

### Nodar og scener
Alt i spelet er **nodar** i eit tre, omtrent som DOM-en i nettlesaren. Ei **scene** er eit lagra tre som kan brukast om att, som ein komponent.

```
Main (Node2D)
├── Ground (TextureRect)           snøen
├── World (Node2D)                 alt som står på bakken
│   ├── Player (CharacterBody2D)   nissen, ei eiga scene
│   │   ├── Figure (Node2D)        biletet: bein og overkropp kvar for seg
│   │   ├── CollisionShape2D       det som støyter mot hindringar
│   │   └── Hurtbox (Area2D)       det som kan bli treft
│   └── ...                        tre, vedstablar og fiendar kjem til undervegs
├── Camera2D                       flyttar seg oppover
│   ├── Snowballs                  det nissen kastar
│   └── Flyers                     det fiendane kastar
└── Hud (CanvasLayer)              poeng og liv, uavhengig av kameraet
```

Nodar lenger nede i treet blir teikna oppå dei over. `World` har `y_sort_enabled`, så der blir den som står nedst på skjermen teikna framfor.

### Spel-løkka
Godot kallar `_ready()` når noden er klar, og `_physics_process(delta)` 60 gonger i sekundet. `delta` er tida sidan sist, i sekund. Gong fart med `delta`, så blir farten lik på alle maskiner. `move_and_slide()` gjer dette sjølv.

### Signal
Ein node kan seie frå om noko utan å vite kven som lyttar, som `EventEmitter` i JS. Nissen sender `snowball_thrown`, og `main.gd` lagar snøballen.

### Instansiering
`preload("...tscn")` hentar oppskrifta, `instantiate()` lagar eit eksemplar, og `add_child()` set det inn i spelet. `queue_free()` fjernar det att.

### Handlingar, ikkje tastar
Koden spør etter `throw_left`, ikkje etter Z. Koplingane ligg i **Project > Project Settings > Input Map**, så tastatur og handkontroll brukar same kode.

### Handkontroll
Godot kjenner att dei vanlege kontrollane og gir knappane faste namn etter **plassering**: `JOY_BUTTON_A` er alltid den nedste, sjølv om det står «kryss» på PlayStation og «B» på Nintendo. `scripts/device.gd` er ein autoload som held greie på kva spelaren brukte sist, og omset til rett namn. Signalet `Input.joy_connection_changed` fortel når ein kontroll blir kopla til eller frå.

Vibrasjon går gjennom `Device.rumble("hurt")`. Styrke og lengd for kvar hending står i tabellen `RUMBLES`. Dei fleste kontrollar har to motorar: ein lett som surrar og ein tung som dunkar. Valet i menyen viser seg når ein kontroll er tilkopla.

### Autoskrolling
Verda står stille, og **kameraet** flyttar seg oppover. Kameraet flyttar seg berre heile pikslar, elles ville grafikken ha dirra. Kasta er barn av kameraet, så dei har same fart på skjermen uansett skrolling.

### Kollisjonslag
Kvar ting ligg på eit **lag** (kva han er) og har ei **maske** (kva han ser etter). Båe er bitfelt: lag 1 har verdi 1, lag 2 har 2, lag 3 har 4 og lag 5 har 16. Snøballen har maske 1 + 4 = 5, altså hindringar og fiendar. Laga har namn i **Project Settings > Layer Names**.

| Node | Bruk |
|---|---|
| `StaticBody2D` | Står stille og er solid (tre) |
| `CharacterBody2D` | Blir flytta av kode og stoppar mot solide ting (nissen, fiendar) |
| `Area2D` | Merkar overlapp, men er ikkje solid (kast, hurtbox) |

### Brettet
`scripts/level_1.gd` og `level_2.gd` er rein data: kvar rad er ein avstand og 14 teikn. Endre teikna for å byggje om brettet. Øvst i fila står golv, musikk, hindringar og boss. Eit nytt brett er ei ny slik fil, pluss éi linje i `LEVELS` i `main.gd`.

### Bossen og `await`
Angrepa i `scripts/director.gd` og `packer.gd` er skrivne som ei oppskrift, omtrent som ein `async`-funksjon i JS: gjer noko, `await _wait(0.4)`, gjer neste ting. Ventinga er ein **tween** som høyrer til bossen. Når han er slått, blir tweenen stoppa, og då stoppar oppskrifta òg.

### Arv og tilstandsmaskiner
`enemy.gd` er ein basisklasse med det alle fiendar har felles: helse, treff og poeng. `seller.gd`, `drone.gd` og `robot.gd` skriv `extends Enemy` og lagar berre si eiga `_act()`, som metodar i ein underklasse i JS eller Python.

Robotnissen er ei **tilstandsmaskin**: Han er alltid i éin av tilstandane gå, sikte, springe eller kvile. Samanlikn med bossen, som løyser same problem med `await`.

### Malmetode
`boss.gd` eig gangen i kampen (`_fight()`), men kallar tomme funksjonar som `_attacks()` og `_reposition()`. Kvar boss fyller inn sine eigne. Slik slepp dei to bossane å gjenta den same koden.

### Strålar og eiga teikning
`laser.gd` spør fysikkmotoren kvar strålen treffer (`intersect_ray`), og teiknar linja sjølv i `_draw()`, omtrent som `canvas` i nettlesaren. `queue_redraw()` ber om ny teikning.

### Animasjonar
Nissen er teikna av to `AnimatedSprite2D`-nodar i `scenes/figure.tscn`: **bein** og **overkropp**. Difor kan han gå og kaste samtidig. `scripts/figure.gd` avgjer kva som blir spela:

| Hending | Animasjon |
|---|---|
| Står eller går | Pustar eller svingar med armane, og dusken følgjer med |
| Kast | Armen peikar dit ballen flyg. Rett fram byter han arm for kvart kast |
| Kjempesnøball | Kastar med begge armane over hovudet |
| Treff | Lua sprett av hovudet |
| Plukkar opp noko | Hoppar av glede |
| Tapt | Dett om og sett seg med lua på snei |
| Slår ein boss | Dansar halling |

Klikk på `Body` i `figure.tscn` for å sjå animasjonane i **SpriteFrames**-panelet. Dei er laga av `tools/lag_nisse.py`, der kvar stilling er nokre tal for hender, føter og lue. Endringar du gjer i panelet, blir overskrivne neste gong du køyrer skriptet.

### Reaksjonar hos fiendane
Biletet skal fortelje kva som skjer:

- **Reklameseljaren** løftar lappen 0,4 sekund før han kastar.
- **Direktør Rabatt** skrik når han blir treft, og blir meir pjusk for kvar tredel av helsa han mistar. Biletarket er ein tabell: kolonnen er andletet, og rada er slitasjen (`frame_coords` i `director.gd`).
- **Overpakkaren** knip auga saman ved treff og får sprekker under halv helse.
- Begge bossane ryk når dei har om lag ein tredel att (`scenes/smoke.tscn`).

### Partiklar og fotspor
`scenes/splash.tscn` er snøspruten: ein `CPUParticles2D` som sender ut alle partiklane på likt og så slettar seg sjølv. Farge og retning kjem frå det som trefte.

`scripts/footprints.gd` teiknar alle fotspora i éin `_draw()`. Det er mykje lettare for maskina enn éin node per spor. Alle nodar i gruppa `walkers` set spor. Farge og levetid står i brettfila.

### Autoload og lyd
`scripts/sound.gd` er ein **autoload**: ein node som lever gjennom heile spelet, også når scenene blir bytte. Difor kan alle skript skrive `Sound.play("hit")`, og musikken hakkar ikkje. Lista over autoloads ligg i **Project Settings > Globals**.

Musikk og effektar går på kvar sin **bus**, som kanalar på eit miksebord. Vala frå menyen blir lagra i `user://settings.cfg`, ei mappe Godot held av til spelet på maskina.

Musikken er skriven som tekst i `tools/lag_lyd.py`, til dømes `D5:1 F5:1 A5:2` (tone og lengd i åttandedelar). Endre tonane, køyr skriptet, og høyr resultatet.

### Lagring
`scripts/highscores.gd` lagrar rekordlista som JSON i `user://highscores.json`. `user://` peikar til ulike stader:

| Utgåve | Stad |
|---|---|
| Mac | `~/Library/Application Support/Godot/app_userdata/Snjofokk/` |
| Windows | `%APPDATA%\Godot\app_userdata\Snjofokk\` |
| Nettlesar | IndexedDB i nettlesaren. Slettar du nettstaddata, forsvinn lista |

Kvar maskin og nettlesar har altså si eiga liste. All lagring går gjennom `entries()` og `add()`, så ei felles liste på nett kan setjast inn der seinare.

### Byte av scene
Menyen og spelet er kvar si scene. `change_scene_to_file()` slettar den gamle og lastar den nye. `static var practice_boss` høyrer til klassen og ikkje noden, så verdien overlever bytet.

### Grupper
Ei **gruppe** er ein merkelapp på nodar, som ein CSS-klasse. Vedstablane er i gruppa `breakable`, så eksplosjonane veit kva dei kan knuse.

### Koordinatar
(0, 0) er øvst til venstre, og **y aukar nedover**. Opp er difor `Vector2(0, -1)`.

### Pikselgrafikk
Spelet blir teikna i 224×256 og skalert opp med heile tal. Filteret er «Nearest», så pikslane blir skarpe.

## GDScript for JS- og Python-folk

| GDScript | Tilsvarar |
|---|---|
| `var x := 5` | Variabel der typen blir utleidd, som `let x = 5` i TypeScript |
| `func f(a: int) -> void:` | `def f(a: int) -> None:` i Python |
| `$Sprite2D` | `querySelector` for barnenodar |
| `@export var speed` | Variabel du kan endre i Inspector i editoren |
| `extends Area2D` | Arv; skriptet er sjølve noden |
| `func(x): return x * 2` | `x => x * 2` i JS |

Innrykk styrer blokker, som i Python.

## Test og grafikk

```sh
godot --headless --import                              # første gong, etter kloning
godot --headless --fixed-fps 60 --script tests/test_game.gd
godot --headless --fixed-fps 60 --script tests/test_boss.gd
godot --headless --fixed-fps 60 --script tests/test_menu.gd
godot --headless --fixed-fps 60 --script tests/test_upgrades.gd
godot --headless --fixed-fps 60 --script tests/test_level2.gd
godot --headless --fixed-fps 60 --script tests/test_figure.gd
godot --headless --fixed-fps 60 --script tests/test_highscores.gd
godot --headless --fixed-fps 60 --script tests/test_effects.gd
godot --headless --fixed-fps 60 --script tests/test_reactions.gd
godot --headless --fixed-fps 60 --script tests/test_gamepad.gd
godot --headless --fixed-fps 60 --script tests/test_online.gd
godot --headless --fixed-fps 60 --script tests/test_story.gd
godot --headless --fixed-fps 60 --script tests/test_level3.gd
godot --headless --fixed-fps 60 --script tests/test_language.gd
python3 tools/lag_grafikk.py                           # krev Pillow
python3 tools/lag_brett3.py    # grafikken til brett 3
python3 tools/lag_nisse.py                             # krev Pillow
python3 tools/lag_lyd.py
```

`--fixed-fps 60` lèt testane køyre så fort maskina klarer, i staden for i sanntid.

## Eksportere spelet

```sh
tools/eksporter.sh            # alle tre
tools/eksporter.sh web        # berre éi: mac, windows eller web
```

Resultatet hamnar i `build/`, som ikkje er med i git. Skriptet krev eksportmalane til same Godot-versjon: **Editor > Manage Export Templates**. Oppsettet ligg i `export_presets.cfg` (**Project > Export** i editoren).

| Utgåve | Fil | Merk |
|---|---|---|
| Mac | `build/Snjofokk-mac.zip` | Apple Silicon og Intel. Ikkje notarisert, sjå under |
| Windows | `build/Snjofokk-windows.zip` | 64-bit, éi `.exe`-fil. Ikkje signert |
| Nettlesar | `build/Snjofokk-web.zip` | Pakk ut på ein nettstad, eller last opp på itch.io |

Mac og Windows åtvarar mot spelet fyrste gong, fordi det ikkje er signert med eit betalt utviklarsertifikat:

- **Mac:** Prøv å opne appen, gå til **Systeminnstillingar > Personvern og sikkerheit**, og vel **Opne likevel**.
- **Windows:** Vel **Meir informasjon > Køyr likevel**.

Nettutgåva må køyre frå ein webtenar, ikkje ved å dobbeltklikke på fila:

```sh
python3 -m http.server 8000 --directory build/web
```

### Automatisk publisering

`.github/workflows/pages.yml` køyrer ved kvar push til `main`: testar spelet, byggjer nettutgåva og legg ho på GitHub Pages. Feilar ein test, blir ingenting publisert, og den gamle utgåva blir liggjande.

Det må slåast på éin gong i repoet på GitHub: **Settings > Pages > Source: GitHub Actions**.

### Ny utgiving av Mac- og Windows-appane

`.github/workflows/utgiving.yml` lagar ei utgiving under **Releases** når du pushar ein versjonstagg:

1. Commit og push endringane som vanleg.
2. Høgreklikk på committen under **History** i GitHub Desktop, vel **Create Tag** og skriv til dømes `v1.1`.
3. Trykk **Push origin** ein gong til.

GitHub testar spelet, set versjonsnummeret, byggjer appane og publiserer dei. Commit-meldingane sidan førre versjon blir lista opp i teksten, og resten av teksten ligg i `.github/utgivingstekst.md`.

Oppsettet av Godot og testane er felles for begge arbeidsflytane, og ligg i `.github/actions/klargjer`.

## Vegen vidare

- [x] Nissen går og kastar
- [x] Autoskrolling og hindringar
- [x] Fyrste fiende, treff, liv og poeng
- [x] Fleire fiendar: pakkedronar og robotnissar
- [x] Oppgraderingar, kjempesnøball og pause
- [x] Boss: Direktør Rabatt, med stoppa skrolling
- [x] Lyd, musikk og meny
- [x] Brett 2: Gåvelageret, med samleband og Overpakkaren
- [x] Brett 3: Feberdraumen, med Omgangssjuka
- [x] Engelsk utgåve
