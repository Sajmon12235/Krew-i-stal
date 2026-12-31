# Krew i Stal

<img src="tytul.webp" width="600" alt="Krew i Stal">

<img src="ikona.png" width="160" alt="Ikona gry: zakrwawiony topór">

Mroczne action RPG 3D w stylu Diablo, grywalne w przeglądarce na komputerze i telefonie. Własny silnik WebGL 2, bez zewnętrznych bibliotek.

## Uruchomienie

**Najprościej:** pobierz `Siepacz.html` i otwórz go w przeglądarce. To cała gra w jednym pliku, działa bez serwera i bez internetu.

## Aplikacja na Androida

Projekt jest w katalogu `android/` (Android 8.0 lub nowszy). Gotowa aplikacja to [`KrewIStal.apk`](KrewIStal.apk). Nową buduje i testuje na emulatorze ręcznie uruchamiany przebieg GitHub Actions.

Aplikacja przy starcie porównuje swój numer z `wersja.json` na gałęzi `main` i sama pobiera nowszy `Siepacz.html`. Żeby wydać aktualizację gry: zmień pliki, uruchom `python3 build.py` i wyślij commit. Zapis gracza zostaje.

### Wersja z osobnymi plikami

`index.html` wczytuje pliki przez `fetch`, więc potrzebuje serwera HTTP (samo otwarcie `index.html` z dysku nie zadziała):

```
python3 -m http.server 8000
```

Potem otwórz http://localhost:8000.

## Świat

Gra zaczyna się na powierzchni, w Martwym Lesie: jest tu wioska z handlarzem, cmentarz, jaskinia, krąg kamieni i ruiny zamku. Cztery wejścia prowadzą pod ziemię:

- **Podziemia** (cmentarna kaplica, 4 piętra, od 1 poziomu): szkielety, ghule, rozdęci, tarczownicy i nekromanci
- **Jaskinie** (Mokre Skały na północy, 4 piętra, od 5 poziomu): pająki i ghule, a na dnie Arachnor, Król Pająków
- **Lochy** (ruiny zamku, 5 pięter, na ostatnim Król Kości, od 9 poziomu; po jego śmierci można schodzić bez końca): widma, tarczownicy, kaci i piekielne ogary
- **Otchłań** (brama w Zapomnianej Świątyni na południu, 5 pięter, od 15 poziomu; otwiera się po śmierci Króla Kości): oczy z palącym promieniem, golemy, czarty i Azgaroth, Pan Otchłani, który walczy w trzech fazach

Z każdego piętra da się wrócić schodami na powierzchnię, a gra pamięta najgłębsze odwiedzone piętro.

## Bohaterowie

- **Siepacz**: ork z dwoma toporami, bije na zmianę obiema rękami, a ciężkie ciosy zadaje oburącz.
- **Łuczniczka**: mroczna elfka z łukiem, walczy z dystansu. Model wyrzeźbiony od zera dla tej gry. Mniej życia, więcej trafień krytycznych.

- **Paladyn**: rycerz z mieczem i tarczą. Uświęca ziemię, razi nieumarłych światłem i leczy się modlitwą.

Każda postać ma osobny zapis.

## Sterowanie

| Klawisz | Działanie |
| --- | --- |
| WASD / klik | ruch |
| LPM / J | Cięcie / Strzał / Cięcie mieczem, buduje Furię |
| PPM / K | Rozłupanie / Przeszycie / Młot wiary |
| 1 / L | Miażdżenie / Gniew księżyca / Słup światła |
| Spacja | Szarża / Unik / Szarża wiary |
| 2 / R | Ryk krwi / Łaska lasu / Modlitwa |
| F (trzymaj) | blok tarczą; blok w ostatniej chwili odbija pociski, atak zza tarczy to uderzenie (paladyn) |
| Q | mikstura |
| E | użyj |
| I, C, M | ekwipunek, rozwój, mapa |

Na telefonie lewy kciuk prowadzi postać, prawy używa przycisków.

## Pliki

