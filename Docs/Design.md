# NOYRO — Designentwurf für iOS 26+

> Gemini 4 Neon, mittlere Denkstufe. Die [README](../README.md) beschreibt den ausgelieferten Stand. Entwurfsoptionen wie Live Activities, Magic Link und iCloud sind nicht Teil dieses Builds. Die App nutzt Supabase mit E-Mail und Passwort.

> **Status:** Designgrundlage und Optionen für spätere Ausbaustufen
> **Zielplattform:** Natives SwiftUI, **iOS 26+**, Liquid Glass Architecture
> **Sprache:** Deutsch (primär), vorbereitet für Lokalisierung
> **Marken-Assets:** `Brand/Icon.svg` (`#FFEE00` Monogramm-N mit negativem Haken), `Brand/Logo.svg` (`NOYRO®` Wortmarke)
> **Scope:** Ausschließlich Design-Spezifikation — keine Code-Implementierung.

---

## 0. Recherche-Status & Ehrliche Quellenlage

Um volle Transparenz zu wahren, werden alle genutzten Quellen sowie Tool-Grenzen explizit dokumentiert:

### 0.1 Refero- & Mobbin-Recherche (via `Docs/References.md`)
- Die parallele Recherche mit **je 5 Refero- und 5 Mobbin-iOS-Screens pro Bereich (26 Gruppen, 260 Sichtungen einschließlich Mehrfachnutzung + 1 Flow + 3 Refero-Stile)** liegt vollständig in [`Docs/References.md`](References.md) vor. Die Hauptgruppen flossen in den Entwurf ein, weitere Details in die Umsetzung.
  - **Refero-Stile:** *Todoist* („folded paper optimism“ für freie, warme Flächen und Graphit), *Doo* (vereinzelte weiche Formen), *Endel* (feine Signal-Linien einer Fokus-Grafik).
  - **Screen-Gruppen (`Docs/References.md`):** `today` (Structured, Insight Timer, Tiimo), `ring` & `focus` (FocusPomo, TIDE, Tiimo, Toggl Track, Numo, Mindllama), `progress` (GrowPal, Lifesum, Blinkist, Strava), `inbox` & `history` (Superlist, Todoist, Amie, Slack, Lloyds), `add` / `dates` / `steps` / `chips` (Asana, ClickUp, Todoist, Partiful, Numo, Tiimo, Open, Happier, Apple Podcasts, Calm), `empty` (Rise, Fabric, Asana), `tabs` (Jobber, X, Wispr Flow, Fixtured), `intro` (Skip, Headspace, mymind), `settings` & `notification` (Amie, bless., LookUp, Cal AI, Tiimo, UNHINGED), `delete` (Refero Flow 7787, Copilot, Runna), `pay` (Sunlitt, (Not Boring) Calculator, ChatGPT, CARROT Weather), `login` (Cosmos, Speak, Clue), `widgets` & `widget` (Google Calendar, BitePal, ChatGPT, Brick, Structured, Todoist, Tiimo).

### 0.2 Weitere ausgewertete Primärquellen
1. **Nutzer-Discovery (77 Reddit-Threads, 2024–2026):** `9b87df26-640b-4326-a312-b6d587dfad2e-15fe04b0-06e0-419d-9203-2766724f9f39-md.md`
   *Kernbelege:* „Three Things List“ (r/adhdwomen, 308 Upvotes), „To-Do-App-Friedhof“ & 14-Tage-Retention-Hürde, Zero-Shame-Prinzip (Finch), Zeitblindheit & „nur das Nächste“ (Tiimo/Marvin), Frust über Abo-Paywalls, Setup-Rabbit-Holes und rote Überfällig-Zähler.
2. **App-Store UI-Teardown der Top-6-Apps (DE, 12.12.2026):** `9b87df26-640b-4326-a312-b6d587dfad2e-39efc6af-eaae-4624-94e4-21e127167750-md.md`
   *Analysiert:* Tiimo, Structured, Finch, Things 3, TickTick, Todoist.
3. **NOYRO Marken-Assets:**
   - [`Brand/Icon.svg`](../Brand/Icon.svg): Skulpturales, organisches **N-Monogramm mit ausgeschnittenem Checkmark** in reinem Signal-Gelb **`#FFEE00`** (`rgb(255, 238, 0)`).
   - [`Brand/Logo.svg`](../Brand/Logo.svg): Charakterstarke, leicht ausgestellte Display-Wortmarke **`NOYRO®`**.
4. **Refero Design Skill & Craft-Referenzen:** `~/.agents/skills/refero-design/SKILL.md` sowie `anti-ai-slop.md`, `color.md`, `typography.md`, `motion.md`, `craft-details.md`, `copywriting.md`.
5. **Apple iOS 26 Liquid Glass HIG & SwiftUI APIs:** `.glassEffect(_:in:)`, `GlassEffectContainer`, `glassEffectID(_:in:)`, `TabView` mit `.tabBarMinimizeBehavior(.onScrollDown)`, `.buttonStyle(.glass)` / `.glassProminent` sowie strikte Trennung von **Functional Layer (Glass)** und **Content Layer (opak, ruhig)**.

---

## 1. Design Brief, Reference Lock & Decision Ledger

### 1.1 Design Brief
```text
Designing: NOYRO — native iOS 26+ Fokus- & Tages-App für Menschen mit ADHS / Zeitblindheit.
Goal:      Den Tag auf maximal 3 machbare Dinge reduzieren, Zeit sichtbar machen, in < 3 Sekunden
           erfassen und ohne Schuldgefühl durch den Tag kommen.
Tone:      Sehr ruhig, erwachsen, taktil, minimalistisch — wie ein ruhiges physisches Objekt
           (Braun / Apple Hardware-Ruhe), niemals kindisch, niemals klinisch, niemals laut.
Main risk: Überforderung durch Text/Optionen, KI-Slop-Optik (Standard-Lila oder generisches
           Cream-Serif-Editorial), oder Unlesbarkeit durch übertriebenes Glass-on-Glass.
Must remember: Der „NOYRO Fokus-Kern“ (3 konzentrische Ringe für Fokus-3 + sanfter Solar-Kern
               in #FFEE00) und der radikale Verzicht auf Rot, Streaks und Textwüsten.
Constraints: SwiftUI iOS 26+, Liquid Glass nur im Functional Layer, Deutsch, Dynamic Type,
             Reduce Motion & Reduce Transparency, keine Health-Claims, Apple Lifetime + Login.
```

### 1.2 Reference Lock (Anti-Averaging-Vertrag)
- **Primäre Richtung (Refero-Stil-Anker):** *Todoist („folded paper optimism“)* — freie, ruhige, leicht mineralisch-warme Papierflächen (88 % Neutralfläche) und klares Graphit (`#141413`), getragen von nativem iOS 26 Liquid Glass ausschließlich im Functional Layer und **einem** unverwechselbaren Marken-Akzent aus `Brand/Icon.svg` (**NOYRO Solar `#FFEE00`**).
- **Gezielt entlehnt (gebundene Rollen aus Refero & Mobbin):**
  - *Von **Endel** (Refero Style):* Feine, präzise konzentrische Signal-Linien für das SwiftUI-Key-Visual („NOYRO Fokus-Kern“) — niemals als Hintergrund-Lärm auf Listen.
  - *Von **Doo** (Refero Style):* Vereinzelte weiche, taktile Formen für Hero-Karte (`26 pt`) und Empty-State-Ruhe.
  - *Von **Tiimo / FocusPomo / Toggl / Numo** (Mobbin/Refero):* Dicker, abgerundeter Ringbogen + Ziffern im Zentrum + klare Trennung von Zeitwahl (Presets + freies Rad) und Laufzustand + Anzeige des nächsten Schritts.
  - *Von **Asana / ClickUp / Todoist** (Mobbin/Refero):* Titel, kompakte Optionen und Abschluss direkt über der Tastatur; relative Datumsoptionen vor dem Kalender.
- **Bewusst bewahren (Signature Traits):**
  1. **Nur 3 Fokus-Aufgaben sichtbar** („Heute“-Disziplin: 1 große Jetzt-Karte + max. 2 ruhige Folgezeilen).
  2. **Null Schuldgefühl:** Kein Signalrot, kein „Überfällig“, keine brechenden Streaks, keine roten App-Badges.
  3. **Echte Markenfarbe statt KI-Lila:** `#FFEE00` aus `Brand/Icon.svg` mit strikter Kontrast-Disziplin (immer mit `#141413` Graphit kombiniert — 16,4:1 Kontrast).
  4. **So wenig Text wie möglich:** Orientierung + Status + 1 Aktion. Keine motivierenden Phrasen, keine Erklär-Absätze.
  5. **Liquid Glass streng nach Apple HIG:** Nur schwebende Tab Bar, Toolbars, Floating `+`, Chips/Overlays — niemals auf Content-Karten oder Listen.
