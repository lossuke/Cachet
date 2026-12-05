import SwiftUI

/// Jetons repris de la planche « Système visuel ». Le rouge identifie le geste principal.
enum Ink {
    static let black = Color(red: 11/255, green: 11/255, blue: 11/255)
    static let charcoal = Color(red: 31/255, green: 30/255, blue: 28/255)
    static let paper = Color(red: 233/255, green: 230/255, blue: 223/255)
    static let stone = Color(red: 185/255, green: 181/255, blue: 172/255)
    static let ash = Color(red: 161/255, green: 158/255, blue: 151/255)
    static let seam = Color(red: 85/255, green: 84/255, blue: 79/255)
    static let red = Color(red: 181/255, green: 35/255, blue: 28/255)
    static func serif(_ size: CGFloat, italic: Bool = false) -> Font {
        .custom(italic ? "CormorantGaramond-LightItalic" : "CormorantGaramond-Light", size: size, relativeTo: .title)
    }
    static func sans(_ size: CGFloat = 14) -> Font { .custom("Inter-Regular", size: size, relativeTo: .body) }
    static func mono(_ size: CGFloat = 10) -> Font { .custom("IBMPlexMono-Regular", size: size, relativeTo: .caption) }
}

/// Libellés de cartels et couture en pointillé, communs à toutes les pages.
struct Caption: View {
    let text: String
    var color: Color = Ink.ash
    var size: CGFloat = 10
    init(_ text: String, color: Color = Ink.ash, size: CGFloat = 10) {
        self.text = text; self.color = color; self.size = size
    }
    var body: some View {
        Text(text.uppercased()).font(Ink.mono(size)).tracking(1.2).foregroundStyle(color)
    }
}

struct Seam: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: size.width, y: 0))
            context.stroke(path, with: .color(Ink.seam), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
        }.frame(height: 1).accessibilityHidden(true)
    }
}

/// Monogramme géométrique du dossier graphique, redessiné à toute échelle.
struct Monogram: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            context.stroke(Path(ellipseIn: CGRect(x: 1, y: 1, width: w-2, height: h-2)),
                           with: .color(Ink.paper), lineWidth: 1)
            var path = Path()
            path.move(to: CGPoint(x: w*0.26, y: h*0.34))
            path.addLine(to: CGPoint(x: w*0.73, y: h*0.34))
            path.addLine(to: CGPoint(x: w*0.31, y: h*0.68))
            path.addLine(to: CGPoint(x: w*0.75, y: h*0.68))
            path.move(to: CGPoint(x: w*0.33, y: h*0.35))
            path.addLine(to: CGPoint(x: w*0.67, y: h*0.67))
            context.stroke(path, with: .color(Ink.paper), lineWidth: 1.1)
        }.accessibilityHidden(true)
    }
}

struct DistrictMark: View {
    let number: Int
    var selected = false
    var diameter: CGFloat = 24
    var body: some View {
        Text("\(number)").font(Ink.mono(diameter > 35 ? 14 : 10))
            .foregroundStyle(Ink.paper).frame(width: diameter, height: diameter)
            .background(selected ? Ink.red : Ink.black, in: Circle())
            .overlay(Circle().strokeBorder(Ink.paper.opacity(0.85), lineWidth: selected ? 1.6 : 0.8))
    }
}

struct EventSeal: View {
    let date: Date
    let language: Language
    var body: some View {
        VStack(spacing: -2) {
            Text(language.date(date, "dd")).font(Ink.serif(28))
            Text(language.date(date, "MMM").uppercased()).font(Ink.mono(8)).tracking(1.2)
        }
        .foregroundStyle(Ink.paper).frame(width: 54, height: 54)
        .background(Ink.red, in: Circle())
        .overlay(Circle().inset(by: 3).stroke(Ink.paper.opacity(0.8), lineWidth: 0.6))
        .overlay(Circle().stroke(Ink.red, lineWidth: 1))
        .rotationEffect(.degrees(-9)).accessibilityHidden(true)
    }
}

struct EditorialButton: View {
    let title: String
    var primary = false
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Caption(title, color: Ink.paper, size: 11)
                .multilineTextAlignment(.center).padding(.horizontal, 10)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(primary ? Ink.red : Color.clear)
                .overlay(Rectangle().strokeBorder(primary ? Color.clear : Ink.seam, lineWidth: 1))
        }
    }
}

struct IconButton: View {
    let symbol, label: String
    var filled = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 17, weight: .light))
                .frame(width: 44, height: 44).background(filled ? Ink.black : .clear)
                .contentShape(Rectangle())
        }.accessibilityLabel(label)
    }
}

struct Artwork: View {
    let gallery: Gallery
    var body: some View {
        GeometryReader { geo in
            // Une édition distante peut réutiliser les planches embarquées ; un nom
            // inconnu affiche le monogramme sur béton pour conserver un cartel lisible.
            if let image = UIImage(named: gallery.image) {
                Image(uiImage: image).resizable().scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height).clipped()
            } else {
                Ink.charcoal.overlay { Monogram().frame(width: 34, height: 34) }
            }
        }.accessibilityHidden(true)
    }
}

struct GalleryRow: View {
    let gallery: Gallery
    let subtitle: String
    var accessory = "chevron.right"
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 15) {
                Artwork(gallery: gallery).frame(width: 62, height: 62)
                VStack(alignment: .leading, spacing: 5) {
                    Text(gallery.name).font(Ink.serif(25)).multilineTextAlignment(.leading)
                    Caption(subtitle, size: 9).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 2)
                Image(systemName: accessory).font(.system(size: 12, weight: .light)).foregroundStyle(Ink.stone)
            }.padding(.vertical, 11).contentShape(Rectangle())
        }
        Seam()
    }
}

struct PageTitle: View {
    let kicker, title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Caption(kicker)
            Text(title).font(Ink.serif(46)).accessibilityAddTraits(.isHeader)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct EmptyMessage: View {
    let title, detail: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(Ink.serif(29))
            Text(detail).font(Ink.sans()).foregroundStyle(Ink.stone)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 24)
    }
}

struct Masthead: View {
    @Environment(GalleryStore.self) private var store
    let studio: () -> Void
    var search: (() -> Void)?
    var body: some View {
        HStack(spacing: 4) {
            Menu {
                Button(store.language("Espace galeriste · démo", "Gallery studio · demo"), action: studio)
            } label: {
                HStack(spacing: 10) {
                    Monogram().frame(width: 32, height: 32)
                    Text("CACHET").font(Ink.mono(13)).tracking(4.4)
                }.frame(minHeight: 44)
            }.accessibilityLabel(store.language("Cachet, menu", "Cachet, menu"))
            Spacer()
            ForEach(Language.allCases, id: \.self) { lang in
                Button { store.edit { $0.language = lang } } label: {
                    Text(lang.rawValue.uppercased()).font(Ink.mono(11))
                        .foregroundStyle(store.language == lang ? Ink.paper : Ink.ash)
                        .frame(minWidth: 44, minHeight: 44)
                        .overlay(alignment: .bottom) {
                            if store.language == lang { Rectangle().fill(Ink.paper).frame(width: 12, height: 1).padding(.bottom, 9) }
                        }
                        .contentShape(Rectangle())
                }.accessibilityLabel(lang == .fr ? "Français" : "English")
                .accessibilityAddTraits(store.language == lang ? .isSelected : [])
            }
            if let search { IconButton(symbol: "magnifyingglass", label: store.language("Rechercher", "Search"), action: search) }
        }
    }
}
