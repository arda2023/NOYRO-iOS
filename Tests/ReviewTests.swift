import XCTest
@testable import NOYRO

final class ReviewTests: XCTestCase {
    func testLinksRequireKnownActionAndExactFormat() throws {
        let id = UUID()
        let routes: [(String, AppRoute)] = [("today", .today), ("capture", .capture), ("focus", .focus(nil)),
                                            ("item/\(id)", .item(id)), ("focus/\(id)", .focus(id))]
        for (path, route) in routes {
            let url = try XCTUnwrap(URL(string: "noyro://" + path))
            XCTAssertEqual(AppRoute(url), route)
        }
        for value in ["other://today", "noyro://wrong", "noyro://focus?x=1", "noyro://item",
                      "noyro://focus#text", "noyro://capture/more", "noyro://item/extra/\(id)"] {
            XCTAssertNil(AppRoute(try XCTUnwrap(URL(string: value))))
        }
    }

    func testPublicLinksAreHTTPSOnly() {
        for value in [nil, "", "http://example.org", "https://local", "noyro://capture", "https://name@example.org"] {
            XCTAssertNil(PublicPage.validate(value))
        }
        XCTAssertNotNil(PublicPage.validate("https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"))
    }

    @MainActor
    func testOwnerNeedsMatchingKeychainEvenOffline() throws {
        let key = "ny.review." + UUID().uuidString
        let keychain = CloudKeychain(service: key)
        defer { keychain.clear(); UserDefaults.standard.removeObject(forKey: key + ".signedOut") }
        let owner = UUID()
        XCTAssertNil(try NoyroStore.cachedOwner(owner, in: keychain))
        try keychain.save(CloudSession(id: owner, accessToken: "test", refreshToken: "test", expiresAt: .distantPast))
        XCTAssertEqual(try NoyroStore.cachedOwner(owner, in: keychain), owner)
        XCTAssertNil(try NoyroStore.cachedOwner(nil, in: keychain))
        XCTAssertNil(try NoyroStore.cachedOwner(UUID(), in: keychain))
        keychain.clear()
        XCTAssertNil(try NoyroStore.cachedOwner(owner, in: keychain))
    }

    func testCorruptPlanIsPreserved() throws {
        let vault = LocalVault(directory: .temporaryDirectory.appending(path: UUID().uuidString))
        defer { try? FileManager.default.removeItem(at: vault.directory) }
        let task = NoyroItem(title: "Privat")
        try vault.write(Plan(items: [task, task]), for: nil)
        let bytes = try Data(contentsOf: vault.path(nil))
        XCTAssertThrowsError(try vault.read(nil))
        XCTAssertEqual(try Data(contentsOf: vault.path(nil)), bytes)
        try Data([0,1,2]).write(to: vault.path(nil))
        XCTAssertThrowsError(try vault.read(nil))
        XCTAssertEqual(try Data(contentsOf: vault.path(nil)), Data([0,1,2]))
    }

    func testBadCloudDurationsDoNotReachTimer() throws {
        let record = try CloudRecord(NoyroItem(title: "Test", minutes: Int.max), encoder: JSONEncoder())
        XCTAssertThrowsError(try record.item(decoder: JSONDecoder()))
        var session = FocusSession(itemID: nil, minutes: 5)
        session.duration = Double.greatestFiniteMagnitude
        XCTAssertFalse(Plan(session: session).isValid)
    }

    func testWidgetCacheHasNoStepsOrRitualAndIsExcludedFromBackup() throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let task = NoyroItem(title: "Heute", day: .now, steps: [StepItem(title: "Geheimer Schritt")])
        let plan = Plan(ritual: Ritual(title: "Privates Ritual"), items: [task])
        try WidgetSnapshot(plan: plan).persist(to: file)
        let bytes = try Data(contentsOf: file)
        XCTAssertEqual(try JSONDecoder().decode(WidgetSnapshot.self, from: bytes).rows.first?.title, "Heute")
        XCTAssertFalse(String(decoding: bytes, as: UTF8.self).contains("Geheimer Schritt"))
        XCTAssertFalse(String(decoding: bytes, as: UTF8.self).contains("Privates Ritual"))
        XCTAssertEqual(try file.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
    }

