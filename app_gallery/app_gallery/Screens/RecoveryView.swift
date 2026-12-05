import SwiftUI

struct RecoveryView: View {
    @Environment(GalleryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var profile: VisitorProfile?
    @State var email = ""
    @State private var key = ""
    @State private var password = ""
    @State private var confirmation = ""
    @State private var error: AccountError?
    @State private var busy = false
    @State private var complete = false
    private var l: Language { store.language }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(profile == nil ? l("Mot de passe oublié", "Forgot password") : l("Clé de secours", "Recovery key"))
                        .font(Ink.serif(34))
                    Spacer()
                    IconButton(symbol: "xmark", label: l("Fermer", "Close")) { dismiss() }
                }
                if let profile {
                    if complete {
                        Text(l("Conservez cette clé dans votre gestionnaire de mots de passe. Elle ne sera affichée qu’une fois.",
                               "Save this key in your password manager. It is shown only once."))
                        Text(verbatim: key).font(.body.monospaced()).textSelection(.enabled)
                    } else {
                        Text(l("Cette clé permet de réinitialiser votre mot de passe sur cet appareil. Générer une clé remplace la précédente.",
                               "Use this key to reset your password on this device. Generating a key replaces your previous one."))
                        EditorialButton(title: l("Générer une clé", "Generate a key"), primary: true) {
                            perform { key = try await VisitorAccounts.shared.issueRecoveryKey(for: profile) }
                        }
                    }
                } else if complete {
                    Text(l("Votre mot de passe a été modifié. Connectez-vous puis générez une nouvelle clé de secours.",
                           "Your password has been changed. Sign in and generate a new recovery key."))
                } else {
                    Text(l("Saisissez la clé de secours générée depuis Mon profil sur cet appareil.",
                           "Enter the recovery key you generated in My profile on this device."))
                    Group {
                        TextField(l("Adresse e-mail", "Email address"), text: $email)
                            .keyboardType(.emailAddress).textContentType(.username)
                        SecureField(l("Clé de secours", "Recovery key"), text: $key)
                        SecureField(l("Nouveau mot de passe (8 caractères minimum)", "New password (at least 8 characters)"), text: $password)
                            .textContentType(.newPassword)
                        SecureField(l("Confirmer le mot de passe", "Confirm password"), text: $confirmation)
                            .textContentType(.newPassword)
                    }
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .padding(12).background(Ink.charcoal)
                    EditorialButton(title: l("Réinitialiser le mot de passe", "Reset password"), primary: true) {
                        guard password == confirmation else { error = .mismatch; return }
                        perform { try await VisitorAccounts.shared.reset(email: email, key: key, password: password) }
                    }
                }
                if let error { Text(error.message(l)) }
                if busy { ProgressView() }
                if complete {
                    EditorialButton(title: l("Terminé", "Done")) { dismiss() }
                }
            }.disabled(busy).padding(24).frame(maxWidth: 620).frame(maxWidth: .infinity)
        }.background(Ink.black.ignoresSafeArea()).foregroundStyle(Ink.paper)
        .interactiveDismissDisabled(busy)
    }

    private func perform(_ operation: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        busy = true
        error = nil
        Task {
            defer { busy = false }
            do {
                try await operation()
                password = ""
                confirmation = ""
                complete = true
            } catch let failure as AccountError { error = failure }
            catch { self.error = .unavailable }
        }
    }
}
