import SwiftUI

struct FilmPosterView: View {
    let film: String
    let width: CGFloat

    private let canvasSize = CGSize(width: 200, height: 300)

    init(film: String, width: CGFloat) {
        self.film = film
        self.width = width
    }

    init(film: String, height: CGFloat) {
        self.film = film
        self.width = height * 200 / 300
    }

    private var height: CGFloat {
        width * canvasSize.height / canvasSize.width
    }

    private var style: PosterStyle {
        switch film.lowercased() {
        case "kotlinrunner", "kodeerunner":
            .neonCity
        case "run, kodee, run", "run kodee run":
            .runner
        case "three kodee problem":
            .threeSuns
        default:
            .neonCity
        }
    }

    var body: some View {
        ZStack {
            background
            artwork
            LinearGradient(
                colors: [.clear, .black.opacity(0.12), .black.opacity(0.82)],
                startPoint: .center,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 0) {
                Text("KOTLIN CINEMA NOUVEAU")
                    .font(.system(size: 7, weight: .bold, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)

                Spacer()

                Text(style.eyebrow)
                    .font(.system(size: 7, weight: .bold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.78))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.bottom, 5)

                Text(film.uppercased())
                    .font(.system(size: style.titleSize, weight: .black, design: .rounded))
                    .tracking(0.3)
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(width: canvasSize.width, height: canvasSize.height, alignment: .leading)
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.white.opacity(0.24), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.22), radius: 8, x: 0, y: 5)
        .scaleEffect(width / canvasSize.width, anchor: .topLeading)
        .frame(width: width, height: height, alignment: .topLeading)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(film) film poster")
    }

