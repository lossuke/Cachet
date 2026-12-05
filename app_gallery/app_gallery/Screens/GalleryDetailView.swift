import SwiftUI

/// Fiche commune aux quatre onglets. Les actions du carnet se propagent à l’agenda,
/// aux favoris et à l’atelier par le store injecté à la racine.
struct GalleryDetailView: View {
    let gallery: Gallery
    @Environment(GalleryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var form: GalleryForm?
    @State private var reminders: Set<String> = []
    @State private var reminderBusy = false
    @State private var reminderError = false
    private var l: Language { store.language }
    private var stamped: Bool { store.journal.stamps[gallery.id] != nil }
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Artwork(gallery: gallery).aspectRatio(1.55, contentMode: .fit)
                    .overlay(alignment: .top) {
                        HStack {
                            IconButton(symbol: "arrow.left", label: l("Retour", "Back"), filled: true) { dismiss() }
                            Spacer()
                            IconButton(symbol: store.isFavorite(gallery) ? "bookmark.fill" : "bookmark",
                                       label: store.isFavorite(gallery) ? l("Retirer des favoris", "Remove from saved") : l("Ajouter aux favoris", "Save gallery"),
                                       filled: true) { store.toggleFavorite(gallery) }
                                .accessibilityIdentifier("save-gallery")
                        }.padding(14)
                    }
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 9) { DistrictMark(number: gallery.district); Caption(gallery.area) }
                    Text(gallery.name).font(Ink.serif(40)).padding(.top, 10).accessibilityAddTraits(.isHeader)
                    Text(l(gallery.discipline)).foregroundStyle(Ink.stone).padding(.top, 3).padding(.bottom, 18)
                    field(l("Adresse", "Address"), gallery.address)
                    field(l("Horaires", "Hours"), "\(gallery.days(l))\n\(gallery.hours(l))")
                    field(l("Entrée libre", "Free entry"), gallery.languages.joined(separator: " · "))
                    Caption(l("Exposition", "Exhibition")).padding(.top, 16)
                    Text(l(gallery.exhibition)).font(Ink.serif(30, italic: true)).padding(.top, 4)
                    Text(l("Jusqu’au ", "Until ") + l.date(gallery.ending, "d MMMM yyyy")).font(Ink.sans(13)).foregroundStyle(Ink.stone)
                    VStack(spacing: 9) {
                        EditorialButton(title: l("Planifier la visite", "Plan a visit"), primary: true) { form = .visit }
                            .accessibilityIdentifier("plan-visit")
                        EditorialButton(title: l("Itinéraire à pied", "Walking directions")) { openDirections(to: gallery) }
                    }.padding(.vertical, 20)
                    Text(l(gallery.introduction)).font(Ink.sans(15)).lineSpacing(4).foregroundStyle(Ink.stone)
                        .padding(.bottom, 16)
                    journalActions
                }.padding(.horizontal, 24).padding(.vertical, 20)
            }.frame(maxWidth: 680).frame(maxWidth: .infinity)
        }.background(Ink.black.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let profile = store.profile, store.journal.subscriptions[gallery.id] == nil, form == nil {
                NewsletterInvitation(gallery: gallery, visitor: profile.id) { form = .newsletter }
                    .id("\(profile.id).\(gallery.id)")
            }
        }
        .sheet(item: $form) { kind in
            GalleryFormView(gallery: gallery, kind: kind).presentationDragIndicator(.visible)
        }.task(id: gallery.id) { reminders = await ExhibitionReminder.pending() }
        .alert(l("Rappel indisponible", "Reminder unavailable"), isPresented: $reminderError) {
            Button("OK") {}
        } message: { Text(l("Vérifiez la date et l’autorisation de notifications dans Réglages.",
                            "Check the date and notification permission in Settings.")) }
        .sensoryFeedback(.impact(weight: .light), trigger: stamped) { !$0 && $1 }
    }

    private func field(_ title: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            Seam()
            HStack(alignment: .firstTextBaseline, spacing: 15) {
                Caption(title, size: 9)
                Spacer(minLength: 4)
                Text(value).font(Ink.sans(14)).multilineTextAlignment(.trailing)
            }.padding(.vertical, 11)
        }
    }

    private var journalActions: some View {
        VStack(spacing: 0) {
            Seam()
            actionRow(gallery.artist, store.journal.artists.contains(gallery.artist) ? "person.crop.circle.badge.checkmark" : "person.badge.plus",
                      hint: l("Suivre l’artiste", "Follow artist")) {
                store.edit { j in
                    if j.artists.contains(gallery.artist) { j.artists.remove(gallery.artist) } else { j.artists.insert(gallery.artist) }
                }
            }
            let subscribed = store.journal.subscriptions[gallery.id] != nil
            actionRow(subscribed ? l("Retirer mon inscription", "Withdraw subscription") : l("Lettre de la galerie", "Gallery newsletter"),
                      subscribed ? "envelope.badge" : "envelope") {
                if subscribed { store.edit { $0.subscriptions.removeValue(forKey: gallery.id) } } else { form = .newsletter }
            }
            ForEach(ExhibitionReminder.Moment.allCases, id: \.self) { moment in
                let owner = store.profile?.id
                let active = reminders.contains(ExhibitionReminder.key(gallery, moment, owner: owner))
                if active || ExhibitionReminder.fireDate(gallery, moment) > Date() {
                    let label = moment == .opening ? l("Rappel de l’événement · 1 h avant", "Event reminder · 1 hour before") :
                                                     l("Fin d’exposition · la veille", "Closing reminder · one day before")
                    actionRow(label, active ? "bell.fill" : "bell") {
                        reminderBusy = true
                        Task {
                            do { try await ExhibitionReminder.toggle(gallery, moment: moment, owner: owner, language: l) }
                            catch { reminderError = true }
                            reminders = await ExhibitionReminder.pending()
                            reminderBusy = false
                        }
                    }.disabled(reminderBusy)
                }
            }
            actionRow(stamped ? l("Visite tamponnée", "Visit stamped") : l("Tamponner ma visite", "Stamp my visit"),
                      stamped ? "checkmark.seal.fill" : "seal") {
                withAnimation(.easeInOut(duration: reduceMotion ? 0.12 : 0.32)) { () -> Void in
                    store.edit { j in
                        if stamped { j.stamps.removeValue(forKey: gallery.id) }
                        else { j.stamps[gallery.id] = Date() }
                    }
                }
            }
            .overlay(alignment: .trailing) {
                let text = store.journal.stamps[gallery.id].map { l.date($0, "dd.MM") } ?? ""
                VisitSeal(text: text, stamped: stamped, reduceMotion: reduceMotion)
                    .opacity(stamped ? 1 : 0).allowsHitTesting(false).accessibilityHidden(true)
            }
        }
    }

    private func actionRow(_ title: String, _ icon: String, hint: String? = nil, action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            Button(action: action) {
                HStack(spacing: 12) {
                    Image(systemName: icon).frame(width: 22)
                    VStack(alignment: .leading, spacing: 2) {
                        if let hint { Caption(hint, size: 8) }
                        Text(title).font(Ink.sans(14))
                    }
                    Spacer()
                }.frame(minHeight: 48).contentShape(Rectangle())
            }
            Seam()
        }
    }
}

