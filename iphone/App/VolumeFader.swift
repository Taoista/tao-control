import SwiftUI

struct VolumeFader: View {
    let level: Int?
    let change: (Int) -> Void
    @State private var drag: Int?
    @State private var lastSent = Date.distantPast
    private var accent: Color { .accentColor }

    var body: some View {
        VStack(spacing:6) {
            Label("Mac",systemImage:"speaker.wave.2.fill").font(.caption.bold())
            Text((drag ?? level).map { String($0) + "%" } ?? "—")
                .font(.title2.monospacedDigit().bold())
            GeometryReader { geo in
                let span = max(1,geo.size.height - 20)
                let fill = span * CGFloat(drag ?? level ?? 0) / 100
                ZStack(alignment:.bottom) {
                    Capsule().fill(.primary.opacity(0.15)).frame(width:12)
                    Capsule().fill(accent).frame(width:12,height:fill)
                    RoundedRectangle(cornerRadius:4).fill(.primary).frame(width:42,height:10).offset(y:5-fill)
                }.frame(height:span).frame(maxWidth:.infinity,maxHeight:.infinity)
                 .contentShape(Rectangle())
                 .gesture(DragGesture(minimumDistance:0).onChanged { touch in
                    guard level != nil else { return }
                    let value = Int((100 * (1 - min(1,max(0,(touch.location.y - 10)/span)))).rounded())
                    drag = value
                    if Date().timeIntervalSince(lastSent) >= 0.04 {
                        lastSent = Date()
                        change(value)
                    }
                 }.onEnded { _ in
                    if let drag, level != nil { change(drag) }
                    drag = nil
                 })
            }
        }.padding(.vertical,6)
        .accessibilityElement(children:.ignore).accessibilityLabel("Volumen del Mac")
        .accessibilityValue(level.map { String($0) + " por ciento" } ?? "No disponible")
        .accessibilityAdjustableAction { direction in
            if let level { change(min(100,max(0,level + (direction == .increment ? 5 : -5)))) }
        }
    }
}
