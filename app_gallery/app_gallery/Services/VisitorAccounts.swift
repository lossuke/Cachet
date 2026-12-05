import CryptoKit
import CommonCrypto
import Foundation
import Security

nonisolated enum CourtesyTitle: String, Codable, CaseIterable {
    case madame, monsieur

    @MainActor func label(_ l: Language) -> String {
        switch self {
        case .madame: l("Madame", "Ms")
        case .monsieur: l("Monsieur", "Mr")
        }
    }
}

nonisolated struct VisitorName: Codable, Sendable {
    var title: CourtesyTitle?
    var family = ""
    var given = ""
}

nonisolated struct VisitorProfile: Codable, Sendable {
    let id: UUID
    let email: String
    let name: VisitorName?
}

enum AccountAction { case signIn, register }

enum AccountError: Error {
    case invalidRecovery, missingName, invalidEmail, weakPassword, mismatch, invalidCredentials, duplicate, unavailable, created

    func message(_ l: Language) -> String {
        switch self {
        case .invalidRecovery: l("Vérifiez l’adresse et la clé de secours de ce compte.", "Check the email address and recovery key for this account.")
        case .missingName: l("Indiquez votre nom et votre prénom.", "Enter your last name and first name.")
        case .invalidEmail: l("Saisissez une adresse e-mail valide.", "Enter a valid email address.")
        case .weakPassword: l("Choisissez un mot de passe d’au moins 8 caractères.", "Choose a password with at least 8 characters.")
        case .mismatch: l("Les deux mots de passe doivent être identiques.", "The passwords must match.")
        case .invalidCredentials: l("Adresse e-mail ou mot de passe incorrect.", "Incorrect email address or password.")
        case .duplicate: l("Un compte existe déjà avec cette adresse sur cet appareil.", "There is already an account with this address on this device.")
        case .unavailable: l("Impossible d’ouvrir le profil. Déverrouillez l’appareil et réessayez.", "Could not open the profile. Unlock your device and try again.")
        case .created: l("Votre compte a été créé. Connectez-vous pour ouvrir votre carnet.", "Your account was created. Sign in to open your journal.")
        }
    }
}

actor VisitorAccounts {
    static let shared = VisitorAccounts()
    private struct Credential: Codable {
        let id: UUID
        let name: VisitorName?
        var recoveryDigest: Data?
        let salt: [UInt8]
        let verifier: [UInt8]
    }

    @concurrent static func authenticate(_ action: AccountAction, email input: String, password: String, name: VisitorName) async throws -> VisitorProfile {
        let email = try normalizedEmail(input)
        let query = accountQuery(email)
        switch action {
        case .register:
            let name = VisitorName(title: name.title, family: name.family.trimmingCharacters(in: .whitespacesAndNewlines),
                                   given: name.given.trimmingCharacters(in: .whitespacesAndNewlines))
            guard !name.family.isEmpty, !name.given.isEmpty else { throw AccountError.missingName }
            guard password.count >= 8 else { throw AccountError.weakPassword }
            let credential = try Self.credential(id: UUID(), name: name, password: password)
            var item = query
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            item[kSecValueData as String] = try JSONEncoder().encode(credential)
            let status = SecItemAdd(item as CFDictionary, nil)
            if status == errSecDuplicateItem { throw AccountError.duplicate }
            guard status == errSecSuccess else { throw AccountError.unavailable }
            return VisitorProfile(id: credential.id, email: email, name: credential.name)
        case .signIn:
            let credential = try Self.load(email)
            let candidate = try derive(password, salt: credential.salt)
            var difference: UInt8 = 0
            for i in candidate.indices { difference |= candidate[i] ^ credential.verifier[i] }
            guard difference == 0 else { throw AccountError.invalidCredentials }
            return VisitorProfile(id: credential.id, email: email, name: credential.name)
        }
    }

    private static func normalizedEmail(_ input: String) throws -> String {
        let email = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard email.range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#, options: .regularExpression) != nil else {
            throw AccountError.invalidEmail
        }
        return email
    }

    private static func accountQuery(_ email: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "cachet.visitor-account.v1",
         kSecAttrAccount as String: email]
    }

    private static func load(_ email: String) throws -> Credential {
        var query = accountQuery(email)
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { throw AccountError.invalidCredentials }
        guard status == errSecSuccess, let data = result as? Data,
              let credential = try? JSONDecoder().decode(Credential.self, from: data),
              credential.salt.count == 16, credential.verifier.count == 32 else { throw AccountError.unavailable }
        return credential
    }

    private static func credential(id: UUID, name: VisitorName?, password: String) throws -> Credential {
        var salt = [UInt8](repeating: 0, count: 16)
        guard SecRandomCopyBytes(kSecRandomDefault, salt.count, &salt) == errSecSuccess else { throw AccountError.unavailable }
        return Credential(id: id, name: name, salt: salt, verifier: try derive(password, salt: salt))
    }

    private func update(_ credential: Credential, email: String) throws {
        let attributes = [kSecValueData as String: try JSONEncoder().encode(credential)]
        guard SecItemUpdate(Self.accountQuery(email) as CFDictionary, attributes as CFDictionary) == errSecSuccess else {
            throw AccountError.unavailable
        }
    }

    func issueRecoveryKey(for profile: VisitorProfile) throws -> String {
        var credential = try Self.load(profile.email)
        guard credential.id == profile.id else { throw AccountError.unavailable }
        var bytes = [UInt8](repeating: 0, count: 16)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else { throw AccountError.unavailable }
        let groups = stride(from: 0, to: bytes.count, by: 2).map { String(format: "%02X%02X", bytes[$0], bytes[$0 + 1]) }
        credential.recoveryDigest = Data(SHA256.hash(data: Data(groups.joined().utf8)))
        try update(credential, email: profile.email)
        return groups.joined(separator: "-")
    }

    func reset(email input: String, key: String, password: String) throws {
        let email = try Self.normalizedEmail(input)
        guard password.count >= 8 else { throw AccountError.weakPassword }
        let credential: Credential
        do { credential = try Self.load(email) }
        catch AccountError.invalidCredentials { throw AccountError.invalidRecovery }
        let normalized = key.uppercased().filter { !$0.isWhitespace && $0 != "-" }
        let digest = Data(SHA256.hash(data: Data(normalized.utf8)))
        guard credential.recoveryDigest == digest else { throw AccountError.invalidRecovery }
        // Un seul remplacement du trousseau change le mot de passe et consomme la clé.
        try update(Self.credential(id: credential.id, name: credential.name, password: password), email: email)
    }

    private static func derive(_ password: String, salt: [UInt8]) throws -> [UInt8] {
        var key = [UInt8](repeating: 0, count: 32)
        let status = CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), password, password.utf8.count,
                                          salt, salt.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                                          600_000, &key, key.count)
        guard status == kCCSuccess else { throw AccountError.unavailable }
        return key
    }
}