- `Siepacz.html`: cała gra w jednym pliku, tworzona poleceniem `python3 build.py`
- `index.html`: strona i style interfejsu
- `engine.js`: renderer, shadery, GLB, cząstki, dźwięk
- `world.js`: motywy pięter, generator podziemi, modele wrogów
- `surface.js`: las, wioska, zamek, jaskinie i lista podziemi
- `game.js`: walka, przedmioty, wrogowie, rysowanie sceny
- `heroes.js`: bohaterowie, umiejętności elfki, lot strzał
- `items.js`: modele 3D przedmiotów, miniatury, podgląd postaci
- `lobby.js`: bohaterowie przy ognisku, wybór i oglądanie postaci
- `ciosy.js`: cięcia bronią z góry na dół po skosie i smuga za ostrzem
- `intro.js`: film początkowy grany na żywo w grze
- `ui.js`: ekwipunek, handlarz, sterowanie, start gry
- `models.json`: model orka i efekty ataków (GLB w base64)
- `elf.json`: model elfki i efekty jej strzał
- `paladin.json`: model paladyna
- `demon.json`: model demonicznego rycerza
- `goblin.json`: model goblina
- `wilk.json`: model wilka z animacjami
- `krol.json`: model Króla Kości z animacjami (na podstawie projektu 3D autora gry)
- `krol_pajakow.json`: model Króla Pająków z teksturami (na podstawie projektu 3D autora gry)
- `ruiny.json`: ruiny obozowiska (miejsce startu i lobby)
- `stwory.js`: wrogowie z głębin (modele, ruch, zachowanie) i ciosy strażników pięter
- `krainy.js`: dalsze miejsca głównej mapy i wilki
- `ziemia.webp`: tekstury trawy, drogi, ściółki, bruku i skały
- `muz_boss.mp3`, `muz_walka.mp3`, `muz_lochy.mp3`, `muz_las.mp3`: muzyka z OpenGameArt (autorzy niżej)
- `muz_jaskinie.mp3`, `tlo_*.mp3`: muzyka jaskiń i odgłosy otoczenia (własne kompozycje, nagrane instrumentami z banku TimGM6mb, Tim Brechbill, GPL-2)
- `dzwieki.json`: odgłosy walki, łupów, kroków, pękających beczek i umierających wrogów (własne, MP3 w base64)
- `Elf_*.mp3`: dźwięki łuczniczki

## Autorzy muzyki

- Bossowie: [„Colossal Boss Battle Theme”](https://opengameart.org/node/20947), Music by Matthew Pablo, https://www.matthewpablo.com, licencja [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Zmiany: głośność i zapis pętli.
- Walka: „Epic Boss Battle”, Juhani Junkala (SubspaceAudio), CC0
- Lochy: [„Dungeon Ambience”](https://opengameart.org/content/dungeon-ambience), yd, CC0
- Las i lobby: [„Cathedral in the forest”](https://opengameart.org/node/143245), congusbongus, CC0

## Autorzy modeli

Paladyn (od 2.9) i Demoniczny Rycerz (od 3.0) w wersji Godot: modele z Meshy AI, zmienione (podział na części, szkielet, animacje).

Paladyn w wersji przeglądarkowej: ["The Forgotten Knight"](https://sketchfab.com/3d-models/the-forgotten-knight-d14eb14d83bd4e7ba7cbe443d76a10fd), autor dark_igorek, licencja [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Model zmieniony: uproszczona siatka, nowy szkielet i animacje, połączone tekstury, usunięta podstawka z różami.

Goblin: ["[Rigged] Goblin - Dark Fantasy Creature"](https://sketchfab.com/3d-models/rigged-goblin-dark-fantasy-creature-afa5acde50cf48eeb9c0150be7688720), autor Anton 3D, licencja [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Model zmieniony: uproszczona siatka, nowy szkielet, dodane animacje i przepaska.

Wilk: ["Midium poly Wolf animal 3D model free"](https://sketchfab.com/3d-models/midium-poly-wolf-animal-3d-model-free-fdf0a7577fbf4d91b12f820b81f375ec), autor iRahulRajput, licencja [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Model zmieniony: uproszczona siatka, nowa tekstura w chłodniejszych barwach, dodany szkielet i animacje.

Demoniczny rycerz: ["DRAGON NEMESIS // The Infernal Wyrm"](https://sketchfab.com/3d-models/dragon-nemesis-the-infernal-wyrm-e2d20f8953f244bdb9df97e1b5ae1f1c), autor 6 (Atahan3D), licencja [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Model zmieniony: nowy szkielet i animacje, miecz jako osobny przedmiot, rozjaśnione tekstury.

Zapis gry trafia do `localStorage` przeglądarki.
