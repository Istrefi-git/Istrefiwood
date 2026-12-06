# Everfall – sluttrapport for fase 8

Fase 8 bygger videre på det eksisterende prosjektet. Ingen fungerende systemer er
erstattet. Områdesystemet, dialogsystemet, kampen, lagringen og HUD-en er utvidet,
ikke byttet ut. Alt er fortsatt enspiller.

## Hva som er laget

| Del | Innhold |
|---|---|
| 1. Monstre innendørs | Ingen kampsirkler i landsbyer, på veier eller i åpent landskap. Alle 52 kampsirkler fra før finnes fortsatt, med samme monster, nivå, loot og XP, men nå i 13 tematiske kampområder som du går inn i som et hus. Bossene står alene i egne bossrom med en kort introduksjon når du går inn. |
| 2. Opplæring | Nye karakterer møter Eventyrer Rune i Greenvale. Han kommer bort til deg og byr på «Fortsett opplæringen» eller «Hopp over». Ti korte steg der du får prøve hver ting selv. Opplæringen vises én gang, og fremgangen lagres. Gamle karakterer tvinges ikke gjennom den. Du kan starte den på nytt fra menyen eller ved å snakke med Rune. |
| 3. Verdenskart | Et illustrert kart over alle steder i spillet. Du åpner det med Kart-knappen eller M. Trykk på et sted for å se navn, type, beskrivelse, anbefalt nivå, vanskelighetsgrad, viktige steder, kampområder og monstre. Steder du ikke har funnet, ligger i tåke. En markør viser hvor du er, helt ned til dungeonen. Kartet kan zoomes og flyttes med mus, tastatur og fingre. |

## Kampområdene

| Område | Ligger i | Nivå | Boss |
|---|---|---|---|
| Vokterens kammer | Skogvokterens lund | 10 | Skogvokter |
| Goblinleiren → Grimtanns hall | Ravnedalen | 10–19 | Grimtann |
| Ulvehulen → Gråpels' hi | Ravnedalen | 10–16 | Gråpels |
| Røverskjulet | Ravnedalen | 13–15 | – |
| Skyggehulen | Skyggenes skog | 20–25 | – |
| Det glemte tempelet | Skyggenes skog | 23–29 | – |
| Isgrotten | Frostfjellene | 25–35 | – |
| Trollgruven | Frostfjellene | 27–36 | – |
| Isdragens reir | Frostfjellene | 38 | Isdrageunge |
| Ruinhallen | De gamle ruinene | 30–37 | – |
| Runekrypten | De gamle ruinene | 32–40 | – |

Ulvene som stod i lunden, er flyttet inn i Ulvehiet. Dungeonene fra fase 6 (gruven,
skyggetempelet og helligdommen) er som før.

## Hvordan det henger sammen

- **AreaManager / DungeonManager:** `area_registry.gd` samler områdene fra `.tres`,
  `area_catalog.gd` og den nye `combat_area_catalog.gd`. Inngangene bruker samme
  system som husene. Nivåteksten på en inngang tar med alt som ligger innenfor.
- **TutorialManager:** `tutorial.gd` (noden), `tutorial_state.gd` (tilstanden i
  flaggene), `tutorial_catalog.gd` (stegene som data) og `guide.gd` (Rune). Spillet
  sier fra med `GameState.note_tutorial(...)` når du kjemper, åpner inventaret,
  handler, smir eller åpner kartet.
- **WorldMapManager / DiscoveryManager:** `world_map.gd` (vinduet), `world_map_view.gd`
  (tegning, zoom og panorering), `world_map_catalog.gd` (plassering og landskap) og
  `discovery.gd`. All annen informasjon leses fra områdedataene, så kartet følger
  spillet av seg selv.
- **Lagring:** Opplæringen, oppdagede steder og hvor du er, lagres i karakterens flagg
  og i den vanlige lagringen. Gamle lagringer fungerer og viser stedene de allerede
  har besøkt.

## Testing

- `tests/phase8_test.gd`: 136 sjekker, 0 feil. Testene dekker:
  - at det ikke finnes monstre ute, og at alle monstrene finnes inne;
  - innganger og utganger, bossrom og opplæringen;
  - kartet: alle steder, oppdaging, spillermarkør, lås, zoom, panorering og lukking.
- Fase 3 til 7 (`battle_rules_test`, `phase5_test` til `phase7_test`): 0 feil.
- Navmesh-sjekk: alle mål kan nås i alle nye områder og i villmarkene.
- Hele opplæringen er spilt gjennom fra steg 0 til ferdig.
- Webeksport testet i Chromium på PC (1280×720) og på mobil (iPhone 13 liggende). Kartet
  åpnes med M og med Kart-knappen, og det kom ingen feil i konsollen.
