import Shared
import Inventory
import RunningFilms
import Staff
import TicketSales
import SwiftUI

struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false
    @State private var sweepAcross = false
    @State private var marqueeOffset: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                background

                VStack(spacing: 0) {
                    FilmPerforationRail(offset: marqueeOffset)
                        .frame(height: 18)
                        .padding(.top, 24)

                    Spacer(minLength: 18)

                    VStack(spacing: 18) {
                        ZStack {
                            Circle()
                                .fill(Color.purple.opacity(0.28))
                                .frame(width: 246, height: 246)
                                .blur(radius: 24)

                            Image("KodeeInLove")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 230, height: 230)
                                .background {
                                    Circle()
                                        .fill(Color.white.opacity(0.96))
                                        .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 2))
                                        .frame(width: 194, height: 194)
                                }
                                .rotationEffect(.degrees(reduceMotion ? 0 : (hasAppeared ? 4 : -6)))
                                .scaleEffect(hasAppeared ? 1 : 0.72)
                                .offset(y: hasAppeared && !reduceMotion ? -4 : 0)
                                .shadow(color: .black.opacity(0.24), radius: 14, x: 0, y: 10)
                                .accessibilityHidden(true)
                        }
                        .frame(height: 250)

                        VStack(spacing: 10) {
                            Text(getCinemaName())
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.75)
                                .lineLimit(2)

                            Text("Compiled for the big screen")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(.white.opacity(0.78))
                        }
                        .padding(.horizontal, 28)
                        .opacity(hasAppeared ? 1 : 0)
                        .offset(y: hasAppeared ? 0 : 14)
                    }

                    Spacer(minLength: 24)

                    VStack(spacing: 12) {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.05)
                        Text("PREPARING YOUR FEATURE")
                            .font(.caption2.weight(.semibold))
                            .tracking(1.8)
                            .foregroundStyle(.white.opacity(0.64))
                    }
                    .padding(.bottom, 30)

                    FilmPerforationRail(offset: marqueeOffset)
                        .frame(height: 18)
                        .padding(.bottom, 24)
                }

                LinearGradient(
                    colors: [.clear, .white.opacity(0.4), .white.opacity(0.75), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(width: 56, height: geometry.size.height * 1.4)
                .rotationEffect(.degrees(24))
                .offset(x: sweepAcross ? geometry.size.width + 140 : -geometry.size.width - 140)
                .blendMode(.screen)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
            .ignoresSafeArea()
            .onAppear(perform: startAnimations)
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }

    private var background: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.06, blue: 0.2),
                    Color(red: 0.19, green: 0.08, blue: 0.37),
                    Color(red: 0.08, green: 0.07, blue: 0.2)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color.purple.opacity(0.42), .clear],
                center: .init(x: 0.5, y: 0.42),
                startRadius: 12,
                endRadius: 310
            )

            RadialGradient(
                colors: [Color.orange.opacity(0.13), .clear],
                center: .init(x: 0.92, y: 0.86),
                startRadius: 4,
                endRadius: 250
            )
        }
        .ignoresSafeArea()
    }

    private func startAnimations() {
        withAnimation(reduceMotion ? .linear(duration: 0.01) : .spring(response: 0.72, dampingFraction: 0.68)) {
            hasAppeared = true
        }

        guard !reduceMotion else { return }
        withAnimation(.linear(duration: 2.8).repeatForever(autoreverses: false)) {
            sweepAcross = true
        }
        withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
            marqueeOffset = -44
        }
    }
}


private struct FilmPerforationRail: View {
    let offset: CGFloat

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 12) {
                ForEach(0..<24, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(.white.opacity(0.48))
                        .frame(width: 22, height: 10)
                }
            }
            .offset(x: offset)
            .frame(height: geometry.size.height)
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(.white.opacity(0.14))
                    .frame(height: 1)
            }
        }
        .accessibilityHidden(true)
    }
}