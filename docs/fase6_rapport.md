# Everfall – sluttrapport for fase 6

Fase 6 er bygget videre på det eksisterende prosjektet. Ingenting fra fase 1–5 er fjernet,
kampen er fortsatt turbasert, og kameraet er det samme utzoomede isometriske kameraet.

## Hva som er laget

| Del | Innhold |
|---|---|
| 1. Frostheim | Snøby (nivå 20–40) med torg, byport, fakler, 6 innendørsrom (Ulfs våpen, Jernskjoldet, Brages smie, Solveigs urter, vertshuset Den frosne hjort, Jarlens langhus) og 12 personer. Veien går sør fra Greenvale. |
| 2. Villmark | Ravnedalen (10–19), Skyggenes skog (20–29), Frostfjellene (25–38) og De gamle ruinene (30–40), hver med stier, landemerker og egen stemning. |
| 3. Monstre og loot | 29 nye monstre med familier, egne angrep og egne modeller. Monsterets level bestemmes av området. Lootlister med materialer, utstyr og sjeldne drops. |
| 4. Gruve og boss | Den forlatte gruven og Gruvedypet med Gruvens herre (nivå 30): faser, ladet jordskjelv du kan forsvare deg mot, og hjelpere. |
| 5. Tempel og boss | Skyggetempelet og Den indre helligdommen med Den falne vokteren (nivå 40): skyggeskjold, mørkeregn og to faser. |
| 6. Utstyr og butikker | 235 nye gjenstander: utstyr nivå 10–40 for alle klasser og plasser med egne navn, 12 navngitte våpen, 4 klassesett og Gruveherrens arv, sjeldent tilbehør og effekter (frost, kritisk treff, magi, livstyveri, skadereduksjon, ekstra skade mot familier). 5 butikker i Frostheim selger bare nivå 20–40. |
| 7. Oppdrag | 13 nye oppdrag (19 totalt) med norsk dialog, ny måltype «besøk et sted» og oppdragskjeder fra Greenvale til templet. |
| 8. Kister | Seks typer (vanlig, sjelden, magisk, skjult, dungeon, boss), 29 kister. Bosskister dukker opp først når bossen er beseiret. Skjulte rom bak sprukne vegger i alle fire dungeonene. |
| 9. Test | Automatiske tester, navigasjonssjekk av alle steder, gammel lagring fra fase 5, web-eksport testet i Chromium på PC og mobil. |

## Ingen duplisering

- Kister markeres som åpnet og spillet lagres i samme steg. Innholdet trekkes med et frø
  basert på kisten og helten, så å laste inn på nytt gir aldri ny eller dobbel belønning.
- Bosskister kan åpnes én gang per seier (antall seire lagres).
- Oppdrag kan bare leveres inn én gang; belønningen lagres med en gang.
- Kjøp og salg i butikkene lagres med en gang.

## Testresultater

- `tests/battle_rules_test.gd`: 120 sjekker, 0 feil
- `tests/phase5_test.gd`: 100 sjekker, 0 feil
- `tests/phase6_test.gd`: 171 sjekker, 0 feil (steder, XP-kurve, monstre, balanse for alle
  klasser mot bossene, bosslagring, dungeoner, utstyr, effekter og sett, butikker, oppdrag, kister)
- Navigasjon: alle kampsirkler, personer, kister og innganger kan nås til fots
  (skjulte rom etter at veggen er åpnet).
- En lagring laget med fase 5-versjonen lastes riktig (nivå, gull, utstyr og oppdrag beholdes).
- Web-eksporten starter uten feil i nettleseren på PC og på mobil (liggende iPhone), og man
  kan fortsette spillet rett inn i Frostheim.

## Kjente begrensninger

- Grafikken er fortsatt laget av enkle former i kode (plassholdergrafikk).
- Når du kommer til et nytt sted, kan undertittelen et øyeblikk ligge over statuspanelet på
  smale mobilskjermer; den forsvinner etter noen sekunder.
- Bossbalanse: Magiker vinner rundt 70 % av simulerte kamper mot bossene på anbefalt nivå;
  de andre klassene vinner oftere. Bedre utstyr og drikker hjelper.
- Multiplayer er ikke laget (som avtalt).
