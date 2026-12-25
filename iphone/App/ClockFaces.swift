import SwiftUI

struct ClassicClock: View {
    let parts: DateComponents
    let gold: Color
    private let ivory = Color(red:0.95,green:0.91,blue:0.80)
    var body: some View {
                Canvas { context, size in
                    let r = min(size.width,size.height)/2 - 4
                    let center = CGPoint(x:size.width/2,y:size.height/2)
                    let rect = CGRect(x:center.x-r,y:center.y-r,width:2*r,height:2*r)
                    let face = Path(ellipseIn:rect)
                    context.fill(face,with:.radialGradient(Gradient(colors:[Color(red:0.12,green:0.17,blue:0.19),Color(red:0.025,green:0.042,blue:0.055)]),center:center,startRadius:0,endRadius:r))
                    context.stroke(face,with:.color(gold),lineWidth:1.8)
                    context.stroke(Path(ellipseIn:rect.insetBy(dx:4,dy:4)),with:.color(gold.opacity(0.4)),lineWidth:0.7)
                    func point(_ turns: Double,_ length: Double) -> CGPoint {
                        let angle = turns * 2 * .pi
                        return CGPoint(x:center.x+sin(angle)*r*length,y:center.y-cos(angle)*r*length)
                    }
                    func line(_ turns:Double,_ start:Double,_ end:Double,_ color:Color,_ width:CGFloat) {
                        var path = Path()
                        path.move(to:point(turns,start))
                        path.addLine(to:point(turns,end))
                        context.stroke(path,with:.color(color),style:StrokeStyle(lineWidth:width,lineCap:.round))
                    }
                    for i in 0..<60 {
                        let major = i.isMultiple(of:5)
                        line(Double(i)/60,major ? 0.81 : 0.90,0.94,major ? gold : ivory.opacity(0.48),major ? 2.4 : 0.9)
                    }
                    for hour in [12,3,6,9] {
                        let number = Text(String(hour)).font(.system(size:r*0.18,weight:.regular,design:.serif)).foregroundStyle(ivory)
                        context.draw(number,at:point(Double(hour)/12,0.68))
                    }

                    let sec = Double(parts.second ?? 0)
                    let min = Double(parts.minute ?? 0)+sec/60
                    let hour = Double((parts.hour ?? 0)%12)+min/60
                    line(hour/12,-0.06,0.46,ivory,r*0.043)
                    line(min/60,-0.08,0.72,ivory,r*0.027)
                    line(sec/60,-0.17,0.82,gold,1.5)
                    context.fill(Path(ellipseIn:CGRect(x:center.x-4,y:center.y-4,width:8,height:8)),with:.color(gold))
                }.aspectRatio(1,contentMode:.fit)
    }
}