- **Explizit abgelehnt (Reject):**
  - ❌ `#6D5BD0` / Indigo / Violett aus dem früheren Teardown-Entwurf (verletzt Refero Anti-AI-Slop #1 und ignoriert `Brand/Icon.svg`).
  - ❌ Warmes Cream/Beige + Deko-Serif + Olive/Terracotta (verletzt Refero Anti-AI-Slop #4 — NOYRO ist ein Fokus-Instrument, kein Literaturmagazin).
  - ❌ Standard-Emojis als UI-Icons (verletzt Refero Anti-AI-Slop #5 — ausschließlich SF Symbols + eigenes SwiftUI-Key-Visual).
  - ❌ Karten um alles (verletzt Refero Anti-AI-Slop #2 — nur interaktive Hero-/Task-Einheiten tragen eine Oberfläche).
  - ❌ 5-Minuten-Zeitraster, Wochen-Punktewolken, Gamification-Währungen, Abo-Dark-Patterns.

### 1.3 Decision Ledger (Rückverfolgbarkeit)

| Entscheidung | Quelle | Regel / Rolle | Begründung |
|---|---|---|---|
| **Max. 3 Fokus-Aufgaben auf „Heute“** | Reddit-Recherche (308 Upvotes) + `References.md` (`today`, `progress`) | Inhalts-Limit | Verhindert Listen-Paralyse und App-Vermeidung nach Woche 2; Fokus auf den Tag, keine Serie. |
| **Solar-Gelb `#FFEE00` + Graphit `#141413` auf freien Papierflächen** | `Brand/Icon.svg` + Refero-Stil *Todoist* + `anti-ai-slop.md` #1 & #8 | Brand-Signal nur auf gefüllten Flächen/Ringen, nie als Text auf Weiß | Echte Markenidentität; 16,4:1 Kontrast statt unlesbarem Gelb-auf-Weiß oder KI-Lila. |
| **Fokus-Kern mit feinen Signal-Linien** | Refero-Stil *Endel* + *Doo* + `Brand/Icon.svg` | Key-Visual-Signatur | Eigenständige, ruhige, in SwiftUI renderbare Fokus-Grafik ohne kindliches Maskottchen. |
| **SF Pro (System) + Tabular Digits statt Serif** | Refero `typography.md` + `anti-ai-slop.md` #4 | 1 Schriftfamilie, max. 6 Größen, `.monospacedDigit()` | Maximale Scanbarkeit für ADHS, native iOS-26-Harmonie, keine generische „Calm Editorial“-Falle. |
| **Liquid Glass nur im Functional Layer + separates rundes `+`** | Apple iOS 26 HIG + `References.md` (`tabs`: Jobber, Wispr Flow, Fixtured; `today`: Tiimo) | Tab Bar, Toolbars, Floating `+`, Timer-Controls | Vermeidet Glass-on-Glass-Matsch und trennt Quick Capture sauber von der Navigation. |
| **Zeitwahl strikt vom Laufzustand trennen + freies Zeitrad** | `References.md` (`ring`: FocusPomo, TIDE, Tiimo; `chips`: Open, Happier, Calm) | Ringtimer-Interaktion | 1 Tap zum Start, Haken am aktiven Preset, freie Dauer per Rad ohne 5-Min-Zwang. |
| **Flache Schrittliste mit Löschen am Zeilenende** | `References.md` (`steps`: Numo, Tiimo) | Subtask-Pattern | Kein verschachtelter Baum — minimale kognitive Last beim Zerlegen. |
| **Relative Daten vor Kalender, Zeitrad getrennt** | `References.md` (`dates`: Todoist, Partiful; `add`: Asana, ClickUp) | Capture-/Editor-Flow | Schnelloptionen sofort erreichbar; Kalender öffnet erst bei Bedarf. |
| **Konto löschen mit Bestätigung → lokaler Modus** | `References.md` (`delete`: Refero Flow 7787, Copilot, Runna) | Destruktiver Flow | Klare Bestätigung + Abbruch, Nutzer verliert seine lokale Nutzbarkeit nicht. |
| **Einmalkauf-Preiszeile + getrenntes Wiederherstellen** | `References.md` (`pay`: Sunlitt, (Not Boring) Calculator, ChatGPT, CARROT) + Reddit | Paywall-Muster | Ehrlicher Einmalkauf ohne Abo-Druck, scanbare Vorteile, App-Store-konform. |
| **Zwei ruhige Login-Felder, Tastatur offen, Registrierung separat** | `References.md` (`login`: Cosmos, Speak, Clue) | Auth-Formular | Minimale Reibung für bestehende NOYRO-Konten, kein Pflicht-Login, kein Code-Feld. |

---

## 2. Visuelles System (Design Tokens)

### 2.1 Farbsystem — Light & Dark Mode

Alle Farben werden über semantische SwiftUI `Color`-Tokens (`NoyroColor.*`) definiert. Keine hartkodierten Hex-Werte in Views. Neutrale Flächen bilden **85–90 %** des Interfaces.

#### Neutrale Flächen & Text (Canvas & Ink)

| Token | Light Mode | Dark Mode | Kontrast (auf `canvas` / `surface`) | Rolle & Striktes Verbot |
|---|---|---|---|---|
| `canvas` | `#F7F7F5` | `#0E0E0D` | Basis | Haupt-Hintergrund aller Screens (mineralisches Off-White / mattes Obsidian, nie `#000000`). |
| `surface` | `#FFFFFF` | `#1A1A18` | Basis | Interaktive Content-Karten (Hero Jetzt-Karte, Task-Rows, Grouped Settings). **Nie** mit `.glassEffect` überlagern. |
| `surfaceElevated` | `#FFFFFF` | `#232320` | Basis | Sheets, Popovers, aktive Hero-Karte im Dark Mode. |
| `surfaceSunken` | `#EFEFEA` | `#242421` | Basis | Eingabefelder, inaktive Presets, Anytime/Verlauf-Container, Day-Strip inaktiv. |
| `border` | `#E4E4DE` | `#FFFFFF` @ 9% | Subtil | 1 pt (`0.5 pt` @2x/3x `1 / displayScale` für Hairlines) Karten- und Zeilentrenner. |
| `borderStrong` | `#D1D1C8` | `#FFFFFF` @ 16% | Mittel | Checkbox-Rand (unerledigt), fokussierte Eingabefelder. |
| `inkPrimary` | `#141413` | `#F4F4F0` | **17,2:1** (L) / **16,8:1** (D) | Alle Haupttitel, Aufgabentitel, Timer-Ziffern, primäre Labels. |
| `inkSecondary` | `#5C5C57` | `#A3A39C` | **6,2:1** (L) / **7,4:1** (D) | Dauer, Datum, Untertitel, inaktive Icons, Sekundär-Labels. |
| `inkTertiary` | `#84847D` | `#6F6F68` | **3,5:1** (L) / **3,8:1** (D) | Nur Platzhalter, durchgestrichene erledigte Titel, nicht-kritische Hinweise. |

#### Marken-Akzent (NOYRO Solar — strikte Rollenbindung!)

| Token | Light Mode | Dark Mode | Kontrast | Rolle & Striktes Verbot |
|---|---|---|---|---|
| `brandSignal` | `#FFEE00` | `#FFEE00` | **16,4:1** mit `inkOnBrand` | **Exklusiv** für: Hero-CTA-Füllung, Fokus-Kern-Glow, aktiven Timer-Fortschrittsbogen (Dark), aktiven Fortschritts-Punkt, Icon-Marke. **VERBOTEN** als Textfarbe oder dünnes Icon auf `canvas`/`surface` im Light Mode! |
| `inkOnBrand` | `#141413` | `#141413` | **16,4:1** auf `brandSignal` | Text & Icons auf `brandSignal`-Flächen (immer tiefes Graphit, nie Weiß). |
| `brandAura` | `#FFF6A8` | `#FFEE00` @ 16% | Dekorativ | Sehr sanfter Flächen-Schimmer hinter dem Fokus-Kern, aktiver Hero-Badge-Hintergrund, Timer-Track-Schimmer. |
| `brandRingTrack` | `#EBEBE4` | `#2B2B26` | 3:1+ | Hintergrund-Track des Fokus-Ringtimers & der Fortschrittsringe. |
| `brandRingActive` | `#141413` (mit `#FFEE00` Endpunkt-Perle) | `#FFEE00` | **17,2:1** (L) / **16,5:1** (D) | Aktiver Fortschrittsbogen im Ringtimer. *Warum im Light Mode Graphit + Solar-Perle?* Weil ein dünner `#FFEE00`-Ring auf `#F7F7F5` unsichtbar wäre — Graphit + leuchtende Solar-Kappe wirkt wie ein präzises Schweizer Zifferblatt! |
| `actionPrimaryBg` | `#141413` | `#FFEE00` | **17,2:1** (L) / **16,5:1** (D) | Primäre Buttons (z. B. „Speichern“, „Weiter“, „Jetzt starten“). |
| `actionPrimaryFg` | `#F7F7F5` | `#141413` | **17,2:1** (L) / **16,5:1** (D) | Label auf `actionPrimaryBg`. |

#### Semantische Farben (ADHS Zero-Shame)

| Token | Light Mode | Dark Mode | Verwendung |
|---|---|---|---|
| `done` | `#2E6F56` | `#6EC4A1` | Erledigt-Haken-Kreis (gefüllt), Erfolg-Icon. |
| `doneSoft` | `#E6F2EC` | `#182C24` | Sanfter Flächen-Impuls beim Abhaken, „Das reicht für heute“-Badge. |
| `carryOver` | `#9E6E24` | `#DFAC5E` | **Statt Rot:** Icon & subtiler Rand für „Von gestern“ / verschobene Aufgaben. |
| `carryOverSoft` | `#FAF2E3` | `#2B2215` | Hintergrund der schuldfreien „Von gestern“-Zeilen in der Inbox. |
| `destructive` | `#B83227` | `#FF6961` | **Ausschließlich** in Bestätigungs-Dialogen („Aufgabe löschen“, „Konto löschen“). Nie auf Hauptscreens! |

---

### 2.2 Typografie (System-nativ, Dynamic Type Pflicht)

Ausschließlich **SF Pro** (`.default` Design) — keine eingebetteten Custom Fonts (sofortiger Cold-Start < 1 s, perfekte System-Harmonie, vollständige Dynamic-Type-Skalierung). **Maximal 6 verbindliche Stufen:**

| Token | SwiftUI Font | Gewicht | Tracking | Features | Verwendung |
|---|---|---|---|---|---|
| `timerDisplay` | `.system(size: 52, weight: .light, design: .default)` (skaliert via `@ScaledMetric` bis max. 68 pt) | Light (300) | `-0.02em` | `.monospacedDigit()` | Große Restzeit im Fokus-Ringtimer (`24:59`). |
| `screenTitle` | `.largeTitle` (~34 pt) | Semibold (600) | `-0.02em` | — | Screen-Titel („Heute“, „Fokus“, „Inbox“, Onboarding-Headlines). |
| `heroTitle` | `.title2` (~22 pt) | Semibold (600) | `-0.015em` | `lineLimit(2)` | Aufgabentitel in der großen **Jetzt-Karte** & Overwhelm-Modus. |
| `rowTitle` | `.body` (~17 pt) | Medium (500) | `0` | `lineLimit(2)` | Standard-Task-Rows, Sheet-Eingabe, Settings-Zeilen, Button-Labels (Semibold). |
| `meta` | `.subheadline` (~15 pt) | Regular (400) | `0` | `.monospacedDigit()` | Dauer (`25 Min`), Uhrzeit (`14:00`), Schrittzähler (`2/4`), leere Zustände. |
| `microLabel` | `.caption2` (~11 pt) | Semibold (600) | `+0.08em` | `.textCase(.uppercase)` + `.monospacedDigit()` | Sektions-Tags (`JETZT`, `DANACH`, `VON GESTERN`, `1 / 3`). |

**Typografie-Regeln:**
- **ALL CAPS** (`microLabel`) erhält **immer** `.tracking(0.8)` (`+0.08em`) — niemals ungesperrte Großbuchstaben.
- **Ziffern** (Timer, Daten, Dauer, `2/3`) nutzen **immer** `.monospacedDigit()`, damit beim Herunterzählen nichts horizontal zittert.
- **Typografische Zeichen:** Echte typografische Ellipsen `…` (nicht `...`), deutsche Anführungszeichen `„…“` wo nötig, geschütztes Leerzeichen vor Einheiten (`25\u{00A0}Min`).
- **Text-Minimum:** Keine Fließtext-Absätze über 2 Zeilen in produktiven Screens. Wenn ein Satz gestrichen werden kann, ohne die Aktion unklar zu machen, wird er gestrichen.

---

### 2.3 Spacing, Layout-Grid & Radien

- **Basis-Grid:** `4 pt` Raster (`4 · 8 · 12 · 16 · 20 · 24 · 32 · 40`).
- **Screen-Seitenrand (Horizontal Margin):** **`20 pt`** auf allen iPhones (`16 pt` auf kompakten 375-pt-Geräten nur wenn nötig, Standard `20 pt`).
- **Vertikaler Sektions-Rhythmus:**
  - Header → Inhalt: `20 pt`
  - Hero-Karte → Folge-Aufgaben: `16 pt`
  - Zwischen Task-Rows: `10 pt`
  - Zwischen Sektionen (z. B. Fokus-3 → NOYRO-Moment): `24 pt`
  - ScrollView Bottom-Clearance (für schwebende Liquid Glass Tab Bar + Floating `+`): `104 pt` (oder `.safeAreaPadding(.bottom, 88)`).
- **Radien (immer `RoundedRectangle(cornerRadius: ..., style: .continuous)`):**
  - Hero-Karte („Jetzt“): **`26 pt`**
  - Standard-Task-Row / Grouped Card: **`18 pt`**
  - Sheets / Modals: System-Standard iOS 26 (konzentrisch zum Display-Radius)
  - Chips / Pills / Primär-Buttons: **`.capsule`**
  - Mini-Badges / Subtask-Container: **`12 pt`**
- **Touch-Ziele:** Jedes interaktive Element (Checkbox, Day-Pill, `+5`, `×`, Segmente) hat mindestens **`44 × 44 pt`** Hit-Area (`.contentShape(Rectangle())`).
- **Schatten:** Im Light Mode maximal ultrafeiner Kontakt-Schatten auf der Hero-Karte (`Color.black.opacity(0.04), radius: 14, y: 6`) + `1 pt` `border`. Auf Standard-Rows **kein Schatten**, nur `surface` + `1 pt` `border`. Im Dark Mode **keine Schatten**, Trennung über `surface` vs. `canvas` + `border`.

---

### 2.4 iOS 26 Liquid Glass Regeln (HIG-verbindlich)

NOYRO nutzt iOS 26 Liquid Glass **bewusst und diszipliniert**, um ein Gefühl von leichter, moderner Ruhe zu erzeugen — ohne die Lesbarkeit für ADHS-Nutzer zu gefährden:

1. **Strikte Schichtentrennung:**
   - **Functional Layer = Liquid Glass:**
     - Native `TabView` (untere Tab Bar mit `.tabBarMinimizeBehavior(.onScrollDown)`).
     - Schwebender Quick-Capture-Button (`+`) in einem `GlassEffectContainer`.
     - Navigations-Toolbar-Buttons (z. B. Overwhelm-Toggle, Einstellungen-Icon, Schließen `×`).
     - Schwebende Timer-Steuerungsleiste im Fokus-Screen (`GlassEffectContainer` mit `glassEffectID` für sanftes Morphing zwischen Idle → Running → Paused).
     - Segmented Controls & Suchleiste (`.searchable`) übernehmen Liquid Glass nativ.
   - **Content Layer = Opak & Ruhig (`surface` / `canvas`):**
     - **Niemals** `.glassEffect()` auf der Hero-Jetzt-Karte, auf Task-Rows, im Editor-Formular oder in Settings-Zellen. Text über gebrochenem Glas erzeugt visuelle Unruhe.
2. **Kein Glass-on-Glass:** Keine Glass-Buttons innerhalb von Glass-Panels stapeln. Innerhalb einer `GlassEffectContainer`-Gruppe liegen Geschwister-Elemente nebeneinander, nie übereinander.
3. **Reduce Transparency Fallback:** Bei aktiviertem `accessibilityReduceTransparency` wechselt jeder Custom-Glass-Container automatisch auf opakes `surfaceElevated` mit `1 pt` `borderStrong`.

---

### 2.5 Motion & Haptik (Ruhig, Taktil, Unterbrechbar)

Motion dient ausschließlich **Feedback**, **Kontinuität** und **Fokus-Ruhe**. Keine endlosen Zappel-Animationen, keine konfetti-artigen Explosionen.

| Token | SwiftUI Animation | Dauer / Physik | Einsatz |
|---|---|---|---|
| `motionPress` | `.easeOut(duration: 0.11)` | 110 ms | Button-/Row-Press (`scaleEffect(0.98)`), Chip-Auswahl. |
| `motionState` | `.spring(response: 0.28, dampingFraction: 0.86)` | ~240 ms, kein Nachschwingen | Abhaken, Segment-Wechsel, Subtask-Aufklappen, Glass-Morphing (`glassEffectID`). |
| `motionSheet` | `.spring(response: 0.34, dampingFraction: 0.90)` | ~300 ms | Quick-Capture-Sheet, Overwhelm-Modus-Übergang. |
| `motionBreath` | `.easeInOut(duration: 5.5).repeatForever(autoreverses: true)` | 5,5 s | **Nur** der sanfte Fokus-Kern-Puls im aktiven Fokus-Screen (`scale 0.985 → 1.015`, Opazität `0.85 → 1.0`). |

**Haptik (`.sensoryFeedback`):**
- Aufgabe abhaken: `.sensoryFeedback(.success, trigger:)` (taktile Befriedigung wie Durchstreichen auf Papier).
- Alle 3 Tagesaufgaben erledigt: einzelnes warmes `.success` + sanfter Ring-Impuls.
- Timer Start / Pause: `.sensoryFeedback(.impact(weight: .light), trigger:)`.
- Timer Ende: `.sensoryFeedback(.notification(.success), trigger:)` + optionaler sanfter Einzelton (abschaltbar).
- Quick Capture gespeichert: `.sensoryFeedback(.impact(weight: .soft), trigger:)`.

**Reduce Motion (`@Environment(\.accessibilityReduceMotion)`):**
- `motionBreath` wird komplett deaktiviert (statischer Fokus-Kern).
- Alle Spring-/Slide-Übergänge werden zu schnellem `.opacity` Crossfade (`0.15 s`).

---

### 2.6 Sprache & Microcopy (Deutsch, minimal)

- **Grundregel:** Orientierung + Status + 1 Aktion. Maximal **2–4 Wörter** für Labels, maximal **1 kurzer Satz** für Hinweise/Empty States.
- **Ansprache:** Ruhiges, respektvolles **Du** („Dein Tag“, „Wähle bis zu 3 Dinge“).
- **Verbotene Wörter / Muster:** Keine Ausrufezeichen-Inflation, kein „Super gemacht!! 🎉“, kein „Überfällig“, kein „Du hast X verpasst“, kein „Streak“, keine KI-Marketing-Floskeln („optimiere“, „entfalte“, „revolutionär“), **keine medizinischen/Heil-Versprechen** (weder zu ADHS noch zu Supplement-Wirkung).

---

## 3. Eigenes Wiedererkennbares Key Visual (SwiftUI-renderbar)

### „Der NOYRO Fokus-Kern“ (Solar Aperture)

Das Key Visual macht NOYRO im ersten Frame unverwechselbar — ohne Illustrationen, ohne Maskottchen-Kitsch und zu **100 % nativ in SwiftUI** (`Shape`, `Circle().trim`, `RadialGradient`, `Canvas`) in jeder Größe verlustfrei renderbar.

#### Visuelle Anatomie (inspiriert von *Endel*-Signallinien & *Doo*-Weichheit)
1. **Die 3 Fokus-Ringe (Feine konzentrische Signal-Linien):**
   - Drei präzise, hauchfeine konzentrische Kreise (`0.75 pt`–`1.25 pt`) mit Durchmessern im Verhältnis `1.00 : 0.78 : 0.56` plus subtile radiale Skalierungs-Taktpunkte (wie bei *Endel* — ruhige Signal-Grafik, nie laut).
   - Jeder Ring steht direkt für eine der **maximal 3 Fokus-Aufgaben** des Tages — Bedeutung statt Dekoration!
2. **Der Solar-Kern (`#FFEE00`):**
   - Im Zentrum ruht ein weicher radialer Lichtkern (`RadialGradient` von `#FFEE00` @ 42 % → `#FFEE00` @ 10 % → `.clear` im Light Mode; im Dark Mode `#FFEE00` @ 28 % → `#FFEE00` @ 6 % → `.clear`).
   - Im Zentrum des Kerns (Onboarding, Paywall, Empty State, App-Icon-Anbindung) kann das präzise Vektor-Monogramm `NoyroMarkShape` (extrahiert aus `Brand/Icon.svg`: das organische **N mit negativem Haken**) in `inkPrimary` bzw. `#FFEE00` ruhen.
3. **Zustands-Verhalten (Reaktiv statt dekorativ):**
   - **Fortschritt `0/3` bis `3/3` (Heute-Header & Widget):**
     - `0/3`: Alle 3 Ringe in `brandRingTrack` (`1.5 pt`), Kern sehr dezent (`opacity 0.25`).
     - `1/3`: Äußerer Ring schließt sich in `inkPrimary` (L) / `#FFEE00` (D), Kern `opacity 0.50`.
     - `2/3`: Zwei Ringe geschlossen, Kern `opacity 0.75`.
     - `3/3`: Alle 3 Ringe geschlossen + warmer Solar-Kern (`opacity 1.0`) + subtiler Haken in `inkOnBrand`.
   - **Fokus-Timer Aktiv (264 pt):**
     - Äußerer Hauptring (`lineWidth: 14 pt`, `lineCap: .round`) zeigt verbleibende Zeit (`trim(from: 0, to: remainingFraction)`, startet bei 12 Uhr, `-90°`, schrumpft ruhig gegen den Uhrzeigersinn).
     - Am exakten Ende des Bogens sitzt eine **Solar-Perle** (`10 pt` Kreis in `#FFEE00` mit `1.5 pt` Rand in `surface`), sodass der Zeitfortschritt selbst aus dem Augenwinkel sofort lesbar ist.
     - Dahinter ruht der sanfte, langsam atmende Solar-Kern (`motionBreath`), während in der Mitte **nur** die Restzeit (`timerDisplay`, `24:59`) steht.
   - **Overwhelm-Modus:**
     - Der gesamte Screen reduziert sich auf einen einzelnen, sehr leisen Solar-Kern als Hintergrund-Aura + 1 Aufgabe + 1 Taste.

#### SwiftUI-Rendering-Vorgabe (Architektur-Hinweis)
- `NoyroMarkShape: Shape`: 1:1 Pfad-Portierung aus [`Brand/Icon.svg`](../Brand/Icon.svg) (`viewBox 0 0 1024 1024`, `FillStyle(eoFill: true)` für den ausgeschnittenen Haken).
- `NoyroFocusCoreView(completedCount: Int, totalCount: Int, size: CGFloat, isBreathing: Bool)`: reine SwiftUI-View aus `ZStack` (`RadialGradient` + 3× `Circle().stroke(...)` + optional `NoyroMarkShape`), voll kompatibel mit **WidgetKit** und **Live Activities**.

---

## 4. Reusable Komponenten-Bibliothek

| Komponente | Aufbau & Maße | Zustände & Interaktion |
|---|---|---|
| **`NoyroTabShell`** | Native iOS 26 `TabView` mit 3 Tabs: **Heute** (`sun.max`), **Fokus** (`scope`), **Inbox** (`tray`). Modifier: `.tabBarMinimizeBehavior(.onScrollDown)`. | Aktiver Tab nutzt System-Liquid-Glass-Selektion mit `inkPrimary` (L) / `brandSignal` (D). Kein roter Badge auf Tabs! |
| **`NoyroCaptureFAB`** | `52 × 52 pt` runder Floating Button, unten rechts (`20 pt` trailing, `16 pt` über Tab Bar). `Image(systemName: "plus")` (`20 pt`, Semibold). Light: `.glassEffect(.regular.tint(brandSignal).interactive(), in: .circle)` mit `inkOnBrand`; Dark: `#FFEE00` prominent glass mit `inkOnBrand`. | 1 Tap öffnet **Quick Capture Sheet** in < 300 ms. Long-Press startet direkt Sprachdiktat. Im Fokus-Tab ausgeblendet. |
| **`NoyroHeroNowCard`** | Volle Breite (`canvas` − 40 pt), `padding: 20 pt`, `cornerRadius: 26 pt`, Hintergrund `surface` (`#FFFFFF` / `#1A1A18`), `1 pt` `border`, subtiler Light-Schatten. Oben links `JETZT` Pill (`brandAura` + `inkOnBrand`), oben rechts Dauer (`25 Min`, `meta`). Mitte: `heroTitle` (max. 2 Zeilen) + optional kompakter Schritt-Indikator (`2 von 4 Schritten`). Unten: `NoyroCheckCircle` links + kompakter Primär-Button **`Fokus starten`** (`.capsule`, `height: 44 pt`, `actionPrimaryBg`) rechts. | Tap auf Karte → öffnet Task-Editor. Tap auf `Fokus starten` → wechselt in Fokus-Tab mit dieser Aufgabe vorselektiert & startet direkt (oder bereit). Tap auf CheckCircle → erledigt, nächste der 3 Aufgaben rückt sanft hoch (`motionState`). |
| **`NoyroTaskRow`** | Min. Höhe `60 pt`, `padding(.horizontal, 16)`, `padding(.vertical, 12)`, `cornerRadius: 18 pt`, Hintergrund `surface`, `1 pt` `border`. Links: `NoyroCheckCircle` (`26 pt` visuell, `44×44 pt` Hit-Target). Mitte: `rowTitle` + darunter optional eine kompakte `meta`-Zeile (`15 Min · 3 Schritte` — max. 1 Zeile, nur wenn vorhanden). Rechts: optionales leises Chevron oder Play-Icon (`16 pt`, `inkSecondary`, nur bei geplanten Heute-Aufgaben). | Tap auf Row → Task-Editor. Swipe Trailing: „Später“ (`carryOver`) / „Löschen“ (`destructive`). Swipe Leading (in Inbox): „Heute“ (`brandSignal` + `inkOnBrand`). |
| **`NoyroCheckCircle`** | `26 × 26 pt` Kreis (`44 × 44 pt` Tap-Ziel). Unerledigt: `1.5 pt` Rand in `borderStrong`, innen transparent. Erledigt: gefüllt mit `done` (`#2E6F56` / `#6EC4A1`), weißer/dunkler Haken (`12 pt`, Bold). | Tap → `scaleEffect` `0.86 → 1.06 → 1.0` (`motionState`), `.sensoryFeedback(.success)`, Titel wird durchgestrichen + `inkTertiary`. |
| **`NoyroDayStrip`** | Horizontaler 7-Tage-Streifen (Mo–So der aktuellen Woche, kompakt, `height: 54 pt`). Jede Tages-Pille `44 × 50 pt`, `cornerRadius: 14 pt`. Oben: 2-Buchstaben-Wochentag (`microLabel`, `MO`), darunter: Tageszahl (`17 pt` Medium, `.monospacedDigit()`). | Ausgewählter Tag: Füllung `inkPrimary` (L) / `brandSignal` (D) mit kontrastierendem Text (`canvas` / `inkOnBrand`). Heute (wenn nicht ausgewählt): kleiner `4 pt` Solar-Punkt darunter. Keine bunten Punktewolken! |
| **`NoyroProgressBadge`** | Kompakter Status-Chip im Heute-Header: `NoyroFocusCoreView` (`28 pt`) + `1 / 3` (`meta`, `.monospacedDigit()`). | Rein informativ, ruhig, kein Prozent-Stress. Bei `3 / 3` subtiler `doneSoft`-Hintergrund. |
| **`NoyroDurationPill`** | `.capsule`, `height: 36 pt`, `padding(.horizontal, 14)`, `44 pt` vertikale Hit-Area. Inaktiv: `surfaceSunken` + `inkPrimary`. Aktiv: `actionPrimaryBg` + `actionPrimaryFg` **mit kleinem führendem Haken** (`checkmark`, `12 pt`, *Open / Happier / Apple Podcasts*-Pattern). | Presets: `5 Min`, `15 Min`, `25 Min`, `45 Min`, `Eigene…` (öffnet natives Minuten-Rad, *FocusPomo / Calm*-Pattern). |
| **`NoyroMomentCard`** | Kompakte optionale Ritual-Karte (`cornerRadius: 18 pt`, `surface`, `1 pt` `border`, links `28 pt` `NoyroMarkShape` auf `brandAura`-Kreis). Text: **„NOYRO-Moment“** (`rowTitle`) + 1 kurze Zeile **„Heute schon genommen?“** (`meta`). Rechts 2 ruhige Pills: **„Ja“** (`actionPrimaryBg`, `height: 36 pt`) und **„Später“** (`surfaceSunken`). | Erscheint nur, wenn in Einstellungen aktiviert & ab eingestellter Uhrzeit, max. 1× täglich. Verschwindet nach Tap sanft ohne Zähler/Streak/Schuld. **Keine Gesundheits- oder Wirkversprechen.** |
| **`NoyroEmptyState`** | Zentriert mit großzügigem Weißraum (`padding(.top, 48)`): `NoyroFocusCoreView` (`72 pt`, ruhig), 1 kurze Überschrift (`title3`, Semibold), max. 1 ruhige Subline (`meta`, `inkSecondary`), max. **1** klarer Button (`.capsule`, `height: 48 pt`). | Immer freundlich, druckfrei, handlungsleitend. |

---

## 5. Verbindliche Screen-Spezifikationen (Alle Screens)

### Screen 1: Heute (Primär-Tab 1)

**Zweck:** Der ruhige Anker des Tages. Zeigt **maximal 3 Fokus-Aufgaben** — nie eine endlose Liste.

#### Hierarchie & Layout (von oben nach unten)
1. **Header-Zeile (`padding(.top, 8)`, `padding(.horizontal, 20)`):**
   - Links: Screen-Titel **`Heute`** (bzw. Wochentag wie **`Samstag`** wenn ein anderer Tag im Day-Strip gewählt ist, `screenTitle`) + kompaktes Datum darüber als `microLabel` (`12. DEZEMBER`).
   - Rechts (in einer `GlassEffectContainer`-Toolbar-Gruppe):
     - **`NoyroProgressBadge`** (`28 pt` Fokus-Kern + `1 / 3`).
     - **Overwhelm-Button** (`40 × 40 pt` Liquid Glass Kreis, SF Symbol `circle.inset.filled` oder `eye`, Accessibility-Label: „Nur eine Aufgabe zeigen“).
     - **Settings-Button** (`40 × 40 pt` Liquid Glass Kreis, SF Symbol `gearshape`).
2. **Tagesauswahl (`NoyroDayStrip`):**
   - Direkt unter dem Header (`12 pt` Abstand). 7 Tage der Woche, ruhige Horizontale ohne Monatsraster-Overload.
   - Tippen auf einen anderen Tag zeigt die dort geplanten (max. 3) Aufgaben; ein dezenter „Heute“-Pill erscheint nur, wenn man nicht auf heute steht.
3. **Primäre „Jetzt“-Karte (`NoyroHeroNowCard`):**
   - Abstand `20 pt` unter Day-Strip. Zeigt immer die **erste unerledigte** der max. 3 Tagesaufgaben prominent.
   - Enthält: `JETZT`-Tag, Dauer-Anzeige (falls gesetzt), großer Aufgabentitel (`heroTitle`), optionaler Schritt-Fortschritt (`1 / 3 Schritte`), links `NoyroCheckCircle`, rechts **`Fokus starten`**-Button.
4. **Weitere Fokus-Aufgaben (max. 2 `NoyroTaskRow`s):**
   - Abstand `16 pt`, optional winziges `microLabel` **`DANACH`** (`8 pt` darüber).
   - Maximal 2 ruhige Zeilen (Aufgabe #2 und #3).
   - Wenn < 3 Aufgaben geplant sind und noch offene Aufgaben in der Inbox liegen: 1 dezente, umrandete Zeile (gestrichelter `1 pt` `borderStrong`-Rand, transparent, `height: 52 pt`): `+ Aufgabe für heute wählen` → öffnet kompakten Picker aus Inbox oder Quick Capture.
   - **Harte Grenze 3:** Bei 3 Aufgaben ist der Tag voll — kein weiteres „+“ in der Liste (neue Gedanken gehen über den schwebenden `+`-FAB in die Inbox, ohne Heute zu überfluten).
5. **Optionaler `NoyroMomentCard`:**
   - Abstand `24 pt` unter den Fokus-3 (nur wenn aktiviert & noch nicht quittiert).
6. **Schwebende Controls (Functional Layer):**
   - Unten: Native Liquid Glass `TabView` (`Heute · Fokus · Inbox`).
   - Unten rechts über der Tab Bar: `NoyroCaptureFAB` (`+`).

#### Sonder-States auf „Heute“
- **Overwhelm-Modus (1-Tap oben rechts):**
  - Alles außer der aktuellen **Jetzt-Aufgabe** wird ausgeblendet (`motionSheet`).
  - Hintergrund erhält die sanfte, große `NoyroFocusCoreView`-Aura.
  - Zentriert: `heroTitle` (groß), darunter falls vorhanden nur der **erste offene Schritt**, darunter genau **zwei** klare Buttons: **`5 Min starten`** (`actionPrimaryBg`, senkt die Start-Hürde!) und **`Fertig`** (`.glass` Capsule). Oben rechts: **`Alles zeigen`** (Liquid Glass Pill).
- **Empty State (0 Aufgaben für heute):**
  - `NoyroEmptyState`: `NoyroFocusCoreView` (`72 pt`), Titel **`Heute ist frei.`**, Subline **`Wähle bis zu 3 Dinge für deinen Tag.`**, CTA **`Erste Aufgabe festlegen`**.
- **Alle 3 erledigt (`3 / 3`):**
  - Die 3 erledigten Zeilen bleiben ruhig abgehakt und kollabieren sanft unter einer ruhigen Abschluss-Fläche (`doneSoft` / `NoyroFocusCoreView` 3/3): **`Das reicht für heute.`** (kein Druck, mehr hinzuzufügen; dezenter Text-Button `Noch etwas wählen` nur bei Bedarf).

---

### Screen 2: Inbox & Verlauf (Primär-Tab 3)

**Zweck:** Sicherer Ablageort für Brain-Dumps, spätere Aufgaben, schuldfreies Carry-over und ruhigen Rückblick — strikt getrennt vom Heute-Screen.

#### Hierarchie & Layout
1. **Navigation Header:**
   - Großer Titel **`Inbox`** (`screenTitle`) + natives iOS 26 **`.searchable(text:prompt: "Suchen…")`** (rendert nativ als Liquid Glass Suchfeld, ohne eigene Such-Chrome zu erfinden).
2. **Segmented Control (`padding(.horizontal, 20)`):**
   - Natives `Picker(..., selection:).pickerStyle(.segmented)` mit genau 2 Segmenten: **`Offen`** | **`Verlauf`**.
3. **Segment „Offen“:**
   - **Sektion A — „Von gestern“ (nur sichtbar, wenn unerledigte Aufgaben vom Vortag existieren):**
     - `microLabel`: **`VON GESTERN`** (in `carryOver`, **kein Rot**!).
     - Ruhige Karten in `carryOverSoft` mit Titel + 3 ultrakurzen 1-Tap-Pills direkt darunter oder als Swipe: **`Heute`**, **`Später`**, **`Weg`**.
     - *Zero-Shame-Regel:* Kein Datum „3 Tage überfällig“, kein roter Text.
   - **Sektion B — „Später / Jederzeit“:**
     - `microLabel`: **`JEDERZEIT`** + Zähler `(n)`.
     - Standard-`NoyroTaskRow`s (Abstand `10 pt`). Zeigen Titel + optional Dauer/Schritte.
     - **Leading Swipe:** `Für heute` (setzt Aufgabe in Fokus-3, falls Platz < 3; wenn Heute voll ist, ruhiger Hinweis-Toast: *„Heute hat schon 3 Dinge.“*).
     - **Trailing Swipe:** `Löschen` (`destructive`, mit Undo-Toast „Rückgängig“ für 4 s).
4. **Segment „Verlauf“:**
   - Gruppiert nach Tagen (`Heute`, `Gestern`, `10. Dezember`, …) als ruhige `microLabel`-Überschriften.
   - Zeigt erledigte Aufgaben (`NoyroCheckCircle` gefüllt in `done`, Titel in `inkSecondary`, ohne Streichung für ruhige Rückblick-Lesbarkeit, rechts Erledigt-Zeit/Dauer).
   - **Kein Streak-Zähler, keine Produktivitäts-Score-Kurve.** Reiner, wohltuender Beweis dessen, was geschafft wurde.

#### Empty States
- **Inbox leer:** `NoyroFocusCoreView` (`64 pt`), **`Kopf frei.`**, **`Neue Gedanken landen hier — ohne Zeitdruck.`**, CTA **`Aufgabe erfassen`**.
- **Verlauf leer:** **`Noch nichts abgehakt.`**, **`Erledigte Dinge erscheinen hier ganz in Ruhe.`**.
- **Suche ohne Treffer:** Natives `ContentUnavailableView.search(text: query)` auf Deutsch (**„Keine Treffer für ‚…‘“**).

---

### Screen 3: Quick Capture & Task-Editor (Sheet / Modal)

**Zweck:** Gedanke aus dem Kopf in **< 3 Sekunden** (Quick Capture), und bei Bedarf mühelos aufbrechen in Planung, Dauer & kleine Schritte (Editor).

#### Modus A: Quick Capture (Standard beim `+`-FAB)
- **Präsentation:** Natives iOS 26 `.sheet` mit `.presentationDetents([.height(250), .large])`, `.presentationDragIndicator(.visible)`, Hintergrund `surfaceElevated`.
- **Sofortiger Fokus:** Tastatur öffnet verzögerungsfrei (< 300 ms) auf dem Titel-Feld.
- **Aufbau (kompakt, 1 Entscheidung):**
  1. **Eingabezeile:** Großes, rahmenloses `TextField("Was steht an…", axis: .vertical)` (`20 pt`, Medium, `inkPrimary`), rechts daneben ein `36 × 36 pt` **Mikrofon-Button** (`mic.fill` in `surfaceSunken`, bei aktivem Diktat `brandSignal` + `inkOnBrand`).
  2. **Schnell-Leiste (horizontal scrollbar, `height: 36 pt`, `spacing: 8`):**
     - **Planung-Pill:** `Heute` / `Morgen` / `Inbox` (Default: `Heute`, wenn < 3 Aufgaben, sonst automatisch `Inbox`!).
     - **Dauer-Pill:** `Dauer` → öffnet Inline-Preset-Leiste (`5`, `15`, `25`, `45 Min`).
     - **Details-Pill:** `Schritte` → expandiert das Sheet sanft auf `.large` in den **Voll-Editor**.
  3. **Aktionszeile unten:** Links optionaler Hinweis `Fokus-3 voll → landet in Inbox` (nur wenn relevant, `meta`), rechts runder/pill-förmiger **Speichern-Button** (`arrow.up` oder `Sichern`, `actionPrimaryBg`, deaktiviert bei leerem Titel).
- **Feedback:** Enter oder Tap auf Speichern → `.sensoryFeedback(.impact(weight: .soft))`, Sheet schließt sofort, kurzer Liquid Glass Toast am oberen Rand (`2 s`): *„Für heute geplant“* oder *„In Inbox gelegt“*.

#### Modus B: Task-Editor (Tap auf bestehende Aufgabe oder „Details“ im Capture)
- **Präsentation:** `.sheet` im `.large` Detent, `NavigationStack` mit Liquid Glass Toolbar: links `Abbrechen` (oder `×`), rechts **`Fertig`** (`.glassProminent` / `actionPrimaryBg`).
- **Sektionen (klar, ohne Formular-Overload, `spacing: 24`, `padding: 20`):**
  1. **Titel & optionale Notiz:**
     - Titel-Feld (`heroTitle`, mehrzeilig), darunter dezentes Notiz-Feld (`Notiz hinzufügen…`, `meta`, max. 3 Zeilen sichtbar, wächst bei Bedarf).
  2. **Planung (Flexibel, relative Optionen vor Kalender — *Todoist / Partiful*-Pattern):**
     - `microLabel`: **`WANN`**
     - 4 schnelle relative Pills zuerst: **`Heute`** · **`Morgen`** · **`Datum…`** (schiebt erst bei Tippen den kompakten Apple `DatePicker` nach — kein permanenter Kalender-Block!) · **`Jederzeit`** (Inbox).
     - Darunter getrennt vom Datum (nur wenn ein Tag gewählt ist) **Tageszeit-Pills**: `Ohne Zeit` (Default) · `Morgen` · `Tag` · `Abend` · `Uhrzeit…` (öffnet separates natives Zeitrad, minutengenau, kein 5-Minuten-Raster!).
  3. **Dauer (*Open / Happier / FocusPomo / Calm*-Pattern):**
     - `microLabel`: **`DAUER`**
     - `NoyroDurationPill`-Reihe (aktiver Chip trägt führenden Haken): `Keine` · `5 Min` · `15 Min` · `25 Min` · `45 Min` · `Eigene…` (öffnet kompaktes Minuten-Rad `1–180 Min`).
  4. **Schritte (Flache Checkliste ohne Baum — *Numo / Tiimo*-Pattern):**
     - `microLabel`: **`SCHRITTE`**
     - Flache Liste kleiner Check-Zeilen (jeweils `20 pt` Check-Kreis + Inline-Textfeld + ruhiges `×` zum Löschen am Zeilenende). **Keine verschachtelten Unter-Ebenen.**
     - Darunter 1 klare Zeile: **`+ Schritt hinzufügen`**.
  5. **Fußzeile (nur bei bestehender Aufgabe):**
     - Dezenter, zentrierter Text-Button **`Aufgabe löschen`** (`destructive`, öffnet Bestätigungs-Dialog).

---

### Screen 4: Fokus (Primär-Tab 2 — Visueller Ringtimer)

**Zweck:** Macht Zeit physisch sichtbar und beruhigt den Blick. Kein Menü-Wirrwarr, keine Ablenkung.

#### Hierarchie & Layout
1. **Top-Kontext (`padding(.top, 12)`):**
   - Wenn eine Aufgabe aus „Heute“ verknüpft ist: ruhige Liquid Glass Pill zentriert oben mit Aufgabentitel (`1 Zeile`, `meta`, `inkPrimary`) + kleinem `×` zum Lösen (oder Tap zum Wechseln auf eine andere Fokus-3-Aufgabe).
   - Wenn keine Aufgabe gewählt ist: dezente Pill **`Freier Fokus`** (Tap öffnet kompakte Auswahl der Fokus-3).
2. **Zentrum — Der 264 pt NOYRO Ringtimer (`NoyroFocusCoreView` erweitert):**
   - Großzügiger Weißraum rundherum (mind. `32 pt` vertikal).
   - **Ring:** `264 × 264 pt`, Track `brandRingTrack` (`14 pt`), aktiver Fortschrittsbogen `brandRingActive` (`14 pt`, `lineCap: .round`), **läuft rückwärts** (verbleibende Zeit schrumpft als sichtbare Fläche). Am Bogenende leuchtet die **`10 pt` Solar-Perle (`#FFEE00`)**.
   - **Kern:** Im Inneren atmet während `running` die sehr weiche `brandAura`-Lichtfläche (`motionBreath`, statisch bei Reduce Motion).
   - **Ziffern:** Zentriert im Ring **`25:00`** (`timerDisplay`, `.monospacedDigit()`), darunter klein `meta` (`noch 25 Min` oder im Paused-State **`Pausiert`**).
   - **Freie Dauer über Zeitrad (strikt im `Idle`-Zustand — *FocusPomo / TIDE / Calm*-Pattern):** Tippen auf die Ziffern im `Idle`-Zustand öffnet ein kompaktes natives Minuten-Rad (`1–120 Min`). Sobald der Timer läuft, ist die Zeitwahl ausgeblendet.
3. **Kontext unter dem Ring:**
   - **Im Zustand `Idle`:** Zentrierte horizontale Reihe aus `NoyroDurationPill` (mit Haken am aktiven Preset): **`5 Min`** (Start-Hürde!) · **`15 Min`** · **`25 Min`** · **`45 Min`**.
   - **Im Zustand `Running` / `Paused` (falls verknüpfte Aufgabe Schritte hat — *Numo*-Pattern):** Eine einzelne ruhige Zeile zeigt **nur den nächsten offenen Schritt** (mit `20 pt` Check-Kreis zum direkten Abhaken während der Session). Keine ganze Liste!
4. **Steuerung (Liquid Glass `GlassEffectContainer` mit `glassEffectID`-Morphing):**
   - **Zustand `Idle`:** Ein einzelner, ruhiger, dominanter Capsule-Button **`Fokus starten`** (`width: 200 pt`, `height: 56 pt`, `actionPrimaryBg` / `brandSignal` im Dark Mode).
   - **Zustand `Running`:** Drei harmonisch gruppierte Liquid Glass Controls im `GlassEffectContainer`:
     - Links: **`+5`** (`52 × 52 pt` Kreis, `.glassEffect(.regular.interactive(), in: .circle)` — verlängert ohne Stress um 5 Min).
     - Mitte: **Pause** (`68 × 68 pt` Kreis, `pause.fill`, `actionPrimaryBg` prominent).
     - Rechts: **Fertig** (`52 × 52 pt` Kreis, `checkmark`, `.glassEffect(.regular.interactive(), in: .circle)`).
   - **Zustand `Paused`:**
     - Links: **Abbrechen** (`52 × 52 pt`, `xmark`, ruhig, ohne Schuld-Text).
     - Mitte: **Fortsetzen** (`68 × 68 pt`, `play.fill`, `actionPrimaryBg`).
     - Rechts: **Fertig** (`52 × 52 pt`, `checkmark`).
   - **Zustand `Completed`:**
     - Ring schließt sich kurz in `done`, Solar-Kern pulsiert einmal sanft.
     - Text im Ring: **`Geschafft`**.
     - Darunter 2 ruhige Buttons: **`Aufgabe abhaken`** (wenn verknüpft, `actionPrimaryBg`) + **`5 Min Pause`** (`.glass`).

---

### Screen 5: Onboarding (Erster Start — < 60 Sekunden)

**Zweck:** Sofortige Ruhe und Klarheit. **Keine langen Fragebögen, kein Kontozwang, keine Paywall vor dem ersten Nutzen.** Maximal **3 kurze Screens**, jederzeit überspringbar (`Überspringen` oben rechts in `inkSecondary`).

#### Gemeinsamer Rahmen
- Hintergrund `canvas`, Fortschrittsanzeige unten als 3 winzige Pillen (`6 pt` Punkte, aktiv `18 × 6 pt` in `inkPrimary` / `brandSignal`).
- Einheitlicher Primär-Button am unteren Rand (`padding(.horizontal, 20)`, `height: 54 pt`, `.capsule`, `actionPrimaryBg`).

#### Step 1 — Ankommen (Marken-Moment)
- Oben dezent: `Brand/Logo.svg` (`NOYRO®`, `height: 22 pt`, `inkPrimary`).
- Zentrum: Großer **`NoyroFocusCoreView`** (`180 pt`, 3 feine Ringe + weicher Solar-Kern + `NoyroMarkShape`).
- Headline (`screenTitle`, linksbündig oder zentriert ruhig): **`Dein Tag in 3 Dingen.`**
- Subline (`meta`, max. 1 Zeile): **`Ruhig. Sichtbar. Ohne Schuldgefühl.`**
- Primär-CTA: **`Weiter`**.

#### Step 2 — Deine erste Aufgabe (sofortiger Nutzen)
- Headline: **`Was zählt heute zuerst?`**
- Subline: **`Eine Sache reicht für den Anfang.`**
- Ein einzelnes ruhiges Eingabefeld (`surface`, `cornerRadius: 18 pt`, `border`, Platzhalter: `z. B. Schreibtisch freiräumen…`) + 3 optionale 1-Tap-Ideen-Pills darunter (`Wasser trinken`, `10 Min aufräumen`, `1 Mail beantworten`).
- Primär-CTA: **`Für heute setzen`** (oder **`Später festlegen`** wenn leer).

#### Step 3 — Ruhiger Rhythmus (Mitteilungen, opt-in)
- Visuell: Minimalistische Vorschau einer einzelnen, ruhigen Mitteilungskarte (`09:00 · Bereit für deine 3 Dinge?`).
- Headline: **`Nur eine Erinnerung am Tag.`**
- Subline: **`Kein Lärm. Jederzeit abschaltbar.`**
- Kompakter Zeit-Picker (`08:30` Default) + optionaler Toggle **`NOYRO-Moment aktivieren`** (Standard: aus, rein freiwillig).
- Primär-CTA: **`Erinnerung erlauben`** (triggert System-Prompt) + Sekundär-Link **`Ohne Mitteilungen starten`**.
- → Landet direkt auf **Heute** (mit der in Step 2 erfassten Aufgabe bereits als **Jetzt-Karte**!).

---

### Screen 6: Einstellungen (Settings)

**Zweck:** Aufgeräumtes, natives iOS-26-Einstellungs-Sheet/Screen (`List` mit `.listStyle(.insetGrouped)`, Hintergrund `canvas`, Zellen `surface`). Kein Einstellungs-Labyrinth.

#### Struktur (5 klare Sektionen)
1. **NOYRO-Zugang (Konto & Pro):**
   - Status-Zeile mit `NoyroMarkShape` (`32 pt` auf `brandAura`):
     - *Gratis:* **`NOYRO Basis`** · Subline `Einmalig freischalten` → öffnet **Apple Lifetime Paywall**.
     - *Freigeschaltet (Lifetime oder Shop-Konto):* **`NOYRO Vollversion`** · Subline `Aktiv · Lifetime` (oder E-Mail-Adresse).
   - Zeile **`Mit NOYRO-Konto anmelden`** (bzw. **`Konto verwalten` / `Abmelden`** wenn eingeloggt) → öffnet **Login-Screen**.
2. **Tagesrhythmus (*LookUp / Cal AI / Tiimo / UNHINGED*-Pattern):**
   - **`Tages-Erinnerung`**: Einzelne Uhrzeit (`09:00`, kompakter `DatePicker`) direkt in derselben Zeile neben dem Toggle. *Berechtigungs-Regel:* Beim Einschalten wird **zuerst** die iOS-Mitteilungsberechtigung eingeholt; der Toggle zeigt erst nach erteilter Erlaubnis den aktiven Zustand (bei Ablehnung ruhiger Hinweis + Link zu iOS-Einstellungen).
   - **`Ruhezeit`**: Toggle + Zeitfenster (`21:00 – 08:00`, keine Mitteilungen).
   - **`NOYRO-Moment`**: Einzelne Uhrzeit (`08:00`) + Toggle in einer Zeile („Tägliches Ritual anzeigen“ — rein optional, neutral formuliert).
   - **`Unerledigtes abends`**: Auswahl `Sanft nach „Von gestern“` (Default) | `In Inbox legen`.
3. **Fokus-Timer:**
   - **`Standard-Dauer`**: `25 Min` (Picker: 5 / 15 / 25 / 45 Min).
   - **`Sanfter End-Ton`**: Toggle (Default: an).
   - **`Haptik`**: Toggle (Default: an).
4. **Darstellung:**
   - **`Erscheinungsbild`**: `System` | `Hell` | `Dunkel`.
   - **`Dynamic Type & Bewegung`**: Kurzer Hinweis, dass iOS-Systemeinstellungen automatisch respektiert werden.
5. **Daten, Konto löschen & Rechtliches (*Refero Flow 7787 / Copilot / Runna*-Pattern):**
   - **`Daten exportieren (Markdown)`** (offene Daten, Vertrauenssignal aus Reddit-Recherche).
   - **`Käufe wiederherstellen`** (StoreKit 2).
   - **`Datenschutz`** · **`Nutzungsbedingungen`** · Version (`1.0`).
   - **Nur wenn angemeldet — `Konto löschen`** (`destructive`, am unteren Ende der Konto-Detailansicht): Öffnet eine explizite Bestätigungs-Ansicht mit klarer Konsequenz (*„Dein NOYRO-Konto und Cloud-Daten werden dauerhaft gelöscht. Deine Aufgaben bleiben lokal auf diesem iPhone.“*), prominentem **`Abbrechen`** und eindeutigem **`Konto endgültig löschen`**. **Nach Erfolg:** nahtloser Wechsel in den lokalen Modus ohne Datenverlust auf dem Gerät.

---

### Screen 7: Apple Lifetime Paywall (StoreKit 2)

**Zweck:** Ruhige, ehrliche, druckfreie Einmalkauf-Paywall. **Keine Abo-Fallen, keine Countdown-Timer, keine falschen Rabatt-Anker, keine Hinweise auf externe Shop-Preise** (App-Store-Richtlinien 3.1.1 / 3.1.3 strikt einhalten!).

#### Hierarchie & Layout (Modal Sheet / Full-Screen-Cover)
1. **Top-Bar:** Rechts oben ein ruhiger Liquid Glass **`×`**-Button (sofort sichtbar, nie verzögert oder versteckt!).
2. **Hero-Kopf (`padding(.top, 16)`):**
   - `NoyroFocusCoreView` (`84 pt`) mit `NoyroMarkShape`.
   - Headline (`screenTitle`): **`Einmal zahlen. Für immer ruhig planen.`**
   - Subline (`meta`): **`Kein Abo. Kein Druck.`**
3. **Nutzen-Liste (max. 4 knappe Zeilen in einer `surface`-Karte, `cornerRadius: 22 pt`, `1 pt` `border`):**
   - Jede Zeile: SF Symbol (`20 pt`, `inkPrimary` auf `brandAura`-Kreis `36 pt`) + 1 klare Zeile (`rowTitle`):
     1. **`Unbegrenzte Schritte & Routinen`**
     2. **`Alle Home- & Sperrbildschirm-Widgets`**
     3. **`Live Activities & Dynamic Island Timer`**
     4. **`iCloud-Sync & Markdown-Export`**
4. **Preis-Anker (1 einzige klare Karte — kein verwirrendes 3-Spalten-Abo-Raster!):**
   - Hervorgehobene Karte (`surface`, `2 pt` Rand in `inkPrimary` (L) / `brandSignal` (D), `cornerRadius: 20 pt`):
     - Links: **`NOYRO Lifetime`** (`rowTitle`, Semibold) + darunter **`Einmaliger Kauf · Alle Updates inklusive`** (`meta`).
     - Rechts: Dynamischer StoreKit-2-Preis (`displayPrice`, z. B. **`29,99 €`**, `title2`, Bold, `.monospacedDigit()`).
5. **CTA-Bereich (unten fixiert):**
   - Primär-Button (`height: 56 pt`, `.capsule`, **`brandSignal` `#FFEE00` mit `inkOnBrand` `#141413` in Light & Dark** — der bewusste Marken-Hero-Moment!): **`Lifetime freischalten`** (während Kauf: `ProgressView()` + `Wird geladen…`).
   - Darunter ruhige Link-Zeile (`meta`, `inkSecondary`): **`Bereits ein NOYRO-Konto? Anmelden`** (öffnet Login-Screen — ohne jegliche Erwähnung externer Shop-Preise oder Gutscheincodes!).
   - Ganz unten winzige Pflicht-Leiste (`caption2`, `inkSecondary`): **`Käufe wiederherstellen`** · **`Datenschutz`** · **`Bedingungen`**.

---

### Screen 8: Login / NOYRO-Konto

**Zweck:** Schlichtes, reibungsarmes Anmelden für bestehende NOYRO-Konten (Entitlement-Freischaltung & Sync). **Kein Pflicht-Login zum App-Start, kein Code-/Gutschein-Eingabefeld.**

#### Hierarchie & Layout (`.sheet` oder Push aus Settings/Paywall)
1. **Header:** `Brand/Logo.svg` (`NOYRO®`, `height: 20 pt`, `inkPrimary`), links/rechts Liquid Glass `×` bzw. Zurück.
2. **Kopf:**
   - Headline (`title1`, Semibold): **`Mit NOYRO anmelden`**
   - Subline (`meta`, `inkSecondary`): **`Nutze deine E-Mail-Adresse für Sync und deinen Zugang.`**
3. **Formular (*Cosmos / Speak / Clue*-Pattern — zwei ruhige Felder, Tastatur bleibt offen):**
   - **E-Mail-Feld:** `TextField("E-Mail-Adresse…")`, `.keyboardType(.emailAddress)`, `.textContentType(.emailAddress)`, `.autocorrectionDisabled()`, `height: 52 pt`, `surface`, `cornerRadius: 14 pt`, `1 pt` `border` (bei Fokus `borderStrong`).
   - **Passwort-Feld:** `SecureField("Passwort…")`, `.textContentType(.password)`, `height: 52 pt`, `surface`, `cornerRadius: 14 pt`, `1 pt` `border` (optional umschaltbar auf „Einmal-Code per Mail senden“, falls passwortloses Supabase-Login genutzt wird).
   - **Primär-Button (direkt über der offenen Tastatur erreichbar):** **`Anmelden`** (`height: 54 pt`, `.capsule`, `actionPrimaryBg`).
   - **Sekundär-Zeile (klar getrennt vom Login):** **`Passwort vergessen?`** · **`Konto erstellen`** (Registrierung separat, nicht vermischt).
   - **Optionale Apple-Anmeldung (falls aktiviert):** Dezenter Trenner `oder` + nativer `SignInWithAppleButton` (`height: 52 pt`, `.capsule`).
4. **Zustand „Code / Link gesendet“:**
   - Ruhige Bestätigung: **`Prüfe dein Postfach.`** + E-Mail-Adresse + 6-stelliges `.textContentType(.oneTimeCode)` Feld (Paste erlaubt, nie blockiert!) + **`Erneut senden`** (nach 30 s).
5. **Fehler- & Offline-States:**
   - Inline unter dem Feld (ruhiges `carryOver` oder `destructive` nur bei hartem Fehler, nie technischer Stacktrace):
     - Offline: *„Du bist offline. Verbinde dich kurz zum Anmelden.“*
     - Ungültige Mail: *„Bitte gib eine gültige E-Mail-Adresse ein.“*
     - Kein Zugang gefunden: *„Angemeldet als name@beispiel.de (Basis-Zugang).“*

---

### Screen 9: Widgets & Live Activities (WidgetKit + ActivityKit)

Alle Widgets teilen exakt dieselben Tokens (`canvas`/`surface`, `inkPrimary`, `brandSignal`, `NoyroFocusCoreView`) und unterstützen Light, Dark und iOS 26 Tinted/Accented Widget-Modi (`.widgetAccentable()` auf dem Solar-Bogen!).

#### 9.1 Home Screen — Small (`systemSmall`, *Brick / Tiimo*-Pattern)
- **Inhalt:** Zeigt genau **1 Ding**: die aktuelle **Jetzt-Aufgabe** (oder während aktivem Timer die Restzeit groß mit genau einem Symbol).
- **Layout (`padding: 14 pt`):**
  - Oben links: `microLabel` **`JETZT`**; oben rechts: `NoyroFocusCoreView` (`22 pt`, zeigt `1/3`–`3/3`).
  - Mitte: Aufgabentitel (`15 pt`, Semibold, max. 3 Zeilen).
  - Unten: Dauer (`15 Min`, `caption`) links + einzelner **`+`**-Quick-Capture-Button (`28 × 28 pt` Kreis, *Tiimo*-Pattern) oder Play-Pfeil rechts.
- **Empty State:** `NoyroFocusCoreView` (`36 pt`) + **`Heute ist frei.`**

#### 9.2 Home Screen — Medium (`systemMedium` — Interaktives Widget, *Google Calendar / Structured / Todoist*-Pattern)
- **Inhalt:** Links ruhige **Datums- & Fortschritts-Spalte** (Wochentag, große Tageszahl, `NoyroFocusCoreView` `1/3` + einzelnes `+`), rechts **Fokus-3** direkt abhakbar (AppIntent `ToggleTaskIntent`).
- **Layout (`padding: 14 pt`, 2-Spalten-Split ~32 % / 68 %):**
  - **Linke Spalte:** `SA` (`microLabel`) + `12` (`title1`, Semibold, `.monospacedDigit()`) + `NoyroFocusCoreView` (`24 pt`) + dezenter `+`-Button unten (Deep-Link Quick Capture).
  - **Rechte Spalte:** Maximal **3 kompakte Zeilen** (Abstand `8 pt`): interaktiver `20 pt` Check-Kreis bündig mit Titel (`14 pt`, Medium, `lineLimit(1)`) + optional Dauer rechts (`12 pt`, `inkSecondary`). Die oberste offene Aufgabe hat einen subtilen `4 pt` Solar-Punkt.

#### 9.3 Sperrbildschirm-Widgets (`accessoryCircular` & `accessoryRectangular`)
- **`accessoryCircular`:** 3 konzentrische Fokus-Ringe (`NoyroFocusCoreView` monochrom) mit **`2/3`** oder laufender Restzeit im Zentrum.
- **`accessoryRectangular`:** Oben `JETZT · 25 MIN` (`caption2`), darunter Aufgabentitel (`headline`, max. 2 Zeilen).

#### 9.4 Live Activity & Dynamic Island (Aktiver Fokus-Timer)
- **Dynamic Island — Compact:**
  - *Leading:* Mini-Ringtimer (`16 pt`, `brandSignal` `#FFEE00` Bogen auf dunklem Grund).
  - *Trailing:* Restzeit `24:59` (`caption2`, Semibold, `.monospacedDigit()`, `#F4F4F0`).
- **Dynamic Island — Minimal:** Mini-Ringtimer (`18 pt`, `#FFEE00`).
- **Dynamic Island — Expanded:**
  - *Leading:* `NoyroFocusCoreView` Ringtimer (`40 pt`).
  - *Center/Trailing:* Aufgabentitel (`15 pt`, Semibold, `lineLimit(1)`) + große Restzeit (`22 pt`, `.monospacedDigit()`).
  - *Bottom:* 2 ruhige Capsule-Buttons: **`Pause / Weiter`** (AppIntent) und **`Fertig`**.
- **Lock Screen Live Activity:**
  - Ruhige dunkle/adaptive Karte (`padding: 16 pt`): links `44 pt` Ringtimer, Mitte Aufgabentitel + `noch 18 Min`, rechts kompakter Pause-Button (`36 × 36 pt`, `.circle`). Kein Fortschrittsbalken-Lärm, klare Zeit-Visualisierung.

---

## 6. Accessibility & Refero Quality Gate

### 6.1 Barrierefreiheit (Verbindliche Prüfpunkte)
- **Dynamic Type:** Alle Screens funktionieren bis `accessibilityExtraExtraLarge` (Hero-Karte & Rows umbrechen vertikal statt abzuschneiden; Day-Strip bleibt lesbar).
- **Kontrast:** Mindestens **4,5:1** für allen Fließtext, **3:1** für große Titel & UI-Icons. `brandSignal` (`#FFEE00`) wird niemals als Textfarbe auf Hell verwendet.
- **VoiceOver:** Alle Icon-Buttons tragen klare deutsche Labels (z. B. *„Aufgabe als erledigt markieren“*, *„Nur eine Aufgabe anzeigen“*, *„5 Minuten hinzufügen“*). Ringtimer kündigt verbleibende Minuten sinnvoll an (nicht jede Sekunde!).
- **Reduce Motion & Reduce Transparency:** Vollständig über Tokens abgesichert (Abschnitte 2.4 & 2.5).

### 6.2 Anti-AI-Slop & Refero Quality Gate
- [x] **Kein Indigo/Violett:** Bewusst durch echtes Marken-Solar (`#FFEE00`) + tiefes Graphit (`#141413`) ersetzt.
- [x] **Kein Autopilot „Calm Editorial Serif + Cream“:** Native SF-Pro-Präzision + mineralisches Off-White (`#F7F7F5`), begründet durch Markencharakter & ADHS-Scanbarkeit.
- [x] **Keine Karten um alles:** Nur interaktive Einheiten tragen `surface`; kein dekorativer linker Akzentbalken; keine Emojis als Icons.
- [x] **Strikte Token-Rollen:** `#FFEE00` nur mit `#141413`, Liquid Glass nur im Functional Layer, Rot nur in Lösch-Dialogen.
- [x] **Unverwechselbares Key Visual:** Der „NOYRO Fokus-Kern“ (3 Fokus-Ringe + Solar-Kern + `NoyroMarkShape`) trägt App, Timer, Empty States und Widgets konsistent.
- [x] **Copy-Disziplin:** Minimaler, ruhiger, deutscher Text ohne Scham, ohne Hype, ohne Health-Claims.
