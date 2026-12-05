import SwiftUI

/// À la pose du cachet, une fine fissure écarte les deux moitiés de l’empreinte.
/// La date reste lisible au repos. Réduire les animations conserve le cachet fixe.
struct VisitSeal: View {
    let text: String
    let stamped, reduceMotion: Bool

    var body: some View {
        if reduceMotion {
            impression
        } else {
            KeyframeAnimator(initialValue: CGFloat.zero, trigger: stamped) { gap in
                ZStack {
                    ForEach([false, true], id: \.self) { right in
                        impression.clipShape(HalfSeal(right: right))
                            .offset(x: (right ? 1 : -1) * gap)
                    }
                }
            } keyframes: { _ in
                CubicKeyframe(0, duration: 0.12)
                CubicKeyframe(3, duration: 0.20)
                CubicKeyframe(0, duration: 0.34)
            }
        }
    }
    private var impression: some View {
        Text(text).font(Ink.mono(8)).foregroundStyle(Ink.paper)
            .frame(width: 36, height: 36).background(Ink.red, in: Circle())
            .overlay(Circle().inset(by: 3).stroke(Ink.paper, lineWidth: 0.5))
            .rotationEffect(.degrees(-8))
    }
}

private struct HalfSeal: Shape {
    let right: Bool
    func path(in r: CGRect) -> Path {
        var path = Path()
        let edge = right ? r.maxX : r.minX
        path.move(to: CGPoint(x: edge, y: r.minY))
        path.addLine(to: CGPoint(x: r.midX+3, y: r.minY))
        path.addLine(to: CGPoint(x: r.midX-2, y: r.midY))
        path.addLine(to: CGPoint(x: r.midX+2, y: r.maxY))
        path.addLine(to: CGPoint(x: edge, y: r.maxY))
        path.closeSubpath()
        return path
    }
}
