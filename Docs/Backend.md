# NOYRO Cloud

Die iOS-App nutzt das Supabase-Projekt **Todo** (`eyasgoszfwnfxdrifahh`, eu-west-2). Am 12.12.2026 war das Ziel vor der Migration leer in `public`, Auth und Storage. Die CLI hat die Migration `supabase/migrations/20261212145000_noyro_cloud.sql` eingespielt. Sie legt zwei Tabellen und zwei RPCs mit Präfix `noyro_` an. Sie verändert keine bestehenden Tabellen oder Auth-Einstellungen.

## Anmelden in Build 5

Im gehosteten Projekt Todo sind Apple, Google und E-Mail aktiviert. Die öffentlichen Auth-Einstellungen wurden abgefragt. Für Google wurde die Client-ID zusätzlich in der Verwaltung abgeglichen. Die Freischaltung der Anbieter allein prüft weder eine echte Anmeldung noch den Tokenaustausch.

- **Google** verwendet den öffentlichen iOS-Client von [NOYRO](https://console.cloud.google.com/auth/clients?project=noyro-focus-6846465682) mit de.noyro.focus. Als Support- und Technikkontakt ist kontakt@noyro.de gespeichert. Die Adresse hat nur die Rolle OAuth Config Editor und ist der eingetragene Testnutzer. Projekt bleibt im Testmodus. Im Simulator wurden der Login, die [Supportadresse](Checks/Google-Support.png) und der Abbruch geprüft. Vor der Freigabe mit einem echten Testkonto anmelden, Abgleich und Abmeldung prüfen, die öffentlichen Seiten eintragen und die Zielgruppe freigeben. Die App fordert nur openid und email an. ASWebAuthenticationSession verwendet den umgekehrten Clientnamen, einen zufälligen Statuswert, PKCE mit S256 und eine Nonce. Der Nonce-Abgleich in Supabase ist aktiv. [Google für native Apps](https://developers.google.com/identity/protocols/oauth2/native-app) · [Supabase mit Google](https://supabase.com/docs/guides/auth/social-login/auth-google)
- **Apple** verwendet die native Signaturberechtigung und die Bundle-ID als Audience. Bei Apple und Google leitet die App den Identitätsnachweis und die ursprüngliche Nonce an Supabase weiter. In die Keychain gelangen die Supabase-Sitzung und bei neuen Apple-Anmeldungen die Apple-Nutzerkennung. Die App prüft die Apple-Berechtigung beim Aktivieren und nach einem Widerrufshinweis. Alte Sitzungen ohne Apple-Kennung erhalten diese beim nächsten Apple-Login. Es gibt keinen serverseitigen Apple-Schlüssel und keinen automatischen Aufruf von Apples Widerrufs-API. Bei Kontolöschung aus einer erkannten Apple-Sitzung verweist die App nach der Löschung auf den manuellen Widerruf nach [TN3194](https://developer.apple.com/documentation/technotes/tn3194-handling-account-deletions-and-revoking-tokens-for-sign-in-with-apple). Das Verhalten auf einem angemeldeten Gerät prüfen, auch mit verdeckter E-Mail.
- **E-Mail** erfordert Bestätigung und mindestens acht Passwortzeichen. Site URL und erlaubter Rücksprung sind `de.noyro.focus://auth/callback`. Bleibt die Kontoansicht geöffnet, tauscht sie den zurückgegebenen Code mit dem einmaligen PKCE-Verifier aus. Nach einem Neustart oder Wechsel des Geräts kann man sich nach der Bestätigung regulär anmelden. Bei einer späteren Web-Registrierung HTTPS-Ziele separat freigeben und die App-Rückleitung erhalten. Es gibt derzeit keine öffentliche Registrierung auf noyro.de.

**Versand offen.** Der [Standardversand](https://supabase.com/docs/guides/auth/auth-smtp) ist auf das Supabase-Team beschränkt. Für öffentliche Registrierungen unter [SMTP](https://supabase.com/dashboard/project/eyasgoszfwnfxdrifahh/auth/smtp) einen dedizierten Versandzugang hinterlegen, die Absenderdomain und Zustellung an eine externe Testadresse prüfen. Keine Postfachpasswörter oder Server-Schlüssel ins Projekt legen. Die Weiterleitung von kontakt@noyro.de an Gmail ermöglicht keinen automatischen Versand aus Supabase.

**Lokaler Mailtest.** `supabase/tests/email.sh` startet ein eigenes Supabase-Projekt mit Mailpit auf den Ports 59340–59343. Es prüft die Registrierung, die Bestätigungsnachricht, die genaue Rücksprungadresse, PKCE und die anschließende Anmeldung per Passwort. Es nutzt eine reservierte Testadresse und keine externen Empfänger.

**Darstellung.** Die Google-Grafiken sind unveränderte iOS-Ressourcen aus den [Branding-Vorgaben](https://developers.google.com/identity/branding-guidelines). Die App enthält eine lateinische Teilmenge von [Google Sans](https://github.com/google/fonts/tree/main/ofl/googlesans) in Medium mit der OFL-Lizenz in App/Fonts.

## Aufruf aus der App

Eine Instanz von `CloudService()` pro App auf dem MainActor halten. Für iOS 26 im Swift-5-Sprachmodus sind Foundation, Observation und Security ausreichend. Die App beobachtet `userID`, `email` und `isPremium`. Sie liest die Identität erst nach einem erfolgreichen Serverabgleich aus.

| Methode | Verhalten |
| --- | --- |
| `restore()` | Lädt eine gespeicherte Sitzung, prüft das Konto online und aktualisiert Premium. Ohne Sitzung bleibt die App abgemeldet. Bei einem Netzwerkfehler bleibt die gespeicherte Sitzung für den nächsten Versuch erhalten. |
| `signIn(email:password:)` | Meldet per Passwort an. Ein Kontowechsel wird erst nach erfolgreicher Prüfung und Speicherung sichtbar. |
| `signUp(email:password:)` | Todo verlangt E-Mail-Bestätigung. Ohne Sitzung bleibt `userID == nil`. Nach der Bestätigung erneut anmelden. Eine Antwort ohne Sitzung belegt nicht, dass die Adresse neu ist. |
| `sync(_:)` | Sendet die Aufgaben des aktiven Kontos und liefert den gesamten zusammengeführten Stand mit Tombstones. Aktualisiert auch Premium. `sync([])` lädt nur herunter. |
| `signOut()` | Verwirft den lokalen Zugang sofort. Der Widerruf der aktuellen Sitzung auf dem Server erfolgt nach Möglichkeit. Offline kann er ausbleiben. Andere Geräte bleiben angemeldet. |
| `deleteAccount()` | Löscht nach expliziter Nutzerentscheidung das eigene Supabase-Auth-Konto einschließlich Sitzungen, Aufgaben und Premium-Zeile. Räumt danach den lokalen Zugang auf. |

**Kontotrennung auf dem Gerät.** Die App muss vor dem Upload den Plan für genau die aktuelle `userID` laden. `NoyroItem` enthält keine Eigentümer-ID. Die Cloud kann eine vom Aufrufer falsch zugeordnete Liste nicht erkennen. Gastdaten nur nach bewusster Übernahme senden. Nach jedem `await` vor dem Speichern die Eigentümer-ID erneut prüfen. Während des Abgleichs entstandene Änderungen mit dem Ergebnis zusammenführen. Lokale Dateien, Widgets und Erinnerungen bleiben in Verantwortung der App. Beim Abmelden den lokalen Plan wechseln und nach Kontolöschung auch die Datei des alten Kontos entfernen.

Überlappende Aufrufe liefern `CloudError.busy`. Die App kann Änderungen bündeln und später für dasselbe Konto erneut senden. Abmelden invalidiert laufende Vorgänge. Späte Antworten dürfen keine neue Sitzung überschreiben. Bereits beim Server eingegangene Änderungen können abgeschlossen werden. Bei `CloudError.signedOut` erneut anmelden. HTTP-Fehler enthalten Status und optional einen Fehlercode. Netzwerkfehler und Keychain-Fehler sind separat behandelbar. Bei unklarer Antwort nach Kontolöschung den Sitzungsstatus erneut prüfen.

## Sitzungen und Rechte

Die App verwendet eine flüchtige URLSession ohne Cookies, Cache oder Weiterleitungen. URL und öffentlicher Publishable Key stehen in `App/Cloud/SupabaseProject.swift`. Das Passwort geht nur an Supabase Auth. Access- und Refresh-Token liegen gemeinsam im gerätegebundenen Keychain-Eintrag mit `WhenUnlockedThisDeviceOnly`. Die App speichert in UserDefaults nur eine Abmeldemarkierung für den Fall, dass die Keychain beim Löschen gesperrt ist.

Der Dienst erneuert den Zugang innerhalb von 60 Sekunden vor Ablauf oder nach HTTP 401 höchstens einmal pro Vorgang. Er speichert rotierte Tokens vor der nächsten Anfrage. Bei endgültig ungültiger Sitzung löscht er den Zugang. Details zu Rotation und Sitzungs-ID enthält die [Supabase-Dokumentation zu Sitzungen](https://supabase.com/docs/guides/auth/sessions).

Beide Tabellen haben RLS mit standardmäßiger Verweigerung und keine direkten Rechte für `anon` oder `authenticated`. Nur angemeldete Clients dürfen die RPCs ausführen. Die Funktionen laufen mit `security definer`, leerem Suchpfad und qualifizierten Tabellennamen. Sie verlangen Übereinstimmung von `p_account` und `auth.uid()`, eine passende aktive Sitzungszeile zur JWT-Sitzungs-ID und ein nicht gesperrtes Konto. Pro Konto serialisiert ein Transaktionslock Sync und Löschung.

**Grenze der Kontolöschung.** Das Auth-Konto gehört zum gesamten Projekt Todo. Vor einer späteren gemeinsamen Nutzung mit anderen Apps müssen alle Verknüpfungen zu `auth.users` und etwaige Storage-Objekte geprüft werden. Die Lösch-RPC akzeptiert ausschließlich das eigene Konto. Die Migration selbst löscht keine Nutzerdaten. Siehe [Supabase zur Benutzerverwaltung](https://supabase.com/docs/guides/auth/managing-user-data).

## Konflikte und Tombstones

- Primärschlüssel ist das Paar aus Konto- und Aufgaben-UUID. Eine RPC-Transaktion sortiert doppelte IDs, übernimmt nur höhere Versionen und liefert den Stand des Kontos in UUID-Reihenfolge als JSON-Objekt mit einem Array. Das Array vermeidet das übliche Zeilenlimit einer Tabellenabfrage.
- Pro Aufgabe gewinnt die neueste Änderung (LWW). Die Version ist das Maximum aus `updatedAt` und, wenn vorhanden, `deletedAt` in Sekunden seit Apples Referenzdatum 01.01.2001 UTC. Bei Gleichstand gewinnt eine Löschung, danach das lexikografisch größere Base64-Payload in C-Sortierung. Gerätedaten und Uhrzeit müssen stimmen. Änderungen an unterschiedlichen Feldern derselben Aufgabe werden nicht einzeln kombiniert.
- Beim Löschen beide Zeiten setzen. Tombstones dauerhaft mitsenden und nur in der Anzeige filtern. Weglassen ist keine Löschung. Eine Wiederherstellung benötigt einen neueren Zeitstempel und `deletedAt == nil`.
- Die App codiert das vollständige Codable-Objekt mit sortierten Schlüsseln als Base64-kodiertes JSON. Base64 ist keine Verschlüsselung. PostgreSQL vergleicht die Zeit als `float8`. Beim Rücklesen gilt die exakte Zeit aus dem Payload, da die JSONB-Projektion den Zahlenwert runden kann. ID, Löschstatus und Version werden geprüft. Bei nicht lesbaren Daten schlägt der gesamte Abruf fehl. Neue Modellfelder müssen mit älteren Payloads kompatibel bleiben.
- Es ist ein vollständiger Abgleich ohne Pagination. Request-Größe, Speicherbedarf und Laufzeit steigen mit dem Bestand einschließlich Tombstones. Bei deutlich größeren Datenmengen wäre ein inkrementeller Abgleich sinnvoll.

## Konto-Premium

Eine Zeile in `public.noyro_premium` mit der Auth-UUID in `account_id` gewährt Premium. `expires_at IS NULL` steht für dauerhaft, ein zukünftiger Zeitpunkt für zeitlich begrenzten Zugang. Ohne Zeile oder nach Ablauf ist Premium aus. Die Datenbank verwendet ihre eigene Uhr. Nur eine vertrauenswürdige Administration oder ein Backend mit verifiziertem Kaufnachweis darf die Zeile anlegen, aktualisieren oder entfernen. Keine privilegierten Schlüssel in die App übernehmen.

Der zurückgegebene Wert gilt zum Zeitpunkt der letzten Kontoabfrage oder Synchronisierung. Nach Ablauf, Erstattung oder manueller Vergabe mit `sync([])` aktualisieren. StoreKit-Entitlements werden separat ausgewertet. Dieser Dienst schreibt keine Käufe vom Gerät in die Datenbank. Für eine automatische Kontogutschrift wäre eine serverseitige Kaufprüfung samt Kontozuordnung erforderlich.

## Verifikation und Betrieb

Im Projektroot `supabase/tests/run.sh` auf macOS mit Xcode, Docker, Supabase CLI 3 und jq ausführen. Die Ports 59240–59242 müssen frei sein. Das Skript prüft den Swift-Code für iOS 26, führt die SQL-Assertions in einer leeren PostgreSQL-17-Instanz aus und startet ein temporäres lokales Supabase-Projekt ohne Mailversand. Es kompiliert den Integrationstest mit einer Loopback-Konfiguration und einem Sitzungsspeicher im RAM statt der produktiven Konfiguration. Die iOS-Keychain wird dabei nur kompiliert. Der Test räumt den eigenen Stack und dessen Daten anschließend auf.

Geprüft werden unter anderem RLS und RPC-Rechte, zwei Konten mit derselben Task-ID, konkurrierende Versionen, Bestätigung ohne Sitzung, verspätete Antworten, Token-Rotation, Premium, über 1.000 Aufgaben und Kontolöschung. Die SQL-Fixture `supabase/tests/cloud.sql` ausschließlich in einer leeren Wegwerfdatenbank verwenden.

Vor künftigen Migrationen Projekt und vollständige Änderungsliste kontrollieren. Für den reinen Probelauf in diesem Projekt genügt `supabase db push --remote=eyasgoszfwnfxdrifahh --skip-vault --dry-run`. Bereits angewandte Migrationen unverändert lassen. Niemals einen Reset gegen Todo ausführen.

## Eigene Kategorien ab Build 6

Die fünf bisherigen Kategorien behalten ihre ursprünglichen Schlüssel. Eigene Kategorien haben eine UUID, einen Namen und eine sRGB-Farbe. Einträge verweisen per UUID auf ihre Kategorie. Die Bibliothek liegt getrennt von den Aufgaben in der jeweiligen Plandatei. Änderungen an Name und Farbe verändern keine Aufgabentexte oder Termine.

Für den bestehenden RPC erzeugt Plan.syncRows pro Kategorie eine eigene Zeile mit Versionszeit und categoryDefinition. Die Hülle erscheint älteren Clients als leerer Löschmarker und wird vom aktuellen Client vor der Aufgabenverarbeitung getrennt. Auch ungenutzte Kategorien werden abgeglichen. Der Wert removed markiert eine entfernte Kategorie ohne Namen und Farbe. Die zugehörigen Aufgaben bleiben erhalten. Für Änderungen an Kategorien auf mehreren Geräten überall Build 6 oder neuer verwenden. Ältere Clients können beim Bearbeiten eines Eintrags seine unbekannten Zusatzfelder verwerfen.

Der lokale Integrationstest prüft Erstellen, Laden, Umbenennen und Entfernen, einschließlich einer parallelen Titeländerung. Dafür ist keine zusätzliche Datenbankmigration nötig.