    func testLocalRitualDoesNotLeaveAccount() throws {
        let vault = LocalVault(directory: .temporaryDirectory.appending(path: UUID().uuidString))
        defer { try? FileManager.default.removeItem(at: vault.directory) }
        let owner = UUID()
        try vault.write(Plan(ritual: Ritual(enabled: true, title: "Test")), for: owner)
        XCTAssertNil(try vault.read(nil).ritual)
        XCTAssertNil(try vault.read(UUID()).ritual)
        XCTAssertEqual(try vault.read(owner).ritual?.title, "Test")
    }
}

extension ReviewTests {
    @MainActor
    func testAppleRevocationAndSessionCompatibility() throws {
        XCTAssertTrue(NoyroStore.invalidAppleCredential(.revoked))
        XCTAssertTrue(NoyroStore.invalidAppleCredential(.notFound))
        XCTAssertFalse(NoyroStore.invalidAppleCredential(.authorized))
        XCTAssertFalse(NoyroStore.invalidAppleCredential(.transferred))
        var saved = CloudSession(id: UUID(), accessToken: "test", refreshToken: "test", expiresAt: .now)
        let legacy = try JSONEncoder().encode(saved)
        XCTAssertFalse(String(decoding: legacy, as: UTF8.self).contains("appleUser"))
        XCTAssertNil(try JSONDecoder().decode(CloudSession.self, from: legacy).appleUser)
        saved.appleUser = "apple-test"
        let updated = try JSONEncoder().encode(saved)
        XCTAssertEqual(try JSONDecoder().decode(CloudSession.self, from: updated).appleUser, "apple-test")
    }

    func testInstalledLoginConfiguration() throws {
        let client = try XCTUnwrap(GoogleChallenge.configured)
        let types = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]])
        let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        XCTAssertTrue(schemes.contains(client.scheme))
        XCTAssertTrue(schemes.contains("de.noyro.focus"))
        let url = try XCTUnwrap(client.requestURL)
        let items = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        XCTAssertEqual(items.first { $0.name == "scope" }?.value, "openid email")
        XCTAssertEqual(items.first { $0.name == "redirect_uri" }?.value, client.scheme + ":/oauthredirect")
        XCTAssertEqual(items.first { $0.name == "code_challenge" }?.value, IdentityProof.challenge(client.verifier))
        XCTAssertEqual(items.first { $0.name == "code_challenge_method" }?.value, "S256")
        XCTAssertNil(items.first { $0.name == "client_secret" })
    }

    func testSignupCallbacksRequireExactRoute() throws {
        let base = "de.noyro.focus://auth/callback"
        XCTAssertEqual(IdentityProof.emailCode(try XCTUnwrap(URL(string: base + "?code=abc"))), "abc")
        for value in ["noyro://auth/callback?code=abc", base + "?code=1&code=2",
                      base + "?code=", base + "#access_token=test", base + "?code=a#bad",
                      "de.noyro.focus://user@auth/callback?code=a"] {
            XCTAssertNil(IdentityProof.emailCode(try XCTUnwrap(URL(string: value))))
        }
    }

    func testPKCEAndIdentityNonce() throws {
        let value = IdentityProof.random()
        XCTAssertEqual(value.count, 43)
        XCTAssertNotEqual(value, IdentityProof.random())
        XCTAssertEqual(IdentityProof.challenge("dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"),
                       "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        XCTAssertEqual(IdentityProof.hashed("abc"),
                       "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }

    func testGoogleCallbackBindsStateAndScheme() throws {
        let login = GoogleChallenge(clientID: "123-example.apps.googleusercontent.com")
        let callback = login.redirect + "?code=abc&state=" + login.state
        XCTAssertEqual(try login.code(from: XCTUnwrap(URL(string: callback))), "abc")
        for text in [callback + "&code=replay", callback + "&state=other",
                     callback.replacingOccurrences(of: login.state, with: "wrong"),
                     callback.replacingOccurrences(of: "oauthredirect", with: "other"),
                     callback.replacingOccurrences(of: login.scheme, with: "noyro")] {
            XCTAssertThrowsError(try login.code(from: XCTUnwrap(URL(string: text))))
        }
        let url = try XCTUnwrap(login.requestURL?.absoluteString)
        XCTAssertFalse(url.contains(login.verifier))
        XCTAssertFalse(url.contains(login.nonce))
        XCTAssertTrue(url.contains(IdentityProof.hashed(login.nonce)))
    }
}
