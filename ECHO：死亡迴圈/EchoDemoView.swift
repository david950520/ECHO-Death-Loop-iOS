import SwiftUI
import SpriteKit

/// 可從主畫面進入的角色動畫檢查場景，方便期末展示七套動作。
@MainActor
final class EchoShowcaseScene: SKScene {
    private var actors: [AnimatedEchoActor] = []

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .aspectFit
        backgroundColor = SKColor(red: 8 / 255, green: 11 / 255, blue: 24 / 255, alpha: 1)
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        buildShowcase()
    }

    required init?(coder: NSCoder) { nil }

    private func buildShowcase() {
        for (index, hero) in EchoHeroKind.allCases.enumerated() {
            let actor = AnimatedEchoActor(hero: hero, height: 130)
            actor.node.position = CGPoint(x: CGFloat(index - 2) * 215, y: 30)
            addChild(actor.node)
            actors.append(actor)

            let label = SKLabelNode(text: hero.rawValue.uppercased())
            label.fontName = "AvenirNext-Bold"
            label.fontSize = 20
            label.fontColor = .cyan
            label.position = CGPoint(x: actor.node.position.x, y: -85)
            addChild(label)
        }

        let moves: [EchoMove] = [.idle, .run, .attack, .dash, .skill, .hit, .death]
        var delay: TimeInterval = 0
        for move in moves {
            run(.sequence([.wait(forDuration: delay), .run { [weak self] in
                self?.actors.forEach { $0.play(move) }
            }]))
            delay += max(Double(move.frameCount) * move.frameTime + 0.45, 1.2)
        }
        run(.sequence([.wait(forDuration: delay), .run { [weak self] in self?.buildCycle() }]))
    }

    private func buildCycle() {
        let cycle = SKAction.sequence(EchoMove.allCases.map { move in
            .sequence([.run { [weak self] in self?.actors.forEach { $0.play(move) } }, .wait(forDuration: max(Double(move.frameCount) * move.frameTime + 0.45, 1.2))])
        })
        run(.repeatForever(cycle), withKey: "showcaseCycle")
    }
}

struct EchoDemoView: View {
    let onClose: () -> Void
    private let scene = EchoShowcaseScene(size: GameBalance.arenaSize)

    var body: some View {
        ZStack(alignment: .topLeading) {
            SpriteView(scene: scene)
                .ignoresSafeArea()
            Button(action: onClose) {
                Label("返回主畫面", systemImage: "chevron.left")
                    .font(.headline.weight(.bold))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(.black.opacity(0.72), in: Capsule())
                    .overlay(Capsule().stroke(.cyan.opacity(0.65)))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.cyan)
            .padding(24)
        }
    }
}
