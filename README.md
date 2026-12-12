# NOYRO für iOS

Native SwiftUI-App auf Deutsch für iPhone und iPad ab iOS 26. Das Projekt öffnet direkt in Xcode.

## Start

1. `NOYRO.xcodeproj` öffnen und das gemeinsame Schema **NOYRO** wählen.
2. Einen iOS-Simulator auswählen. Für StoreKit-Tests empfiehlt sich iOS 27.
3. Mit ⌘R starten. Für lokale Nutzung sind weder Konto noch Netzwerk erforderlich.

Das Projekt enthält keine externen Swift-Pakete. Die Projektdatei wird aus `project.yml` erzeugt. Nach Änderungen an Targets, Dateiliste, Plists oder Entitlements die Quelle aktualisieren und `xcodegen generate` ausführen.

## Lokale Anbieterangaben

Das Projekt baut auch ohne private Adressdaten. Für die eigenen Geräte und vor einer Einreichung die ignorierte Datei `Config/Provider.local.xcconfig` mit NOYRO_PROVIDER_NAME, NOYRO_PROVIDER_STREET, NOYRO_PROVIDER_CITY und NOYRO_PROVIDER_COUNTRY befüllen, jeweils als `SCHLÜSSEL = Wert`. Die Angaben erscheinen im Impressum und in den Datenschutzinformationen der App. Die Datei, die Webseite und die Galerie bleiben außerhalb der Versionsverwaltung.

## Nutzung

- **Heute** zeigt sieben Tage ab heute. Bis zu drei Aufgaben pro Tag, die nächste oben. Ein Tipp auf das Fadenkreuz reduziert den Tag auf eine Aufgabe und einen Fünf-Minuten-Start. Mit dem Kreis erledigen, mit dem Titel bearbeiten.
- **Schnellerfassung** über das gelbe Plus. Text eingeben und Haken antippen. Auf Heute ist der ausgewählte Tag voreingestellt, bei vollem Tag die Inbox. In der Inbox öffnet sich die mehrzeilige Eingabe mit fünf vorgegebenen und beliebig vielen eigenen Farbkategorien. „Datum & Uhrzeit“ erlaubt einen Termin mit optionalem Vorlauf bis 24 Stunden. „Details“ öffnet Dauer und Schritte. In Kurzbefehle steht die Aktion „Gedanke festhalten“ bereit.
- **Inbox** zeigt offene Aufgaben und den durchsuchbaren Verlauf. Der Tageswechsel verschiebt offene Aufgaben in die Inbox. Die Rubrik „Von gestern“ erleichtert erneutes Einplanen.
- **Kategorien** im Gedankenfenster oder über das kleine Plus neben den Inbox-Filtern anlegen. Eine neue Kategorie wird sofort ausgewählt. Zum Umbenennen, Umfärben oder Entfernen das Etikett oben in der Inbox antippen oder den Chip länger drücken. Beim Löschen bleiben die Aufgaben erhalten.
- **Fokus** läuft frei oder mit Aufgabe. Voreinstellungen 5, 15, 25 und 45 Minuten, freie Auswahl von 1 bis 180 Minuten. Pause, Fortsetzen und Verlängern sind jederzeit möglich. Der Timer speichert Endzeit oder Pausenstand lokal.
- **Einstellungen** enthalten freiwillige Anmeldung, Erscheinungsbild, Mitteilungen, Haptik, ein optionales tägliches Ritual, Kaufverwaltung, Datenschutzhinweise und konfigurierbare Rechts- und Supportlinks.
- **Widgets** heißen „Jetzt“, „Deine drei Dinge“ und „Fokus“. Tippen öffnet die zugehörige Ansicht in der App. Die Widget-Erweiterung erhält eine Vorschau für die nächste Woche über die App Group. Sie kennt keine Anmeldedaten.
- **Premium** ergänzt Wochenrückblick und Markdown-Export. Konto-Sync und Alltagsfunktionen bleiben frei. Es gibt ein Monats- und Jahresabo sowie einen Einmalkauf. „Abos verwalten“ öffnet die Systemverwaltung.

## Speicherung und Synchronisierung

**Build 6** bietet unter Einstellungen → Anmelden Apple, Google und E-Mail an. Alle drei Anbieter sind in Supabase aktiviert. Google läuft im Testmodus. Die [Entwicklerinfo im Anmeldedialog](Docs/Checks/Google-Support.png) zeigt kontakt@noyro.de. Die Anmeldung mit einem echten Apple- und Google-Konto einschließlich Sync ist noch zu testen. Externe E-Mail-Registrierungen benötigen einen eigenen Versandzugang. [Details zum Betrieb](Docs/Backend.md)

Pro Konto und für den lokalen Modus gibt es getrennte, atomar geschriebene JSON-Dateien in Application Support. Beim Login werden lokale Aufgaben nur auf Wunsch ins Konto verschoben. Der Login speichert Tokens in der Keychain. Beim Abmelden bleibt die lokale Kopie des Kontos getrennt für die nächste Anmeldung erhalten. Die Kontolöschung entfernt die Daten auf dem Server und die lokale Kontodatei dieses Geräts.

