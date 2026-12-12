import SwiftUI
import AuthenticationServices
import CryptoKit

enum IdentityProof {
    static func random() -> String {
        var generator = SystemRandomNumberGenerator()
        return encoded(Data((0..<32).map { _ in UInt8.random(in: .min ... .max, using: &generator) }))
    }
    static func encoded(_ bytes: Data) -> String {
        bytes.base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
    static func challenge(_ verifier: String) -> String {
        encoded(Data(SHA256.hash(data: Data(verifier.utf8))))
    }
    static func emailCode(_ url: URL) -> String? {
        guard url.scheme == "de.noyro.focus", url.host == "auth", url.user == nil,
              url.password == nil, url.port == nil, url.path(percentEncoded: true) == "/callback",
              let fields = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              fields.count == 1, fields.first?.name == "code", let code = fields.first?.value,
              !code.isEmpty, code.count <= 512, url.fragment == nil || url.fragment == "" else { return nil }
        return code
    }
    static func hashed(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

// Installed-app flow. Only a public iOS client ID is bundled. No OAuth client secret.
struct GoogleChallenge {
    let clientID: String
    let state = IdentityProof.random()
    let verifier = IdentityProof.random()
    let nonce = IdentityProof.random()
    var scheme: String { clientID.split(separator: ".").reversed().joined(separator: ".") }
    var redirect: String { scheme + ":/oauthredirect" }

    static var configured: GoogleChallenge? {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "NoyroGoogleClientID") as? String,
              id.hasSuffix(".apps.googleusercontent.com"), !id.contains("/") else { return nil }
        return GoogleChallenge(clientID: id)
    }

    var requestURL: URL? {
        let challenge = IdentityProof.challenge(verifier)
        var url = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")
        url?.queryItems = [
            .init(name: "client_id", value: clientID), .init(name: "redirect_uri", value: redirect),
            .init(name: "response_type", value: "code"), .init(name: "scope", value: "openid email"),
            .init(name: "code_challenge", value: challenge), .init(name: "code_challenge_method", value: "S256"),
            .init(name: "state", value: state), .init(name: "nonce", value: IdentityProof.hashed(nonce))
        ]
        return url?.url
    }

    func code(from url: URL) throws -> String {
        guard url.scheme == scheme, url.host == nil, url.user == nil, url.fragment == nil,
              url.path(percentEncoded: true) == "/oauthredirect",
              let fields = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              fields.filter({ $0.name == "state" }).map(\.value) == [state],
              !fields.contains(where: { $0.name == "error" }),
              fields.filter({ $0.name == "code" }).count == 1,
              let value = fields.first(where: { $0.name == "code" })?.value, !value.isEmpty
        else { throw CloudError.invalidResponse }
        return value
    }

    func exchange(_ callback: URL) async throws -> CloudIdentity {
        let code = try code(from: callback)
        guard let url = URL(string: "https://oauth2.googleapis.com/token") else { throw CloudError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var form = URLComponents()
        form.queryItems = [
            .init(name: "client_id", value: clientID), .init(name: "code", value: code),
            .init(name: "code_verifier", value: verifier), .init(name: "redirect_uri", value: redirect),
            .init(name: "grant_type", value: "authorization_code")
        ]
        request.httpBody = form.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        let session = CloudAPI.makeSession()
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: request, delegate: NoRedirects())
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw CloudError.invalidResponse }
        struct Token: Decodable { let id_token: String }
        let token = try JSONDecoder().decode(Token.self, from: data)
        return .identity(.google, token: token.id_token, nonce: nonce)
    }
}

struct IdentityButtons: View {
    @Environment(\.colorScheme) private var colors
    @Environment(\.webAuthenticationSession) private var webSession
    @State private var nonce: String?
    @Binding var working: Bool
    @Binding var notice: String?
    let submit: (CloudIdentity) -> Void

    var body: some View {
        VStack(spacing: 12) {
            SignInWithAppleButton(.continue) { request in
                let value = IdentityProof.random()
                nonce = value
                request.requestedScopes = [.email]
                request.nonce = IdentityProof.hashed(value)
                notice = nil
            } onCompletion: { result in
                defer { nonce = nil }
                do {
                    let authorization = try result.get()
                    guard let credentials = authorization.credential as? ASAuthorizationAppleIDCredential,
                          let bytes = credentials.identityToken,
                          let token = String(data: bytes, encoding: .utf8), let nonce else {
                        throw CloudError.invalidResponse
                    }
                    submit(.identity(.apple, token: token, nonce: nonce, appleUser: credentials.user))
                } catch let error as ASAuthorizationError where error.code == .canceled {
                    return
                } catch { notice = "Anmeldung mit Apple fehlgeschlagen." }
            }
            .signInWithAppleButtonStyle(colors == .dark ? .white : .black)
            .frame(height: 52).clipShape(.capsule)
            if let google = GoogleChallenge.configured {
                Button {
                    working = true
                    notice = nil
                    Task {
                        do {
                            guard let url = google.requestURL else { throw CloudError.invalidResponse }
                            let response = try await webSession.authenticate(using: url, callback: .customScheme(google.scheme), additionalHeaderFields: [:])
                            let identity = try await google.exchange(response)
                            working = false
                            submit(identity)
                        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
                            working = false
                        } catch {
                            working = false
                            notice = "Anmeldung mit Google fehlgeschlagen."
                        }
                    }
                } label: {
                    HStack(spacing: 0) {
                        Image("GoogleSignIn").renderingMode(.original).accessibilityHidden(true)
                        Text("Mit Google fortfahren")
                            .font(.custom("GoogleSans-TextMedium", size: 17, relativeTo: .body))
                            .foregroundStyle(Color(white: 31.0 / 255))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.leading, 4).padding(.trailing, 16).padding(.vertical, 4)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Color(white: 242.0 / 255), in: Capsule())
                    .contentShape(Capsule())
                }.buttonStyle(.plain)
            }
        }
    }
}