struct ModernClock: View {
    let face: ClockFace
    let parts: DateComponents
    let ink: Color
    private var values: [Int] { [parts.hour ?? 0,parts.minute ?? 0,parts.second ?? 0] }
    private var pairs: [String] { values.map { String(format:"%02d",$0) } }
    private let units = ["Horas","Minutos","Segundos"]

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            Group {
                switch face {
                case .dots,.segments:
                    DigitalDisplay(text:pairs.joined(separator:":"),ink:ink,dots:face == .dots)
                case .flip:
                    HStack(spacing:6) {
                        ForEach(0..<3) { i in
                            VStack(spacing:5) {
                                Text(pairs[i]).font(.system(size:min(w*0.18,h*0.52),weight:.heavy,design:.rounded)).monospacedDigit()
                                    .frame(maxWidth:.infinity).padding(.vertical,8)
                                    .background(Color(white:0.16),in:RoundedRectangle(cornerRadius:9))
                                    .overlay { Rectangle().fill(.black.opacity(0.75)).frame(height:2) }
                                Text(units[i]).font(.caption2)
                            }
                        }
                    }
                case .rings:
                    ZStack {
                        ForEach(0..<3) { i in
                            let span = min(w,h) * CGFloat(1 - Double(i)*0.16)
                            let fraction = i == 0 ? Double(values[0]%12 * 60 + values[1])/720 : Double(values[i])/60
                            Circle().stroke(ink.opacity(0.12),lineWidth:span*0.045)
                                .overlay { Circle().trim(from:0,to:fraction).stroke(ink.opacity(1-Double(i)*0.2),style:StrokeStyle(lineWidth:span*0.045,lineCap:.round)).rotationEffect(.degrees(-90)) }
                                .frame(width:span*0.93,height:span*0.93)
                        }
                        Text(pairs.joined(separator:":")).font(.system(size:min(w,h)*0.095,weight:.semibold)).monospacedDigit()
                    }
                case .type:
                    HStack(alignment:.lastTextBaseline,spacing:6) {
                        Text(pairs[0]+"·"+pairs[1]).font(.system(size:min(w*0.24,h*0.65),weight:.light,design:.serif))
                        Text(pairs[2]).font(.system(size:min(w*0.075,h*0.22),design:.serif))
                    }.lineLimit(1).minimumScaleFactor(0.6).monospacedDigit()
                case .binary:
                    HStack(spacing:14) {
                        ForEach(0..<3) { i in
                            VStack {
                                HStack(spacing:4) {
                                    ForEach([values[i]/10,values[i]%10].indices,id:\.self) { digit in
                                        let n = digit == 0 ? values[i]/10 : values[i]%10
                                        VStack(spacing:4) {
                                            ForEach([8,4,2,1],id:\.self) { bit in
                                                RoundedRectangle(cornerRadius:4).fill(n & bit == 0 ? ink.opacity(0.12) : ink)
                                                    .frame(width:min(w/12,h/8),height:min(w/12,h/8))
                                            }
                                        }
                                    }
                                }
                                Text(pairs[i]).font(.headline.monospacedDigit())
                                Text(units[i]).font(.caption2)
                            }
                        }
                    }
                case .classic: EmptyView()
                }
            }.foregroundStyle(ink).frame(width:w,height:h)
        }
    }
}

private struct DigitalDisplay: View {
    let text: String
    let ink: Color
    let dots: Bool
    // Five columns, seven rows per numeral.
    private let glyphs = [
        [14,17,19,21,25,17,14],[4,12,4,4,4,4,14],[14,17,1,2,4,8,31],
        [30,1,1,14,1,1,30],[2,6,10,18,31,2,2],[31,16,16,30,1,1,30],
        [14,16,16,30,17,17,14],[31,1,2,4,8,8,8],[14,17,17,14,17,17,14],[14,17,17,15,1,1,14]
    ]
    private let active = ["abcdef","bc","abdeg","abcdg","bcfg","acdfg","acdefg","abc","abcdefg","abcdfg"]
    var body: some View {
        Canvas { ctx,size in
            let cell = min(size.width/40,size.height/9)
            var x = (size.width-39*cell)/2
            let y = (size.height-7*cell)/2
            for character in text {
                if let n = character.wholeNumberValue {
                    if dots {
                        for row in 0..<7 {
                            for col in 0..<5 {
                                let lit = glyphs[n][row] & (1 << (4-col)) != 0
                                let rect = CGRect(x:x+CGFloat(col)*cell,y:y+CGFloat(row)*cell,width:cell*0.81,height:cell*0.81)
                                ctx.fill(Path(ellipseIn:rect),with:.color(lit ? ink : ink.opacity(0.08)))
                            }
                        }
                    } else {
                        let endpoints = [(0.5,0.3,4.2,0.3),(4.4,0.6,4.4,3.1),(4.4,3.7,4.4,6.3),(0.5,6.6,4.2,6.6),(0.3,3.7,0.3,6.3),(0.3,0.6,0.3,3.1),(0.5,3.4,4.2,3.4)]
                        for (index,letter) in "abcdefg".enumerated() {
                            let (a,b,c,d) = endpoints[index]
                            var line = Path()
                            line.move(to:CGPoint(x:x+a*cell,y:y+b*cell))
                            line.addLine(to:CGPoint(x:x+c*cell,y:y+d*cell))
                            ctx.stroke(line,with:.color(active[n].contains(letter) ? ink : ink.opacity(0.08)),style:StrokeStyle(lineWidth:cell*0.52,lineCap:.round))
                        }
                    }
                    x += 6*cell
                } else {
                    for row in [2,4] {
                        ctx.fill(Path(ellipseIn:CGRect(x:x,y:y+CGFloat(row)*cell,width:cell*0.72,height:cell*0.72)),with:.color(ink))
                    }
                    x += 2*cell
                }
            }
        }
    }
}
