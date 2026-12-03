# Gångertabellen

En macOS-app för att träna huvudräkning i multiplikationstabellerna 3–15. Kören på Kungsholmens
gymnasium övar stämmor, Lisa dirigerar och Alve svävar förbi ibland. Du får XP, combos, nivåer,
streaks, prestationer och teman, och appen lägger repetitionerna där du behöver dem
(Leitner-lådor, där a×b och b×a räknas som samma fakta).

Allt körs lokalt. Ingen inloggning, ingen server och ingen spårning.

<p>
  <img src="Docs/dela-story-9x16.png" width="260" alt="Delningsbild i formatet 9:16 med resultat från en Sprint">
  <img src="Docs/dela-inlagg-4x5.png" width="300" alt="Delningsbild i formatet 4:5 från dagens utmaning">
  <img src="Docs/dela-appen.png" width="300" alt="Kort med QR-kod för att dela appen">
</p>

Bilderna ovan är riktiga delningsbilder, renderade av appen själv (se *Uppdatera skärmdumparna*).

## Lägen

| Läge | Kortkommando | Vad |
|---|---|---|
| Träning | ⌘1 | Fritt tempo, frågorna väljs efter dina Leitner-lådor |
| Sprint | ⌘2 | Så många rätt som möjligt på 60 sekunder |
| Överlevnad | ⌘3 | Tre liv, fortsätt tills de är slut |
| Daglig utmaning | ⌘4 | Samma 20 frågor för alla, styrt av dagens datum |

Övriga kortkommandon: Enter skickar svar, Esc avbryter, ⌘⇧L ljud av/på, ⌘⇧S delar resultatet.

## Krav

- macOS 14 Sonoma eller senare (Apple Silicon eller Intel)
- För att bygga själv: Xcode 16 eller senare, **eller** bara Command Line Tools (`xcode-select --install`)

## Installera