Supabase **Todo** ist angebunden. Ein Abgleich erfolgt beim Öffnen, nach Änderungen und im Vordergrund im Minutentakt. Pro Aufgabe gilt der neueste Änderungszeitpunkt. Löschmarkierungen verhindern das erneute Anlegen durch ältere Clients. Der Timer ist gerätespezifisch. Die App verwendet einen öffentlichen Publishable Key. Details zu Zugriff, Datenbankregeln, Kontofreischaltung und Grenzen stehen in [Backend.md](Docs/Backend.md).

Premium gilt bei verifiziertem Apple-Kauf **oder** gültiger serverseitiger Berechtigung. Der Webdienst muss bei einer Freischaltung den Eintrag in `noyro_premium` zur richtigen Auth-UUID pflegen. Die App enthält keinen Checkout-Link. Apple-Käufe werden über den Apple Account wiederhergestellt und erzeugen keine separate Web-Berechtigung.

## Prüfungen

Getestet mit Xcode 27.2. Die Gerätenamen in den Befehlen lassen sich durch installierte Simulatoren ersetzen.

```sh
xcodebuild -project NOYRO.xcodeproj -scheme NOYRO -configuration Release -destination 'generic/platform=iOS Simulator' build
xcodebuild -project NOYRO.xcodeproj -scheme NOYRO -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.0' -parallel-testing-enabled NO test
supabase/tests/run.sh
supabase/tests/email.sh
```

- Auf iOS 27 wurden 27 XCTest-Fälle bestanden, darunter Login-Rücksprünge, Apple-Widerrufszustände, StoreKit-Kauf, Wiederherstellung und Erstattung, Keychain-Rotation, Timer, lokaler Speicher, Tageswechsel, Offline-Konflikte, Löschungen, Widget-Daten und Benachrichtigungsplanung.
- Auf iOS 26.5 scheitert die StoreKit-Testkonfiguration teilweise mit SKInternalErrorDomain 3. Der Test überspringt nur bei erkennbar gestörter Konfiguration auf dieser Runtime. Siehe [Apple Developer Forums, FB22237318](https://developer.apple.com/forums/thread/826971).
- Auf dem iPhone 17 Pro mit iOS 26.5 wurden Onboarding, Erfassung, Planung, Abhaken, Einzelmodus, Pausieren und Neustart, Inbox, Kontoansicht, Paywall, Einstellungen, Hell/Dunkel und die URL-Routen für Fokus und Erfassung bedient. Die dort lokal eingegebenen Beispiele gehören nur zum Simulator.
- Lokale Supabase-Integration mit separaten Testkonten und 1.006 Aufgaben bestanden. Gegen das gehostete Todo-Projekt wurden Anmeldung, Premium, Schreiben und Lesen, Tokenwechsel und Löschung mit einem temporären Konto erfolgreich geprüft. Das Konto wurde entfernt.

## Vor der Veröffentlichung

[Reviewbericht mit offenen Punkten und englischen Prüfhinweisen](Docs/Review.md) · [Lokale Archivprüfung](Scripts/check_submission.py)

- Die Geräteversion nutzt Team W27Z6DNPT3 per Build-Parameter. Bundle-IDs `de.noyro.focus` und `de.noyro.focus.widgets` sowie App Group `group.de.noyro.focus` sind registriert.
- Die drei Produkte sind in [App Store Connect](https://appstoreconnect.apple.com/apps/6846465682/distribution) vorbereitet. Vor der Prüfung die Abo-Stufen angleichen und den Kaufdialog in der Sandbox testen. Das Schema verknüpft die Datei für Xcode Run. Ein direkt installiertes Build ohne Store-Katalog zeigt stattdessen die Option zum erneuten Laden. Für Sandbox-Tests lokale StoreKit-Konfiguration deaktivieren. Siehe [Services.md](Docs/Services.md).
- Die öffentlichen URLs in [project.yml](project.yml#L30) ergänzen, Datenschutzangaben mit Produktivbetrieb abgleichen und die endgültige Supabase-Mailbestätigung einschließlich Zielseite prüfen. Die Registrierung verlangt eine bestätigte E-Mail. Die Webentwürfe und die separate Shop-Planung bleiben lokal.
- Auf einem signierten Gerät Widgets im Home-Bildschirm, echte Benachrichtigungszustellung, Siri, Haptik, Store-Sandbox und Bedienung mit großen Schriften prüfen. [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) beim Einreichen erneut abgleichen.

## Gestaltung

[Geminis Designentwurf](Docs/Design.md) und [Recherche mit Refero und Mobbin](Docs/References.md) dokumentieren die visuelle Grundlage. Der umgesetzte Umfang ist oben beschrieben. Die gelieferten SVG-Originale liegen unter `Brand`. Das Icon liegt mit opakem Graphithintergrund und die Wortmarke als freigestellte Vorlage im Asset-Katalog.
