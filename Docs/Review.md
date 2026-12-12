# NOYRO · Prüfung vor der Einreichung

**Stand 12. Dezember 2026 · Noch nicht einreichen.** Die App und ihre Widget-Erweiterung bauen erfolgreich. Die öffentliche Datenschutzerklärung, die öffentliche Support-Seite und ein für den Vertrieb signiertes Paket fehlen noch. Der lokale Testkauf belegt keine Freigabe des Produkts in App Store Connect.

## Prioritäten

| Priorität | Befund | Nächster Schritt |
| --- | --- | --- |
| 1 · Datenschutz | Die App erklärt den Datenfluss lokal. Die offizielle URL fehlt in [project.yml, Zeile 30](../project.yml#L30). | Eigene App-Datenschutzerklärung mit Verantwortlichem, Kontakt, Zweck, Empfängern, Aufbewahrung, Löschung und Widerruf veröffentlichen. URL in App und App Store Connect eintragen. Angaben zu E-Mail, Nutzer-ID und eigenen Inhalten mit der tatsächlichen Datenverarbeitung abgleichen. [Apple 5.1.1](https://developer.apple.com/app-store/review/guidelines/#privacy) |
| 1 · Kontakt | Support per Mail ist integriert. Die Seiten liegen lokal unter Website/app/. | Funktionierende öffentliche Kontaktmöglichkeit unter NoyroSupportURL und in den Store-Metadaten angeben. Impressum für die Vertriebsländer klären. [Apple 1.5](https://developer.apple.com/app-store/review/guidelines/#developer-information) |
| 1 · Vertrieb | Das Release-Archiv enthält die Entwicklungssignatur mit get-task-allow. App und Erweiterung sind für Gerätetests signiert. | Vor dem Vertrieb für App Store Connect neu signieren und validieren. [Projektkonfiguration](../project.yml#L13) |
| 1 · Kauf | StoreKitTest prüft beide Abos einschließlich Ablauf und den Einmalkauf. Die drei deutschen Angebote sind als Entwurf angelegt. | Beide Abos in Gruppe 22696671 auf dieselbe Leistungsstufe ziehen (aktuell 1 und 2). Verträge, Verfügbarkeit und Review-Bilder prüfen. Kauf und Restore mit Sandbox prüfen. Ersten Kauf mit der Version einreichen. [Apple 2.1 und 3.1.1](https://developer.apple.com/app-store/review/guidelines/#payments) |
| 1 · Review-Zugang | Kontofunktionen müssen ohne Zugriff auf private E-Mail-Postfächer prüfbar sein. | Bestätigtes Testkonto mit leeren Beispieldaten bereitstellen, Zugang ausschließlich in App Store Connect hinterlegen. Nach Kontolöschung für weitere Reviews ersetzen. Mailbestätigung mit produktiver Zielseite erproben. [Apple 2.1](https://developer.apple.com/app-store/review/guidelines/#app-completeness) |
| 2 · Web-Premium | Eine vertrauenswürdige Stelle muss dem Supabase-Konto den Premium-Status zuordnen. Der Client verweist auf keinen externen Kauf. | Vor Freigabe das Geschäftsmodell prüfen. Die Regel für mehrere Plattformen setzt u. a. ein entsprechendes In-App-Angebot voraus. Die Kopplung an ein physisches Produkt ist dadurch nicht automatisch abgedeckt. [Apple 3.1.3(b)](https://developer.apple.com/app-store/review/guidelines/#other-purchase-methods) |

## Links konfigurieren

Die vier Schlüssel stehen in [project.yml](../project.yml#L30). NoyroPrivacyURL, NoyroImprintURL und NoyroSupportURL bleiben bis zur Freigabe leer. NoyroTermsURL verweist auf [Apples Standardlizenz](https://www.apple.com/legal/internet-services/itunes/dev/stdeula/). Eine eigene Lizenz lässt sich dort ersetzen. Nur HTTPS verwenden. Leere Felder erzeugen keine toten Buttons.

Nach Änderungen im Projektordner `xcodegen generate` ausführen und neu archivieren. Der folgende lokale Check liest das tatsächlich gebaute Paket. Er ändert nichts am Archiv und lädt nichts hoch.

```sh
python3 Scripts/check_submission.py "/Pfad/NOYRO.xcarchive"
```

Der Check prüft Bundle-IDs, Versionen, Signaturen, App Group, Datenschutzmanifeste, Linkfelder und versehentlich enthaltene Testinhalte. Bei fehlenden Voraussetzungen endet er mit Status 1. Er bewertet weder Seiteninhalte noch Verträge oder Serververfügbarkeit.

## Geprüft und geändert

| Bereich | Ergebnis |
| --- | --- |
| Lokaler Zugriff | Die zuletzt gespeicherte Konto-ID allein genügt nicht zum Öffnen der Kontodatei. Bei bestätigter Sitzungsungültigkeit wechselt die App aus dem Konto. Bei reiner Netzstörung ist Offline-Arbeit mit passender Keychain-Sitzung möglich. [NoyroStore](../App/NoyroStore.swift#L76) |
| Datenspeicherung | iOS-Dateischutz Complete für Aufgaben einschließlich Altdateien und Widget-Cache. Der Cache ist vom Backup ausgeschlossen. Ritual und Aufgaben sind pro Profil getrennt. Sitzungen liegen gerätegebunden in der Keychain. [LocalVault](../App/LocalVault.swift), [WidgetSnapshot](../Shared/WidgetSnapshot.swift), [CloudKeychain](../App/Cloud/CloudKeychain.swift) |
| Sichtbarkeit | Erinnerungen verraten keine Aufgabentitel. Die App deckt Inhalte in inaktiven Szenen ab. Die vom Nutzer eingerichteten Widgets zeigen weiterhin Titel. Auf einem Gerät bei Sperre und im App-Umschalter nachprüfen. |
| Netzwerk und Konto | HTTPS, keine globale ATS-Ausnahme, keine Weiterleitungen bei API-Anfragen, flüchtige URLSession. Die App enthält die öffentliche Google-Client-ID und den öffentlichen Supabase-Schlüssel. Die Tabellen sperren direkte Zugriffe für Standardnutzer. RPCs prüfen Identität und Sitzung. Lokale Integrationsprüfung bestanden. [Backend](Backend.md) |
| Eingaben und Stabilität | Unbekannte Links werden ignoriert. Veraltete Anfragen dürfen nach einem Profilwechsel nicht in den neuen Plan speichern. Inkonsistente IDs, Zeitwerte und beschädigte Dateien werden vor Verarbeitung abgewiesen. Die Originaldatei bleibt bei Lesefehlern erhalten. [AppRoute](../App/AppRoute.swift), [Plan](../Shared/Plan.swift) |
| Kauf und Konto | Nutzung ohne Anmeldung, Apple-, Google- und E-Mail-Anmeldung, Kontolöschung in der App, verifizierter StoreKit-2-Kauf mit Wiederherstellung und Entzug bei Rückerstattung. Keine externen Zahlungslinks. Monats- und Jahresabo verlängern sich automatisch. |
| Targets | App und Widgets besitzen getrennte Manifeste und passende App-Group-Einträge. Das Testtarget wird nicht ausgeliefert. 1024-Pixel-App-Icon ohne Alpha, Startkonfiguration und Release-Schema geprüft. Keine externen SDKs oder Tracking-Frameworks. |
| Verschlüsselung | Für den aktuellen Stand mit iOS-Systemfunktionen ist ITSAppUsesNonExemptEncryption auf false gesetzt. Bei neuen Bibliotheken oder eigener Kryptografie neu bewerten. [Apple zur Exportdokumentation](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations) |
| Bedienung | Deutsche UI, Hell/Dunkel, Beschriftungen für Symbolaktionen und reduzierte Bewegung vorhanden. VoiceOver, sehr große Schrift, iPad-Fenster, Querformat, Widget-Galerie und Haptik vor Veröffentlichung auf Geräten prüfen. |

Der Sicherheitscheck orientiert sich an [OWASP MASVS](https://mas.owasp.org/MASVS/), insbesondere STORAGE, AUTH, NETWORK, PLATFORM und PRIVACY. Die Prüfung umfasst Quellcode, Build-Artefakte, lokale Testdaten und Simulator. Sie ist kein Penetrationstest oder Zertifikat. Gerätedateischutz ist keine Ende-zu-Ende-Verschlüsselung für die Cloud. Aufgabeninhalte sind serverseitig lesbar. Lokale Kontodateien bleiben nach Abmelden für eine erneute Anmeldung erhalten. Kontolöschung entfernt die Serverdaten und die Datei des aktuellen Geräts. Backups und Offline-Kopien auf anderen Geräten bei der Datenschutzerklärung berücksichtigen.

## Nachprüfung von Build 5

**Anmeldung und Kontolöschung.** Das native [Apple-Bedienelement](../App/IdentityLogin.swift#L102) und der Google-Login sind gleich prominent. Die Apple-Berechtigung wird [erneut geprüft](../App/NoyroStore.swift#L311), wenn die App aktiv wird oder eine Widerrufsmeldung eingeht. Die Prüfung umfasst die Statuslogik und die Kompatibilität alter Sitzungen. Reale Anmeldungen, das Verbergen der E-Mail und ein tatsächlicher Widerruf auf dem Gerät stehen aus. Bei der Kontolöschung werden keine Apple-Aktualisierungstoken vorgehalten. Für Apple-Sitzungen ab Build 5 gibt es den [manuellen Trennschritt](../App/SettingsView.swift#L206) nach [Apple TN3194](https://developer.apple.com/documentation/technotes/tn3194-handling-account-deletions-and-revoking-tokens-for-sign-in-with-apple). Vor Einreichung mit einem Testkonto durchspielen.

**Speicherprüfung.** Das verbleibende Risiko für die lokale Speicherung ist mittel. Der Quellcode schützt Zugangsdaten. Die Prüfung von Gerätesicherungen und Anzeige bei Sperre steht aus.

| Befund | Beleg | Bewertung und nächster Test |
| --- | --- | --- |
| MASVS-STORAGE-1 · MASTG-TEST-0052 | [Keychain](../App/Cloud/CloudKeychain.swift#L44) verwendet `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`. Die Apple-Kennung wird zusammen mit der Sitzung erneuert. | Im Code bestanden. Bei gesperrtem Gerät prüfen, dass keine Sitzung neu geladen wird. |
| MASVS-STORAGE-2 · MASTG-TEST-0053 | Keine Tokenausgabe oder Kopierfunktion für Geheimnisse im App-Code. Die Zwischenablage bekommt nur auf Wunsch die Supportadresse. | Im Code bestanden. Fehler und Login-Abbruch im Geräteprotokoll prüfen. |
| MASVS-STORAGE-2 · MASTG-TEST-0058 | [Pläne](../App/LocalVault.swift#L23) nutzen `.completeFileProtection`, aber keinen Ausschluss von Sicherungen. [Widget-Cache](../Shared/WidgetSnapshot.swift#L67) nutzt `isExcludedFromBackup = true`. | Offen, mittleres Risiko. Originaldaten können in Gerätesicherungen bleiben. Wiederherstellung und Löschhinweis prüfen. Lokale Originale ohne Cloud-Kopie benötigen einen Wiederherstellungsweg. |

- Der lokale [Mailtest](../supabase/tests/email.sh) hat Bestätigung, Rücksprung, PKCE und Passwortlogin bestanden. Der öffentliche SMTP-Versand fehlt. Den [Google-Supportkontakt](Checks/Google-Support.png) im echten Google-Dialog bestätigt, anschließend abgebrochen. Google bleibt im Testmodus.
- Build 5 ist auf dem freigegebenen iPhone installiert. Das Release-Archiv wurde erzeugt. [check_submission.py](../Scripts/check_submission.py) prüft nun auch Apple-Entitlement, URL-Schemes und private Schlüsseldateien. Offene Punkte sind die Signatur für den Vertrieb, Datenschutz und Support sowie der Hinweis zum Impressum.

## Testprotokoll

- Xcode 27.2, iOS 27, 25 von 25 XCTest-Fällen bestanden. Neue Fälle in [ReviewTests.swift](../Tests/ReviewTests.swift) prüfen erlaubte Links, HTTPS, Kontozuordnung, beschädigte Dateien, ungültige Timerwerte, Widget-Daten und Ritualtrennung.
- Der lokale Test [supabase/tests/run.sh](../supabase/tests/run.sh) ist mit isolierter Datenbank, zwei Konten, Sitzungserneuerung, Zugriffstrennung, Premium, Abgleich und Kontolöschung bestanden. Keine Änderungen am gehosteten Projekt in dieser Prüfung.
- Der Simulator mit iOS 26.5 zeigt den Release-Build mit vorhandenen Aufgaben. Datenschutz, Anmeldung und Ritual wurden bedient. Der Kauf wurde per StoreKitTest unter iOS 27 geprüft. Die bekannte Einschränkung von iOS 26.5 steht in der [README](../README.md).
- Der Offline-Check meldet die Entwicklungssignatur des Archivs und die offenen URLs. Eine Prüfung mit signiertem Archiv und echten Links bleibt erforderlich.

## Entwurf für App Review Notes

NOYRO is a German-language task planner. Tap “Überspringen” to use the app locally. Use “+” to add a task and select “Heute” to schedule it. Tap “Fokus starten” to begin a timer. No account is required for these features.

Open the gear icon and choose “Anmelden” for optional account sync. Use the credentials in the App Review Information fields. To delete the account, open the account row in Settings and select “Konto löschen”.

“NOYRO Premium” offers the weekly review and Markdown export as a monthly or annual auto-renewable subscription or a non-consumable lifetime purchase. Existing account entitlements unlock the same features. Use “Käufe wiederherstellen” to restore a purchase. Test purchases with a basic account or signed out. The app does not direct users to an external payment flow.
