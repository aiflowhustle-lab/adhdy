import SwiftUI

/// The cool cat in round sunglasses, drawn in code so its fur color can change.
/// Drawn on a 200 x 200 canvas and scaled to `size`.
/// Later this can be swapped for illustrated art without touching the rest of the app.
struct CatAvatar: View {
    var furColor: FurColor
    var mood: CatMood = .okay
    var size: CGFloat = 200

    @State private var breathing = false

    var body: some View {
        ZStack {
            tail
            bodyShape
            ears
            head
            face
            sunglasses
            if mood == .sleepy { zzz }
            if mood == .proud { sparkles }
        }
        .frame(width: 200, height: 200)
        .scaleEffect(breathing ? 1.015 : 1.0, anchor: .bottom)
        .scaleEffect(size / 200)
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                breathing = true
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(furColor.name) cat in sunglasses, feeling \(mood.label.lowercased())")
    }

    // MARK: Parts

    private var outline: Color { furColor.outline }
    private let line: CGFloat = 3.5

    private var tail: some View {
        Path { p in
            p.move(to: CGPoint(x: 148, y: 170))
            p.addCurve(to: CGPoint(x: 178, y: 112),
                       control1: CGPoint(x: 190, y: 168),
                       control2: CGPoint(x: 192, y: 130))
        }
        .stroke(outline, style: StrokeStyle(lineWidth: 16, lineCap: .round))
        .overlay(
            Path { p in
                p.move(to: CGPoint(x: 148, y: 170))
                p.addCurve(to: CGPoint(x: 178, y: 112),
                           control1: CGPoint(x: 190, y: 168),
                           control2: CGPoint(x: 192, y: 130))
            }
            .stroke(furColor.fur, style: StrokeStyle(lineWidth: 10, lineCap: .round))
        )
    }

    private var bodyShape: some View {
        ZStack {
            Ellipse()
                .fill(furColor.fur)
                .overlay(Ellipse().stroke(outline, lineWidth: line))
                .frame(width: 112, height: 78)
                .position(x: 100, y: 158)
            // Paws
            ForEach([78.0, 122.0], id: \.self) { x in
                Capsule()
                    .fill(furColor.fur)
                    .overlay(Capsule().stroke(outline, lineWidth: line))
                    .frame(width: 30, height: 18)
                    .position(x: x, y: 192)
            }
        }
    }

    private var ears: some View {
        ZStack {
            ear(flipped: false).position(x: 58, y: 54)
            ear(flipped: true).position(x: 142, y: 54)
        }
    }

    private func ear(flipped: Bool) -> some View {
        ZStack {
            EarShape()
                .fill(furColor.fur)
                .overlay(EarShape().stroke(outline, style: StrokeStyle(lineWidth: line, lineJoin: .round)))
                .frame(width: 44, height: 50)
            EarShape()
                .fill(furColor.innerEar)
                .frame(width: 22, height: 26)
                .offset(y: 6)
        }
        .rotationEffect(.degrees(flipped ? 14 : -14))
    }

    private var head: some View {
        Ellipse()
            .fill(furColor.fur)
            .overlay(Ellipse().stroke(outline, lineWidth: line))
            .frame(width: 136, height: 112)
            .position(x: 100, y: 94)
    }

    private var face: some View {
        ZStack {
            // Cheeks
            if mood == .happy || mood == .proud {
                ForEach([62.0, 138.0], id: \.self) { x in
                    Ellipse()
                        .fill(Color(red: 1.0, green: 0.6, blue: 0.65).opacity(0.45))
                        .frame(width: 20, height: 11)
                        .position(x: x, y: 116)
                }
            }
            // Nose
            EarShape()
                .rotation(.degrees(180))
                .fill(Color(red: 1.0, green: 0.62, blue: 0.66))
                .frame(width: 12, height: 8)
                .position(x: 100, y: 113)
            // Mouth
            mouth
                .stroke(outline, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            // Whiskers
            Path { p in
                for (y, dy) in [(116.0, -4.0), (122.0, 2.0)] {
                    p.move(to: CGPoint(x: 52, y: y)); p.addLine(to: CGPoint(x: 26, y: y + dy))
                    p.move(to: CGPoint(x: 148, y: y)); p.addLine(to: CGPoint(x: 174, y: y + dy))
                }
            }
            .stroke(outline.opacity(0.7), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }

    private var mouth: Path {
        Path { p in
            switch mood {
            case .sleepy, .okay:
                // Small cat "w"
                p.move(to: CGPoint(x: 90, y: 120))
                p.addQuadCurve(to: CGPoint(x: 100, y: 120), control: CGPoint(x: 95, y: 126))
                p.addQuadCurve(to: CGPoint(x: 110, y: 120), control: CGPoint(x: 105, y: 126))
            case .happy, .proud:
                // Open smile
                p.move(to: CGPoint(x: 88, y: 119))
                p.addQuadCurve(to: CGPoint(x: 112, y: 119), control: CGPoint(x: 100, y: 136))
                p.closeSubpath()
            }
        }
    }

    private var sunglasses: some View {
        let frame = furColor.glassesFrame
        return ZStack {
            // Bridge
            Capsule()
                .fill(frame)
                .frame(width: 16, height: 5)
                .position(x: 100, y: 88)
            // Arms to the ears
            Path { p in
                p.move(to: CGPoint(x: 56, y: 86)); p.addLine(to: CGPoint(x: 36, y: 80))
                p.move(to: CGPoint(x: 144, y: 86)); p.addLine(to: CGPoint(x: 164, y: 80))
            }
            .stroke(frame, style: StrokeStyle(lineWidth: 4, lineCap: .round))
            ForEach([74.0, 126.0], id: \.self) { x in
                ZStack {
                    Circle().fill(frame)
                    Circle()
                        .fill(LinearGradient(colors: [Color(white: 0.28), Color(white: 0.08)],
                                             startPoint: .top, endPoint: .bottom))
                        .padding(4)
                    // Shine
                    Capsule()
                        .fill(.white.opacity(0.75))
                        .frame(width: 6, height: 12)
                        .rotationEffect(.degrees(35))
                        .offset(x: -8, y: -7)
                }
                .frame(width: 40, height: 40)
                .position(x: x, y: 90)
            }
        }
    }

    private var zzz: some View {
        Text("z z z")
            .font(.system(size: 18, weight: .heavy, design: .rounded))
            .foregroundStyle(Theme.ink.opacity(0.5))
            .rotationEffect(.degrees(-12))
            .position(x: 168, y: 34)
    }

    private var sparkles: some View {
        ZStack {
            Image(systemName: "sparkle").font(.system(size: 18)).position(x: 24, y: 40)
            Image(systemName: "sparkle").font(.system(size: 12)).position(x: 178, y: 30)
            Image(systemName: "sparkle").font(.system(size: 14)).position(x: 186, y: 150)
        }
        .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.3))
    }
}

/// Rounded-ish triangle used for ears and the nose.
struct EarShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY),
                       control: CGPoint(x: rect.maxX * 0.9, y: rect.midY * 0.8))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY),
                       control: CGPoint(x: rect.midX, y: rect.maxY + 4))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                       control: CGPoint(x: rect.minX + rect.width * 0.1, y: rect.midY * 0.8))
        p.closeSubpath()
        return p
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 24) {
            ForEach(FurColor.allCases) { color in
                HStack {
                    ForEach(CatMood.allCases) { mood in
                        CatAvatar(furColor: color, mood: mood, size: 80)
                    }
                }
            }
        }
        .padding()
    }
    .background(Theme.background)
}