    @ViewBuilder
    private var background: some View {
        switch style {
        case .neonCity:
            LinearGradient(
                colors: [Color(red: 0.10, green: 0.07, blue: 0.27), .indigo, Color(red: 0.42, green: 0.12, blue: 0.56)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .runner:
            LinearGradient(
                colors: [Color(red: 0.22, green: 0.04, blue: 0.31), .purple, Color(red: 0.76, green: 0.14, blue: 0.48)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .threeSuns:
            LinearGradient(
                colors: [Color(red: 0.04, green: 0.03, blue: 0.17), Color(red: 0.19, green: 0.10, blue: 0.42), .purple],
                startPoint: .top,
                endPoint: .bottomTrailing
            )
        }
    }

    @ViewBuilder
    private var artwork: some View {
        switch style {
        case .neonCity:
            neonCityArtwork
        case .runner:
            runnerArtwork
        case .threeSuns:
            threeSunsArtwork
        }
    }

    private var neonCityArtwork: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [.pink.opacity(0.95), .orange.opacity(0.88), .purple.opacity(0.8)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 112, height: 112)
                .blur(radius: 1)
                .offset(x: 34, y: -56)

            VStack {
                Spacer()
                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(Array([92.0, 111.0, 78.0, 126.0, 95.0, 115.0, 86.0].enumerated()), id: \.offset) { index, height in
                        cityBuilding(height: height, index: index)
                    }
                }
                .frame(height: 130, alignment: .bottom)
            }
            .frame(width: canvasSize.width, height: canvasSize.height)

            RainOverlay()
        }
    }

    private func cityBuilding(height: CGFloat, index: Int) -> some View {
        VStack(spacing: 7) {
            ForEach(0..<Int(height / 15), id: \.self) { _ in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(.white.opacity(index.isMultiple(of: 2) ? 0.75 : 0.4))
                        .frame(width: 3, height: 5)
                    RoundedRectangle(cornerRadius: 1)
                        .fill(.pink.opacity(index.isMultiple(of: 3) ? 0.8 : 0.35))
                        .frame(width: 3, height: 5)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 8)
        .frame(width: [23.0, 27.0, 22.0, 32.0, 25.0, 30.0, 22.0][index], height: height, alignment: .top)
        .background(
            LinearGradient(
                colors: [Color(red: 0.17, green: 0.12, blue: 0.38), Color(red: 0.07, green: 0.05, blue: 0.22)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(.purple.opacity(0.9))
                .frame(height: 2)
        }
    }

    private var runnerArtwork: some View {
        ZStack {
            SpeedLines()
                .stroke(.white.opacity(0.28), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

            Circle()
                .fill(.pink.opacity(0.22))
                .frame(width: 156, height: 156)
                .blur(radius: 16)
                .offset(x: 24, y: -48)

            ZStack {
                Circle()
                    .stroke(.white.opacity(0.75), lineWidth: 1.5)
                Circle()
                    .stroke(.pink.opacity(0.85), lineWidth: 3)
                    .padding(8)
                SpiralShape()
                    .stroke(.white.opacity(0.9), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .padding(14)
                Image(systemName: "clock.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .frame(width: 134, height: 134)
            .rotationEffect(.degrees(-18))
            .offset(x: 25, y: -52)

            Circle()
                .fill(.white.opacity(0.86))
                .frame(width: 92, height: 92)
                .overlay {
                    Image("KodeeJumping")
                        .resizable()
                        .scaledToFit()
                        .padding(4)
                }
                .clipShape(Circle())
                .overlay {
                    Circle().strokeBorder(.white.opacity(0.65), lineWidth: 2)
                }
                .rotationEffect(.degrees(-8))
                .offset(x: -30, y: 20)
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
    }

    private var threeSunsArtwork: some View {
        ZStack {
            StarField()

            Ellipse()
                .stroke(.white.opacity(0.64), lineWidth: 1.2)
                .frame(width: 178, height: 76)
                .rotationEffect(.degrees(-25))
                .offset(y: -44)

            Ellipse()
                .stroke(.purple.opacity(0.95), lineWidth: 2)
                .frame(width: 146, height: 96)
                .rotationEffect(.degrees(42))
                .offset(x: 3, y: -42)

            Ellipse()
                .stroke(.pink.opacity(0.75), lineWidth: 1)
                .frame(width: 122, height: 58)
                .rotationEffect(.degrees(8))
                .offset(y: -43)

            sun(color: .pink, size: 31)
                .offset(x: -59, y: -66)
            sun(color: .orange, size: 24)
                .offset(x: 47, y: -83)
            sun(color: .white, size: 18)
                .offset(x: 12, y: -11)
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
    }

    private func sun(color: Color, size: CGFloat) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [.white, color, color.opacity(0.15)],
                    center: .center,
                    startRadius: 1,
                    endRadius: size * 0.8
                )
            )
            .frame(width: size, height: size)
            .shadow(color: color.opacity(0.8), radius: 10)
    }
}

private enum PosterStyle {
    case neonCity
    case runner
    case threeSuns

    var eyebrow: String {
        switch self {
        case .neonCity:
            "A NEON CITY STORY"
        case .runner:
            "ONE GIRL. ONE CITY. ONE RACE."
        case .threeSuns:
            "A COSMIC PUZZLE"
        }
    }

    var titleSize: CGFloat {
        switch self {
        case .neonCity:
            25
        case .runner:
            23
        case .threeSuns:
            22
        }
    }
}

private struct RainOverlay: View {
    var body: some View {
        Canvas { context, size in
            for index in 0..<85 {
                let x = CGFloat((index * 37) % 220)
                let y = CGFloat((index * 61) % 320)
                var drop = Path()
                drop.move(to: CGPoint(x: x, y: y))
                drop.addLine(to: CGPoint(x: x - 5, y: y + 13))
                context.stroke(drop, with: .color(.white.opacity(index.isMultiple(of: 3) ? 0.28 : 0.13)), lineWidth: 0.7)
            }
        }
        .frame(width: 200, height: 300)
        .allowsHitTesting(false)
    }
}

private struct SpeedLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for index in 0..<9 {
            let y = CGFloat(index) * 31 + 32
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: 52 + CGFloat(index % 3) * 13, y: y - 10))
        }
        return path
    }
}

private struct SpiralShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for step in 0...260 {
            let progress = Double(step) / 260
            let angle = progress * 5 * 2 * Double.pi
            let radius = CGFloat(progress) * min(rect.width, rect.height) * 0.46
            let point = CGPoint(
                x: rect.midX + CGFloat(cos(angle)) * radius,
                y: rect.midY + CGFloat(sin(angle)) * radius
            )
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        return path
    }
}

private struct StarField: View {
    var body: some View {
        Canvas { context, size in
            for index in 0..<55 {
                let x = CGFloat((index * 47 + 13) % 200)
                let y = CGFloat((index * 71 + 29) % 300)
                let diameter: CGFloat = index.isMultiple(of: 7) ? 2.5 : 1.2
                let star = CGRect(x: x, y: y, width: diameter, height: diameter)
                context.fill(Path(ellipseIn: star), with: .color(.white.opacity(index.isMultiple(of: 4) ? 0.85 : 0.42)))
            }
        }
        .frame(width: 200, height: 300)
        .allowsHitTesting(false)
    }
}