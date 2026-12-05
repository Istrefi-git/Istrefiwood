# Everfall – sluttrapport for fase 7

Fase 7 bygger videre på det eksisterende prosjektet. Ingen fungerende systemer er
erstattet: butikkvinduet, inventaret, utstyret, lagringen og kampen er utvidet, ikke
byttet ut. All handel skjer mellom spilleren og personene i spillet. Det finnes ingen
nettfunksjoner, ingen handel mellom spillere, intet auksjonshus og ingen servere.

## Hva som er laget

| Del | Innhold |
|---|---|
| 1. Butikker | Ett felles butikksystem for alle butikker. Greenvale har fått fire handelsfolk på torget: Våpenhandler Torstein, Rustningsmaker Ragna, Urtekone Liv og Smed Halvard. Hver vare viser ikon, beskrivelse, sjeldenhet, nivåkrav, klasser, stats, pris og gullet ditt. Du får et bekreftelsesvindu før hvert kjøp, og med full sekk trekkes det aldri gull. Bedre varer vises grået ut med «Låses opp på nivå X». Greenvale selger ingenting over nivå 15. |
| 2. Økonomi | Gull brukes bare ett sted i koden (`spend_gold`) og kan aldri bli negativt. Du får gull fra monstre, oppdrag, bosser, kister, salg og ved å utforske et nytt område første gang. Kjøp og salg gir alltid tap, og alle handler lagres med en gang. |
| 3. Materialer | 14 materialer i tre nivåer, hvert med eget ikon, navn, beskrivelse og sjeldenhet. Goblins gir goblinøre og treverk, ulver pels og tenner, gruvemonstre jernmalm, magiske monstre krystaller, og bosser relikvier og sjeldne materialer. Kistene gir materialer etter type. Alle sjanser ligger i data. Materialene stables og lagres. |
| 4. Crafting | 80 oppskrifter hos smeden (Smi) og alkymisten (Brygg), i 13 kategorier. Alle fire klasser har egne våpen og rustninger. Menyen viser kjente og låste oppskrifter, hva du får (med sammenligning mot det du har på deg), materialer du har og mangler, og prisen i gull. Smi-knappen er av til alt er på plass, og du får en liten animasjon når noe lages. Oppskrifter læres ved nivå, oppdrag, bossbeseiring, kister og kjøp hos handelsfolk, og lagres for alltid. |
| 5. Oppgradering | Alt utstyr kan oppgraderes fra +0 til +10 hos smeden. Trinnene gir små økninger på +1–3, større på +4–6, sterke på +7–9 og det største hoppet på +10. Hvert trinn koster gull og materialer, og prisen stiger. Det lykkes alltid: ingenting går i stykker, og ingenting går ned. Vinduet viser stats nå og etter neste trinn side om side, og materialene du har og mangler. |

## Hvordan det henger sammen

- **Butikkene** (`shop_catalog.gd`) er rene data:
  - Varer, nivå for opplåsing og «stasjon» (`smed` eller `alkymist`).
  - Smedene får fanene *Smi* og *Oppgrader*, alkymistene får *Brygg*.
  - Halvard i Greenvale kan smi opp til nivå 25. Brage i Frostheim kan alt.
- **Oppgradert utstyr** er sin egen gjenstand med id `<id>+N`, for eksempel
  `kriger_vapen_25+3`.
  - Den bygges når den trengs.
  - Den følger derfor med av seg selv i sekken, når du tar den på og av, i lagringen,
    i sammenligninger og i salgsprisen.
  - Ikonet viser «+N» i gull, og navnet slutter på «+N».
  - Utstyr på +7 eller mer gløder på figuren.
- **Drikker:** Kampknappene teller alle helse- og manadrikker. Spillet velger den
  svakeste drikken som er nok til å fylle opp, og ellers den sterkeste.
- **Eliksirer** varer i 3 kamper (de sterke i 5). De vises i inventaret og i kampens
  logg, og lagres.
- **Oppskriftsruller** brukes fra inventaret («Les») eller direkte i smie-vinduet.
  - Du kan ikke kjøpe en rull for en oppskrift du allerede kan.
  - Eldre lagringer får automatisk oppskriftene fra oppdrag og bosser de allerede
    har fullført.

## Ingen duplisering og ingen tap

- Kjøp:
  - Gullet trekkes først.
  - Får varen ikke plass i sekken, settes gullet tilbake med en gang.
  - Bekreftelsesvinduet godtar bare ett trykk.
- Salg: Legendariske og mytiske ting må bekreftes to ganger. Utstyr du har på deg,
  vises ikke i salgslisten. Oppdragsgjenstander kan ikke selges.
- Crafting:
  - Alt sjekkes før noe trekkes.
  - Raske dobbeltklikk kan ikke lage to.
  - Et materiale brukes aldri mer enn du har.
- Oppgradering:
  - Alt sjekkes først.
  - Gjenstanden blir liggende der den var, i sekken eller på deg.
  - Å selge oppgradert utstyr gir aldri igjen mer enn oppgraderingen kostet.
- Alle handler, all crafting og alle oppgraderinger lagres med en gang. Å laste inn
  et eldre øyeblikk kan derfor ikke gi noe to ganger.

## Testresultater

| Testfil | Sjekker | Feil | Innhold |
|---|---|---|---|
| `tests/battle_rules_test.gd` | 119 | 0 | |
| `tests/phase5_test.gd` | 99 | 0 | |
| `tests/phase6_test.gd` | 187 | 0 | Frostheim har fått skjold i rustningsbutikken og flere varer hos Brage, så antallet varer i testen er oppdatert. |
| `tests/phase7_test.gd` | 154 | 0 | Se under. |

`tests/phase7_test.gd` sjekker:
- Butikkene i Greenvale og plasseringen av handelsfolkene.
- Kjøp, også med full sekk og for lite gull.
- Salg.
- At gull aldri blir negativt.
- Materialer og drops.
- Eksempeloppskriftene.
- Smiing, brygging og smelting.
- Låste oppskrifter og opplåsing av dem.
- Oppgradering +1 til +10.
- At oppgraderinger lagres.
- Drikker i kamp.
- Eliksirer.
- Utforskingsgull.

I tillegg:
- **Skjermbilder** av kjøp, bekreftelse, smiing, brygging og oppgradering (også et
  våpen på +6), og av de nye handelsfolkene i Greenvale.
- **Web-eksporten** starter uten feil i Chromium på PC og mobil, med en lagring fra
  fase 6.

## Kjente begrensninger

- Spesifikasjonen ble kuttet midt i del 5.4 («Bruk tydelig visuell sammenl…»). Jeg
  har tolket det som en tydelig visuell sammenligning av stats før og etter
  oppgraderingen, og laget det slik.
- Det finnes ingen reparasjon hos smeden. Utstyret har ingen slitasje i dag, så
  reparasjon ville krevd et helt nytt holdbarhetssystem. Det passer ikke enkelt inn,
  så jeg har latt det være, slik spesifikasjonen åpner for.
- Grafikken er fortsatt laget av enkle former i kode.
