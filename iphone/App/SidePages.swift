import SwiftUI

struct CalendarPage: View {
    @State private var month = Date.now
    private var calendar: Calendar { .autoupdatingCurrent }
    private var start: Date { calendar.dateInterval(of:.month,for:month)!.start }
    private func move(_ step: Int) { month = calendar.date(byAdding:.month,value:step,to:start) ?? month }

    var body: some View {
        HStack(spacing:24) {
            VStack(alignment:.leading,spacing:10) {
                Text("Calendario").font(.caption.bold()).foregroundStyle(.mint)
                Text(month.formatted(.dateTime.month(.wide).year())).font(.title.bold())
                HStack {
                    Button { move(-1) } label: { Image(systemName:"chevron.left") }.accessibilityLabel("Mes anterior")
                    Button("Hoy") { month = .now }
                    Button { move(1) } label: { Image(systemName:"chevron.right") }.accessibilityLabel("Mes siguiente")
                }.buttonStyle(.bordered)
            }
            let offset = (calendar.component(.weekday,from:start)-calendar.firstWeekday+7)%7
            let days = calendar.range(of:.day,in:.month,for:start)?.count ?? 30
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:7),spacing:5) {
                ForEach(0..<7) { i in
                    Text(calendar.shortStandaloneWeekdaySymbols[(i+calendar.firstWeekday-1)%7]).font(.caption2).foregroundStyle(.mint)
                }
                ForEach(0..<(offset+days),id:\.self) { i in
                    let n = i-offset+1
                    let today = n == calendar.component(.day,from:.now) && calendar.isDate(start,equalTo:.now,toGranularity:.month)
                    Text(n>0 ? String(n) : "").font(.body.monospacedDigit())
                        .frame(maxWidth:.infinity,minHeight:24).background(today ? Color.mint.opacity(0.3) : .clear,in:Capsule())
                }
            }
        }.padding(20).padding(.bottom,16)
    }
}

struct ClockPage: View {
    let stamp: Date?
    let received: TimeInterval
    let zone: TimeZone?
    let connected: Bool
    let face: ClockFace
    let ink: ClockInk
    @Environment(\.colorScheme) private var scheme
    private var accent: Color { (ink == .automatic ? face.signature : ink).color }

    var body: some View {
        HStack(spacing:16) {
            TimelineView(.periodic(from:.now,by:1)) { _ in
                if let stamp, let zone, connected {
                    let date = stamp.addingTimeInterval(ProcessInfo.processInfo.systemUptime-received)
                    let parts = Calendar(identifier:.gregorian).dateComponents(in:zone,from:date)
                    let style = Date.FormatStyle(locale:Locale(identifier:"es"),timeZone:zone)
                    VStack(spacing:6) {
                        Group {
                            if face == .classic { ClassicClock(parts:parts,gold:accent) }
                            else { ModernClock(face:face,parts:parts,ink:accent).brightness(scheme == .light ? -0.28 : 0) }
                        }.frame(maxWidth:.infinity,maxHeight:.infinity)
                         .accessibilityElement(children:.ignore).accessibilityLabel("Hora del Mac")
                         .accessibilityValue(date.formatted(style.hour().minute().second()))
                        Text(date.formatted(style.weekday(.wide).day().month(.wide).year()))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    ContentUnavailableView("Esperando la hora del Mac",systemImage:"clock")
                }
            }.padding(12).frame(maxWidth:.infinity,maxHeight:.infinity)
        }.padding(.horizontal,12).padding(.vertical,8)
    }
}