private struct NewsletterInvitation: View {
    let gallery: Gallery
    let subscribe: () -> Void
    @Environment(GalleryStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage private var hiddenUntil: Double
    @State private var visible = false

    init(gallery: Gallery, visitor: UUID, subscribe: @escaping () -> Void) {
        self.gallery = gallery
        self.subscribe = subscribe
        _hiddenUntil = AppStorage(wrappedValue: 0, "newsletter.hiddenUntil.\(visitor).\(gallery.id)")
    }

    var body: some View {
        VStack(spacing: 0) {
            if visible && scenePhase == .active && hiddenUntil <= Date.now.timeIntervalSince1970 {
                let l = store.language
                let name = gallery.name.replacingOccurrences(of: #"^(?:La )?Galerie +"#, with: "",
                                                             options: [.regularExpression, .caseInsensitive])
                HStack(spacing: 4) {
                    Button(action: subscribe) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(l("La Galerie \(name) vous invite", "\(gallery.name) invites you"))
                                .font(Ink.serif(20))
                            Text(l("S'inscrire à la newsletter", "Subscribe to the newsletter"))
                                .font(Ink.sans(13)).underline()
                        }
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    Button(action: close) {
                        Image(systemName: "xmark").font(.footnote).frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .keyboardShortcut(.escape, modifiers: [])
                    .accessibilityLabel(l("Fermer l’invitation", "Dismiss invitation"))
                }
                .padding(.leading, 12).padding(.vertical, 3).background(Ink.charcoal)
                .overlay(Rectangle().strokeBorder(Ink.seam, lineWidth: 0.7).allowsHitTesting(false))
                .frame(maxWidth: 380).padding(.horizontal, 16).padding(.bottom, 6)
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .task(id: scenePhase == .active ? hiddenUntil : nil) {
            visible = false
            guard scenePhase == .active else { return }
            let remaining = hiddenUntil - Date.now.timeIntervalSince1970
            do {
                try await Task.sleep(for: .seconds(max(0, remaining) + 15))
                withAnimation(.easeOut(duration: reduceMotion ? 0.15 : 0.32)) { visible = true }
            } catch { /* La fiche ou le délai a changé. */ }
        }
    }

    private func close() {
        hiddenUntil = Date.now.addingTimeInterval(30 * 24 * 60 * 60).timeIntervalSince1970
    }
}
