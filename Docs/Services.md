# NOYRO – Kauf und Erinnerungen

iOS 26+, Swift-Sprachmodus 5. Beide Klassen laufen auf dem MainActor und gehören zusammen mit dem Shared-Modell ins App-Target. Die Dienste enthalten keine eigene UI. Die App steuert Nutzeraktionen, Lebenszyklus und Fehlermeldungen.

## PurchaseStore

Eine Instanz mit `PurchaseStore()` beim App-Start erzeugen und für die gesamte Laufzeit halten. So empfängt sie [Transaction.updates](https://developer.apple.com/documentation/storekit/transaction/updates) auch bei geschlossener Kaufansicht. Die Beobachtung endet mit der Instanz.

| API | Bedeutung |
| --- | --- |
| `isPremium: Bool` | Initial `false`. Maßgeblich für die Freischaltung. Vor der ersten Prüfung kann der Wert noch vorläufig sein. |
| `price: String?` | Lifetime-Preis. Für andere Produkte price(for:) verwenden. Ohne geladenes Produkt `nil`. |
| `busy: Bool` | Eine öffentliche Store-Aktion läuft. Parallele Aufrufe werfen `PurchaseStore.PurchaseError.busy`. |
| `load() async throws` | Beim Start und bei Bedarf im Vordergrund aufrufen. Prüft zunächst bestehende Rechte und lädt dann das Produkt. Ein Katalogfehler entzieht keinen bestätigten Zugriff. |
| `buy(_ offer: Offer = .lifetime) async throws` | Nach expliziter Kaufaktion. Prüft vorhandene Rechte, lädt bei Bedarf das Produkt und startet den Systemkauf. Bei vorhandenem Zugriff kein erneuter Kauf. |
| `restore() async throws` | Nur nach Nutzeraktion. `AppStore.sync()` kann eine Anmeldung auslösen. Danach erneute Prüfung, auch ohne geladenen Preis. Ohne gültigen Kauf bleibt Premium aus. |

**Abbruch und ausstehende Bestätigung.** Bei `.userCancelled` kehrt `buy()` ohne Fehler zurück. Bei `.pending` wirft es `PurchaseStore.PurchaseError.pending`. Diesen Fall gesondert als ausstehend anzeigen. Die spätere Freigabe kommt über Updates oder beim nächsten Laden. In beiden Fällen endet `busy`. Der Rücksprung allein belegt keinen Kauf. Andere StoreKit- und Verifikationsfehler an die aufrufende Schicht weitergeben.

Die Produkt-IDs sind `de.noyro.focus.lifetime` (29,99 EUR), `de.noyro.focus.monthly` (2,99 EUR) und `de.noyro.focus.yearly` (19,99 EUR). Für Monats- und Jahresabo gilt die Gruppe 22696671. Die UI zeigt ausschließlich lokalisierte StoreKit-Preise. Aktive verifizierte Abos und der nicht verbrauchbare Einmalkauf berechtigen zu denselben Leistungen. Die App prüft Ablauf, Widerruf, Upgrade und ggf. bestätigte Nachfrist. Der direkte Kauf wird nach der Freischaltung abgeschlossen. Verifizierte Updates lösen eine erneute Prüfung der [aktuellen Rechte](https://developer.apple.com/documentation/storekit/transaction/currententitlements) aus, auch bei Erstattungen. Unverifizierte Transaktionen werden nicht abgeschlossen. Kein lokaler Premium-Schalter und keine Serverprüfung.

## ReminderService

Eine Instanz mit `ReminderService()` erzeugen. Das ausdrückliche Opt-in speichert die App. Auch bei vorhandener Systemberechtigung nur mit aktivem Opt-in planen.

- `authorize() async throws -> Bool` ausschließlich nach ausdrücklicher Zustimmung aufrufen. Fordert Hinweise und Ton an. Bei `false` oder Fehler die Funktion deaktiviert lassen. Eine frühere Ablehnung kann der Nutzer in den Systemeinstellungen ändern.
- `schedule(tasks: [NoyroItem], daily: Date?, timerEnd: Date?) async` erhält **immer den vollständigen Sollzustand**. Die Methode fragt nur den Berechtigungsstatus ab. Bei fehlender Berechtigung entfernt sie eigene Mitteilungen. Bei vorläufiger Berechtigung kann die Zustellung leise erfolgen.
- `clear() async` beim Ausschalten und vor einem Kontowechsel aufrufen. Entfernt eigene geplante und bereits zugestellte Mitteilungen. Ändert die iOS-Berechtigung nicht.

Nach Änderungen, beim App-Start und beim Wechsel in den Vordergrund mit aktivem Opt-in neu planen. Aufrufe werden innerhalb des Prozesses serialisiert. Der Abgleich ersetzt geänderte und entfernt überholte **geplante** Einträge. Bereits zugestellte Hinweise bleiben bis zum Löschen erhalten.

| Eingabe | Planung |
| --- | --- |
| `tasks` | Eine Erinnerung pro UUID für offene, nicht gelöschte Aufgaben mit zukünftigem `reminderAt`. Der Titel erscheint im Mitteilungstext und ggf. auf dem Sperrbildschirm. |
| `daily` | Täglich zur lokalen Stunde und Minute. Datum und Sekunden werden ignoriert. Für Zeitzonenwechsel die gewünschte Ortszeit speichern und daraus beim Neuplanen ein lokales Date bilden. |
| `timerEnd` | Einmalig zum zukünftigen Endzeitpunkt. Bei Pause oder Abbruch `nil` übergeben. |

Einmalige Zeitpunkte werden in UTC auf die nächste volle Sekunde aufgerundet. `nil` entfernt die entsprechende Planung. Reserviert sind nur die lokalen IDs unter `de.noyro.focus.reminders.v1.` mit den Endungen `timer`, `daily` und `task.<UUID>`. Fremde Einträge belegen weiterhin Plätze. Als konservatives Budget gelten [64 geplante Mitteilungen pro App](https://developer.apple.com/documentation/uikit/uilocalnotification). Timer und Tagesplanung haben Vorrang, danach folgen die frühesten Aufgaben. Weitere Aufgaben rücken beim nächsten Abgleich nach.

Planungsfehler werden über OSLog unter `de.noyro.focus` / `Reminders` protokolliert. Die Zustellung hängt u. a. von Fokus und Systemeinstellungen ab. Den Timerzustand aus dem Endzeitpunkt ableiten. Die App entscheidet über die Darstellung im Vordergrund.

## Tests

Die ersten Service-Tests liefen isoliert. Im Anschluss wurden der Kauf, erneutes Laden, Wiederherstellung und Rückerstattung auf iOS 27 mit SKTestSession im integrierten Testtarget verifiziert.

- iOS-26-Typprüfung im Swift-5-Modus mit strikter Nebenläufigkeitsprüfung, jeweils mit und ohne MainActor als Standardisolation. Die abschließende Typprüfung lief mit dem echten NoyroItem aus Shared.
- Lokale Konfiguration als JSON gelesen und Produkttyp sowie ID geprüft.
- Auf macOS mit echten Kalender-Triggern Zeitpunkte, Wiederholung, Filter, Deduplizierung, Priorität und knappe Kapazität geprüft. Mit nachgebildeter Mitteilungszentrale zusätzlich Opt-in, Ablehnung, wiederholte Planung, Ersetzen und selektives Löschen geprüft.
- Mit StoreKit-Testdoubles Kauf, Abbruch, ausstehende und spätere Freigabe, fehlgeschlagene Verifikation, Widerruf, Katalogausfall und Restore mit und ohne Kauf geprüft. Die temporären Prüfungen liefen über die Standardeingabe.

### Noch auf einem Testgerät prüfen

1. Im Xcode-Schema unter Run → Options → StoreKit Configuration die lokale Datei `NOYRO.storekit` auswählen. Testtransaktionen zurücksetzen, laden und den lokalisierten Preis prüfen.
2. Kauf abbrechen, anschließend kaufen, App neu starten und wiederherstellen. Premium muss nach dem Kauf erhalten bleiben. Erstattung im Transaktionsmanager muss den Zugriff wieder entziehen.
3. „Ask to Buy“ aktivieren, Kauf anfragen und später freigeben. Vor der Freigabe bleibt Premium aus. Auch Ablehnung und simulierte Store-Fehler testen.
4. Vor Opt-in darf kein Dialog erscheinen. Ablehnung, Freigabe, Widerruf in Einstellungen und Ausschalten in der App testen. Eine fremde lokale Testmitteilung muss erhalten bleiben.
5. Aufgabe verschieben, erledigen und löschen. Timer neu starten und abbrechen. Tagesplanung über Mitternacht und Zeitzonenwechsel prüfen. Zustellung im Hintergrund und Verhalten im Vordergrund getrennt prüfen.

## Release

- Die lokale Konfiguration enthält einen frei gewählten Testpreis von 29,99 EUR für den deutschen Store. Nur für lokale Tests im Schema auswählen und aus dem App-Bundle heraushalten. Für Sandbox und Release die lokale Konfiguration deaktivieren.
- Alle drei IDs wurden in App Store Connect angelegt. Preis, Übersetzungen, Verfügbarkeit, In-App-Purchase-Capability und Verträge prüfen. Kauf und Wiederherstellung vor Auslieferung in der Sandbox testen.
- Vor Veröffentlichung die deutschen Meldungstexte, die Sichtbarkeit von Aufgabentiteln auf dem Sperrbildschirm und die Opt-in-Logik prüfen.