1. Gå till **[senaste versionen](https://github.com/EgPhi/gangertabellen/releases/latest)** och klicka på
   `Gangertabellen-1.0.0.dmg` under **Assets** längst ner för att ladda ner.
   (Direktlänk: [Gangertabellen-1.0.0.dmg](https://github.com/EgPhi/gangertabellen/releases/download/v1.0.0/Gangertabellen-1.0.0.dmg).
   På repots startsida hittar du samma sak under **Releases** i högerspalten.)
2. Öppna dmg-filen och dra **Gangertabell** till **Program**.
3. Starta appen.

### Om macOS säger att appen inte kan öppnas

Releaser som byggs utan Apple Developer ID är bara ad hoc-signerade. Gatekeeper stoppar dem
första gången med meddelandet *"Apple kunde inte verifiera att 'Gangertabell.app' är fri från
sabotageprogram …"*. Så här öppnar du den:

1. Klicka **Klar** i dialogen (inte "Flytta till papperskorgen").
2. Öppna **Systeminställningar > Integritet och säkerhet** och scrolla ner till **Säkerhet**.
3. Klicka **Öppna ändå** vid Gangertabell.app och bekräfta med lösenord eller Touch ID.
4. Klicka **Öppna** i nästa dialog.

På macOS 14 Sonoma räcker det också att högerklicka på appen och välja **Öppna**. Från macOS 15
fungerar bara vägen via Systeminställningar.

Vill du hellre använda Terminal kan du ta bort karantänmärkningen (gör det bara med filer du litar på):

```bash
xattr -dr com.apple.quarantine /Applications/Gangertabell.app
```

Det behövs bara första gången. Releaser som har signerats och notariserats (se *Släppa en ny
version*) öppnas direkt.

## Dela

### Dela ett resultat

På resultatskärmen finns **Dela resultat** (⌘⇧S). Appen gör en bild med läge, antal rätt,
snabbaste svar, längsta combo, nivåtitel, streak, en slumpad rolig rad, temats färger och
ordgrafik, en utmaning ("Slå mig i …") och en QR-kod till nedladdningssidan.

- **Format**: 9:16 (1080×1920, för stories och reels) eller 4:5 (1080×1350, för inlägg).
  I 9:16 ligger ingen text i de översta och nedersta 15 %, där apparna lägger sina egna knappar.
- **Ny rolig rad** (⌘R) slumpar en ny rad. **Byt format** (⌘F) växlar mellan 9:16 och 4:5.
- **Dela…** öppnar macOS delningsmeny (Meddelanden, Mail, AirDrop m.fl.).
- **Skicka till mobilen** skickar bilden med AirDrop.
- **Spara till Bilder** lägger bilden i Bilder-appen (macOS frågar om lov första gången; appen
  får bara lägga till bilder, aldrig läsa dem). Med iCloud-bilder dyker den upp i telefonen.
- **Kopiera bild** (⌘⇧C) och **Spara som fil…** (PNG).

TikTok, Snapchat och Instagram har inga Mac-appar som tar emot delningar. Skicka bilden till
mobilen med AirDrop eller Bilder och lägg upp den därifrån.

### Dagens rutnät

Efter en daglig utmaning kan du kopiera ett textrutnät att klistra in i en chatt:

```
Gångertabellen · Daglig utmaning 2026-12-03
18/20 rätt · längsta combo 11
🟩🟩🟩🟥🟩
🟩🟩🟩🟩🟩
🟩🟩🟥🟩🟩
🟩🟩🟩🟩🟩
Samma 20 frågor för alla idag. Slå mig: https://github.com/EgPhi/gangertabellen/releases/latest
```

### Dela appen

Menyn **Gångertabellen > Dela appen med en vän…** visar en QR-kod och länken till
nedladdningssidan, med **Kopiera länk** och **Dela…**.

Länken finns på ett ställe: `AppConfig.repositoryURL` i `Gangertabell/App/AppConfig.swift`.
Gör du en egen version (fork) byter du den mot ditt eget repo.

### Integritet

Ingenting skickas någonstans förrän du själv väljer en delningsväg. Bilden innehåller bara
siffrorna från passet, din nivåtitel och streak. Inget namn, ingen e-post, ingen enhetsinfo.

## Bygga från källkod

### Med Xcode

1. Öppna `Gangertabell.xcodeproj` (Xcode 16 eller senare; projektet använder synkroniserade mappar).
2. Välj schemat **Gangertabell** och *My Mac*, tryck **⌘R**.
3. Tester: **⌘U** (Swift Testing).

Appen signeras med "Sign to Run Locally", så inget utvecklarkonto behövs.

```bash
xcodebuild -project Gangertabell.xcodeproj -scheme Gangertabell -destination 'platform=macOS' test
```

### Utan Xcode (bara Command Line Tools)

```bash
./scripts/build-local.sh --open
```

Appen byggs och installeras i `~/Applications/Gangertabell.app`. Kör skriptet igen efter ändringar,
till exempel i JSON-filerna. Skriptet ersätter `@State` med en enkel motsvarighet i
`scripts/LocalStateShim.swift`, eftersom SwiftUI-makrot bara följer med Xcode.

Data sparas i `~/Library/Application Support/Gangertabell/data.json`.

### Uppdatera skärmdumparna

Bilderna i `Docs/` renderas med samma kod som delningsfunktionen:

```bash
~/Applications/Gangertabell.app/Contents/MacOS/Gangertabell --render-docs Docs
```

## Släppa en ny version

### Lokalt

```bash
APP_VERSION=1.0.0 ./scripts/build-release.sh
```

Skriptet bygger Release (med `xcodebuild` om Xcode finns, annars via `build-local.sh`) och lägger
`Gangertabellen-1.0.0.zip`, `.dmg` och en `.sha256`-fil i `dist/`.

Signering och notarisering körs bara om miljövariablerna finns, annars hoppas de över:

| Variabel | Vad |
|---|---|
| `DEVELOPER_ID_APPLICATION` | Namnet på ditt Developer ID Application-certifikat i nyckelringen |
| `NOTARY_KEYCHAIN_PROFILE` | Profil sparad med `xcrun notarytool store-credentials`, **eller** … |
| `NOTARY_APPLE_ID`, `NOTARY_TEAM_ID`, `NOTARY_PASSWORD` | … Apple-ID, team-ID och app-specifikt lösenord |

### Med GitHub Actions

`.github/workflows/release.yml` körs när du pushar en tagg som börjar med `v`:

```bash
git tag v1.0.0
```

```bash
git push origin v1.0.0
```

Arbetsflödet kör testerna, bygger med skriptet ovan och skapar en release med zip- och dmg-filen.
För signerade releaser lägger du in `DEVELOPER_ID_CERT_P12` (base64 av .p12-filen),
`DEVELOPER_ID_CERT_PASSWORD`, `DEVELOPER_ID_APPLICATION` och notariseringsuppgifterna som
secrets i repot.

## Struktur

```
Gangertabell/
  App/          @main, menyer, kortkommandon, AppConfig (repo-länken)
  Models/       FactKey, Question, FactStat, GameMode, AppData (Profile, AppSettings, SessionRecord)
  Engine/       QuestionGenerator, LeitnerScheduler, ScoreCalculator, LevelSystem,
                StreakTracker, AchievementEngine, CommentProvider, SeededGenerator
  Services/     PersistenceStore (JSON), SoundPlayer (systemljud)
  Sharing/      Delningsbild, QR-kod, rendering, delningsvägar, textrutnät
  Theme/        Theme, ThemeDefinition, hex-färger
  ViewModels/   AppState (central), SessionViewModel (ett pass), StatsViewModel
  Views/        Hem, pass, resultat, delning, heatmap, statistik, prestationer, butik, inställningar
  Resources/    comments.json, achievements.json, themes.json, WordArt.swift   <- redigera här
GangertabellTests/
Config/         Entitlements (Bilder-behörighet)
scripts/        build-local.sh, build-release.sh
Docs/           Skärmdumpar till README
```

## Redigera innehållet (JSON)

### Kommentarer

Redigera `Gangertabell/Resources/comments.json`.

- Huvudkategorier (minst 40 var): `correct`, `wrong`, `combo`, `personalBest`, `streakKept`,
  `streakBroken`, `sessionStart`, `sessionEnd` och `share`.
- Lisa: `lisa.<kategori>`, t.ex. `lisa.wrong`. Slumpas ihop med huvudkategorin.
- Alve: `alve.random` (ungefär var 40:e svar), `alve.levelUp` och `alve.streak` (streak på minst 5 dagar).
  Visas i hörnet med den svävande figuren.
- `{x}` ersätts med combomultiplikatorn, `{tabell}` (bara i `alve.random`) med en tabell ur frågan.
- I `share` (de roliga raderna på delningsbilden) finns: `{rätt}`, `{antal}`, `{combo}`, `{läge}`,
  `{nivå}`, `{streak}` och `{snabbast}`.

Testet `ResourceFileTests` kontrollerar antal, dubbletter, okända nycklar och platshållare.

### Ordgrafik

Lägg till en `WordArt` i `Gangertabell/Resources/WordArt.swift` och ange tillfällen
(`.start`, `.levelUp`, `.personalBest`). Använd ASCII eller box/blocktecken så att raderna linjerar.
Ett tema kan peka ut sin egen ordgrafik med `"wordArt": "<id>"` (visas på delningsbilden).

### Prestationer

Lägg till ett objekt i `Gangertabell/Resources/achievements.json`:

```json
{ "id": "unikt-id", "name": "Namn", "description": "Beskrivning.", "icon": "sf.symbol.name",
  "condition": { "type": "bestCombo", "value": 15 } }
```

`icon` är ett SF Symbols-namn. Tillgängliga villkorstyper (se `Engine/AchievementEngine.swift`):

| type | betyder |
|---|---|
| `totalCorrect` | totalt antal rätt ≥ value |
| `totalSessions` | antal pass ≥ value |
| `streakDays` | längsta streak ≥ value dagar |
| `bestCombo` | bästa combo ≥ value |
| `sessionAfterHour` | pass avslutat kl. value eller senare (eller före 04) |
| `sessionBeforeHour` | pass avslutat mellan 04 och value |
| `perfectTable` | hela tabell value rätt utan fel i ett pass |
| `sessionsInDay` | pass samma dag ≥ value |
| `sprintScore` / `survivalScore` | rätt i slutförd Sprint/Överlevnad ≥ value |
| `dailyCompleted` / `dailyPerfect` | slutförda / felfria dagliga utmaningar ≥ value |
| `fastAnswers` | svar under 1,5 s ≥ value |
| `masteredFacts` | fakta i högsta Leitner-lådan ≥ value (max 91) |
| `themesOwned` | ägda teman inkl. Standard ≥ value |
| `level` | nivå ≥ value |
| `freezeUsed` | använda streak-frys ≥ value |
| `perfectSession` | slutfört pass med ≥ value frågor och noll fel |
| `sharedResults` | delade resultat ≥ value |

En ny *typ* av villkor kräver ett nytt `case` i `ConditionType` och en rad i `AchievementEngine.isSatisfied`.
Okända typer i JSON ignoreras i stället för att krascha.

### Teman

Lägg till ett objekt i `Gangertabell/Resources/themes.json`. Utelämnade färger ger systemfärger.

```json
{ "id": "fika", "name": "Fikarast", "description": "Kanel och kardemumma.", "price": 200,
  "colorScheme": "light", "font": "rounded",
  "background": "#FFF6EC", "surface": "#F3E3CF", "accent": "#A0522D",
  "text": "#3A2A1E", "secondaryText": "#7D6650", "correct": "#4E8B3A", "wrong": "#B83A2E" }
```

`colorScheme`: `light`, `dark` eller utelämnad (följer systemet). `wordArt`: valfritt id ur WordArt.swift. `font`: `default`, `rounded`,
`monospaced` eller `serif`. Höj `value` på achievementen `inredningsansvarig` om du vill att den
fortfarande ska kräva alla teman.

### Nivåer

Titlar och XP-gränser finns i `Engine/LevelSystem.swift`. Lägg till nya i slutet med stigande `minXP`.

## Spelregler i korthet

- **XP**: (10 + fartbonus 10/5/2 för < 1,5/3/5 s) × combo (x2 från 5 i rad, x3 från 10, x5 från 20).
- **Mynt**: XP/10 per pass, +5 för slutfört pass, +25 per ny prestation.
- **Leitner**: 5 lådor. Rätt och ≤ 4 s: upp en låda. Rätt men långsamt: kvar. Över 8 s: ner en.
  Fel: låda 1. Slumpvikt 16/8/4/2/1 per låda, 10 för aldrig övade, dubbel vikt när repetition är förfallen.
- **Streak**: en frys tjänas in var sjunde dag i rad (max 3), eller köps för 150 mynt.
- **Daglig utmaning**: seed = datumet (ÅÅÅÅMMDD) i SplitMix64, 20 unika fakta ur alla tabeller.

## Licens

MIT, se [LICENSE](LICENSE).
