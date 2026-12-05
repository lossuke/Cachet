import SwiftUI

struct ProfileView: View {
    @Environment(GalleryStore.self) private var store
    @State private var managingKey = false
    let studio, favorites: () -> Void
    let editing: (Bool) -> Void
    private var l: Language { store.language }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Masthead(studio: studio)
                PageTitle(kicker: l("Espace visiteur", "Visitor space"), title: l("Mon profil", "My profile"))
                    .padding(18).frame(minHeight: 112, alignment: .bottomLeading)
                    .background {
                        GeometryReader { bounds in
                            Image("art-trame").resizable().scaledToFill()
                                .frame(width: bounds.size.width, height: bounds.size.height).clipped()
                                .overlay(LinearGradient(colors: [Ink.black.opacity(0.95), Ink.black.opacity(0.78), Ink.black.opacity(0.15)],
                                                        startPoint: .leading, endPoint: .trailing))
                        }.allowsHitTesting(false).accessibilityHidden(true)
                    }
                if let profile = store.profile {
                    Caption(l("Compte connecté", "Signed in"))
                    if let name = profile.name {
                        Text(verbatim: [name.title?.label(l), name.given, name.family].compactMap { $0 }.joined(separator: " "))
                            .font(Ink.serif(32))
                    }
                    Text(verbatim: profile.email).font(Ink.serif(29)).textSelection(.enabled)
                        .accessibilityIdentifier("profile-email")
                    Seam()
                    Text(l("Votre carnet personnel est enregistré sur cet appareil.",
                           "Your personal journal is saved on this device.")).foregroundStyle(Ink.stone)
                    EditorialButton(title: l("Voir mes favoris", "View my saved galleries"), primary: true, action: favorites)
                    EditorialButton(title: l("Clé de secours", "Recovery key")) { managingKey = true }
                        .sheet(isPresented: $managingKey) { RecoveryView(profile: profile) }
                    EditorialButton(title: l("Se déconnecter", "Sign out"), action: store.signOut)
                        .accessibilityIdentifier("profile-sign-out")
                } else {
                    ProfileForm(editing: editing)
                }
            }.frame(maxWidth: 620).padding(.horizontal, 24).frame(maxWidth: .infinity).padding(.bottom, 24)
        }.scrollDismissesKeyboard(.interactively)
    }
}

private struct ProfileForm: View {
    private enum Field { case family, given, email, password, confirmation }
    let editing: (Bool) -> Void
    @Environment(GalleryStore.self) private var store
    @State private var action = AccountAction.signIn
    @State private var recovering = false
    @State private var name = VisitorName()
    @State private var email = ""
    @State private var password = ""
    @State private var confirmation = ""
    @State private var error: AccountError?
    @FocusState private var focus: Field?
    private var l: Language { store.language }
    private var registering: Bool { action == .register }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Picker(l("Accès au compte", "Account access"), selection: $action) {
                Text(l("Connexion", "Sign in")).tag(AccountAction.signIn)
                Text(l("Créer un compte", "Create account")).tag(AccountAction.register)
            }.pickerStyle(.segmented)
            Text(l("Votre compte et son carnet sont conservés sur cet appareil.",
                   "Your account and its journal are stored on this device."))
                .font(Ink.sans(13)).foregroundStyle(Ink.stone)

            if registering { nameFields }
            let emailLabel = l("Adresse e-mail", "Email address")
            input(emailLabel) {
                TextField(emailLabel, text: $email, prompt: Text(verbatim: l("nom@exemple.fr", "name@example.com")))
                    .textContentType(.username).keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .focused($focus, equals: .email).submitLabel(.next).onSubmit { focus = .password }
                    .accessibilityIdentifier("account-email")
            }
            let passwordLabel = l("Mot de passe", "Password")
            input(passwordLabel) {
                SecureField(passwordLabel, text: $password,
                            prompt: Text(registering ? l("8 caractères minimum", "At least 8 characters") : passwordLabel))
                    .textContentType(registering ? .newPassword : .password)
                    .focused($focus, equals: .password).submitLabel(registering ? .next : .go)
                    .onSubmit { if registering { focus = .confirmation } else { submit() } }
                    .accessibilityIdentifier("account-password")
            }
            if registering {
                let confirmLabel = l("Confirmer le mot de passe", "Confirm password")
                input(confirmLabel) {
                    SecureField(confirmLabel, text: $confirmation).textContentType(.newPassword)
                        .focused($focus, equals: .confirmation).submitLabel(.go).onSubmit(submit)
                        .accessibilityIdentifier("account-confirm")
                }
            }
            if !registering {
                Button(l("Mot de passe oublié ?", "Forgot password?")) {
                    focus = nil
                    password = ""
                    error = nil
                    recovering = true
                }
                .sheet(isPresented: $recovering) { RecoveryView(email: email) }
            }
            if let error {
                Label(error.message(l), systemImage: "exclamationmark.circle").font(Ink.sans(14))
                    .accessibilityIdentifier("account-error")
            }
            if store.authenticating {
                ProgressView().frame(maxWidth: .infinity, minHeight: 48)
            } else {
                EditorialButton(title: registering ? l("Créer mon compte", "Create my account") : l("Se connecter", "Sign in"),
                                primary: true, action: submit)
                    .accessibilityIdentifier("account-submit")
            }
        }
        .disabled(store.authenticating)
        .onChange(of: focus) { editing(focus != nil) }
        .onDisappear { editing(false) }
        .onChange(of: action) {
            password = ""
            confirmation = ""
            error = nil
            focus = nil
        }
        .onChange(of: name.family) { error = nil }
        .onChange(of: name.given) { error = nil }
        .onChange(of: email) { error = nil }
        .onChange(of: password) { error = nil }
        .onChange(of: confirmation) { error = nil }
    }

    @ViewBuilder private var nameFields: some View {
        let titleLabel = l("Civilité (facultatif)", "Title (optional)")
        input(titleLabel) {
            Picker(titleLabel, selection: $name.title) {
                Text(l("Non précisée", "Unspecified")).tag(nil as CourtesyTitle?)
                ForEach(CourtesyTitle.allCases, id: \.self) { title in
                    Text(title.label(l)).tag(Optional(title))
                }
            }.pickerStyle(.menu).frame(maxWidth: .infinity, alignment: .leading)
        }
        input(l("Nom", "Last name")) {
            TextField(l("Nom", "Last name"), text: $name.family).textContentType(.familyName)
                .focused($focus, equals: .family).submitLabel(.next).onSubmit { focus = .given }
        }
        input(l("Prénom", "First name")) {
            TextField(l("Prénom", "First name"), text: $name.given).textContentType(.givenName)
                .focused($focus, equals: .given).submitLabel(.next).onSubmit { focus = .email }
        }
    }

    private func input<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Caption(title).accessibilityHidden(true)
            content().font(Ink.sans(16)).padding(.horizontal, 12).frame(minHeight: 46)
                .background(Ink.charcoal).overlay(Rectangle().strokeBorder(Ink.seam, lineWidth: 0.7))
        }
    }

    private func submit() {
        guard !store.authenticating else { return }
        focus = nil
        error = nil
        if registering && password != confirmation {
            error = .mismatch
            return
        }
        Task {
            do { try await store.authenticate(action, email: email, password: password, name: name) }
            catch let failure as AccountError { error = failure }
            catch { self.error = .unavailable }
        }
    }
}
