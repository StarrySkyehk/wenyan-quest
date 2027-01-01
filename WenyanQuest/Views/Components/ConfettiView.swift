import SwiftUI

// MARK: - Confetti Celebration Overlay

struct ConfettiView: View {
    var isActive: Bool
    var particleCount: Int
    var duration: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startDate: Date?
    @State private var particles: [ConfettiParticle] = []

    init(
        isActive: Bool = true,
        particleCount: Int = 72,
        duration: Double = 3.2
    ) {
        self.isActive = isActive
        self.particleCount = particleCount
        self.duration = duration
    }

    var body: some View {
        Group {
            if isActive && !reduceMotion {
                TimelineView(.animation) { timeline in
                    Canvas { context, size in
                        guard let startDate else { return }
                        let elapsed = timeline.date.timeIntervalSince(startDate)
                        guard elapsed >= 0, elapsed <= duration + 0.6 else { return }

                        for p in particles {
                            let localTime = elapsed - p.delay
                            guard localTime > 0 else { continue }

                            let progress = min(localTime / duration, 1.0)
                            let originX = size.width * p.originXRatio
                            let x = originX
                                + p.velocityX * localTime
                                + sin(localTime * p.swayFreq + p.phase) * p.swayAmp
                            let y = -20
                                + p.velocityY * localTime
                                + 0.5 * p.gravity * localTime * localTime

                            guard y < size.height + 40 else { continue }

                            let fadeOut = progress > 0.72 ? max(0, (1.0 - progress) / 0.28) : 1.0
                            let flipScale = max(0.25, abs(cos(localTime * p.flipSpeed + p.phase)))

                            var pieceContext = context
                            pieceContext.opacity = fadeOut
                            pieceContext.translateBy(x: x, y: y)
                            pieceContext.rotate(by: .radians(p.rotationSpeed * localTime + p.initialRotation))
                            pieceContext.scaleBy(x: flipScale, y: 1.0)

                            let rect = CGRect(
                                x: -p.width / 2,
                                y: -p.height / 2,
                                width: p.width,
                                height: p.height
                            )

                            switch p.shape {
                            case .ribbon:
                                pieceContext.fill(
                                    Path(roundedRect: rect, cornerRadius: 2),
                                    with: .color(p.color)
                                )
                            case .circle:
                                pieceContext.fill(
                                    Path(ellipseIn: rect),
                                    with: .color(p.color)
                                )
                            case .diamond:
                                var diamond = Path()
                                diamond.move(to: CGPoint(x: 0, y: -p.height / 2))
                                diamond.addLine(to: CGPoint(x: p.width / 2, y: 0))
                                diamond.addLine(to: CGPoint(x: 0, y: p.height / 2))
                                diamond.addLine(to: CGPoint(x: -p.width / 2, y: 0))
                                diamond.closeSubpath()
                                pieceContext.fill(diamond, with: .color(p.color))
                            }
                        }
                    }
                }
                .allowsHitTesting(false)
                .ignoresSafeArea()
            }
        }
        .onAppear {
            if isActive {
                spawnBurst()
            }
        }
        .onChange(of: isActive) { _, nowActive in
            if nowActive {
                spawnBurst()
            }
        }
    }

    private func spawnBurst() {
        let palette: [Color] = [
            DuoColor.featherGreen,
            DuoColor.skyBlue,
            DuoColor.sunGold,
            DuoColor.coralRed,
            DuoColor.royalPurple,
            DuoColor.flameOrange,
            DuoColor.jadeTeal
        ]

        var generated: [ConfettiParticle] = []
        generated.reserveCapacity(particleCount)

        for i in 0..<particleCount {
            let color = palette[i % palette.count]
            let shape = ConfettiShape.allCases[i % ConfettiShape.allCases.count]
            let width: CGFloat = shape == .ribbon ? CGFloat.random(in: 7...11) : CGFloat.random(in: 8...12)
            let height: CGFloat = shape == .ribbon ? CGFloat.random(in: 14...20) : width

            generated.append(
                ConfettiParticle(
                    originXRatio: Double.random(in: 0.06...0.94),
                    velocityX: Double.random(in: -90...90),
                    velocityY: Double.random(in: 120...290),
                    gravity: Double.random(in: 180...320),
                    swayAmp: Double.random(in: 14...38),
                    swayFreq: Double.random(in: 2.5...5.5),
                    phase: Double.random(in: 0...(Double.pi * 2)),
                    rotationSpeed: Double.random(in: -6...6),
                    initialRotation: Double.random(in: 0...(Double.pi * 2)),
                    flipSpeed: Double.random(in: 3...8),
                    delay: Double.random(in: 0...0.45),
                    width: width,
                    height: height,
                    color: color,
                    shape: shape
                )
            )
        }

        particles = generated
        startDate = Date()
    }
}

private enum ConfettiShape: CaseIterable {
    case ribbon
    case circle
    case diamond
}

private struct ConfettiParticle {
    let originXRatio: Double
    let velocityX: Double
    let velocityY: Double
    let gravity: Double
    let swayAmp: Double
    let swayFreq: Double
    let phase: Double
    let rotationSpeed: Double
    let initialRotation: Double
    let flipSpeed: Double
    let delay: Double
    let width: CGFloat
    let height: CGFloat
    let color: Color
    let shape: ConfettiShape
}
