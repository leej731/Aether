//
//  ShatterEffect.swift
//  Aether
//
//  Physics particle emitter for the deep left-swipe deletion (Section 2B):
//  "the card shatters into microscopic transparent shards."
//
//  Implemented with a SwiftUI Canvas + a lightweight Verlet particle system so
//  it stays GPU-light and avoids a UIKit CAEmitterLayer bridge.
//

import SwiftUI

private struct Shard: Identifiable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGVector
    var rotation: Double
    var angularVelocity: Double
    var size: CGFloat
    var opacity: Double
}

public struct ShatterEffect: View {
    public var isActive: Bool
    public var bounds: CGSize
    public var onFinished: () -> Void

    @State private var shards: [Shard] = []
    @State private var start: Date?

    public init(isActive: Bool, bounds: CGSize, onFinished: @escaping () -> Void) {
        self.isActive = isActive
        self.bounds = bounds
        self.onFinished = onFinished
    }

    public var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, _ in
                for shard in shards {
                    var rect = Path(CGRect(x: -shard.size / 2, y: -shard.size / 2,
                                           width: shard.size, height: shard.size))
                    var transform = CGAffineTransform.identity
                        .translatedBy(x: shard.position.x, y: shard.position.y)
                        .rotated(by: shard.rotation)
                    rect = rect.applying(transform)
                    ctx.opacity = shard.opacity
                    ctx.fill(rect, with: .color(.white.opacity(0.18)))
                    ctx.stroke(rect, with: .color(.white.opacity(0.35)), lineWidth: 0.5)
                }
            }
            .onChange(of: timeline.date) { _, now in
                step(at: now)
            }
        }
        .onChange(of: isActive) { _, active in
            if active { spawn() }
        }
        .allowsHitTesting(false)
    }

    private func spawn() {
        start = .now
        shards = (0..<60).map { _ in
            Shard(
                position: CGPoint(x: .random(in: 0...bounds.width),
                                  y: .random(in: 0...bounds.height)),
                velocity: CGVector(dx: .random(in: -120...120),
                                   dy: .random(in: -220 ... -40)),
                rotation: .random(in: 0...(2 * .pi)),
                angularVelocity: .random(in: -6...6),
                size: .random(in: 3...9),
                opacity: 1.0
            )
        }
    }

    private func step(at now: Date) {
        guard let start else { return }
        let dt: CGFloat = 1.0 / 60.0
        let gravity: CGFloat = 900
        for i in shards.indices {
            shards[i].velocity.dy += gravity * dt
            shards[i].position.x += shards[i].velocity.dx * dt
            shards[i].position.y += shards[i].velocity.dy * dt
            shards[i].rotation += shards[i].angularVelocity * dt
            shards[i].opacity = max(0, shards[i].opacity - dt * 1.4)
        }
        if now.timeIntervalSince(start) > 0.8 {
            shards.removeAll()
            self.start = nil
            onFinished()
        }
    }
}
