import SpriteKit

/// 五名可操作角色對應的動畫圖集名稱。
enum EchoHeroKind: String, CaseIterable {
    case daybreak = "Daybreak"
    case prism = "Prism"
    case gravity = "Gravity"
    case sprout = "Sprout"
    case null = "Null"
}

/// 角色圖集內提供的七種動作。
enum EchoMove: String, CaseIterable {
    case idle, run, attack, dash, skill, hit, death

    var frameCount: Int {
        switch self {
        case .idle: 4
        case .run, .skill: 8
        case .attack, .death: 6
        case .dash: 4
        case .hit: 3
        }
    }

    var frameTime: TimeInterval {
        switch self {
        case .idle: 0.16
        case .run: 0.08
        case .attack: 0.06
        case .dash: 0.05
        case .skill: 0.08
        case .hit: 0.08
        case .death: 0.12
        }
    }
}

/// 管理一名 SpriteKit 角色的待機、跑步與事件動畫。
@MainActor
final class AnimatedEchoActor {
    let node = SKNode()
    private let sprite: SKSpriteNode
    private let hero: EchoHeroKind
    private var baseMove: EchoMove = .idle
    private var isPlayingEvent = false
    private var eventToken: UInt64 = 0

    private static var clipCache: [EchoHeroKind: [EchoMove: [SKTexture]]] = [:]

    init(hero: EchoHeroKind, height: CGFloat = 96, isGhost: Bool = false) {
        self.hero = hero
        let clips = Self.clips(for: hero)
        let firstTexture = clips[.idle]?.first ?? SKTexture(imageNamed: "\(hero.rawValue)_idle_0")
        firstTexture.filteringMode = .nearest
        sprite = SKSpriteNode(texture: firstTexture)
        let ratio = firstTexture.size().width / max(firstTexture.size().height, 1)
        sprite.size = CGSize(width: height * ratio, height: height)
        // 原圖腳底位於約 60/256 高度，向下位移可讓 node.position 成為腳下座標。
        sprite.position.y = height * (0.5 - 60.0 / 256.0)
        if isGhost {
            sprite.color = .cyan
            sprite.colorBlendFactor = 0.48
            sprite.alpha = 0.58
        }
        node.addChild(sprite)
        playLoop(.idle)
    }

    func setMoving(_ moving: Bool) {
        let requested: EchoMove = moving ? .run : .idle
        guard requested != baseMove else { return }
        baseMove = requested
        if !isPlayingEvent { playLoop(requested) }
    }

    func face(left: Bool) {
        sprite.xScale = left ? -abs(sprite.xScale) : abs(sprite.xScale)
    }

    func play(_ move: EchoMove, duration: TimeInterval? = nil) {
        guard move != .idle, move != .run else {
            baseMove = move
            if !isPlayingEvent { playLoop(move) }
            return
        }
        let textures = Self.clips(for: hero)[move] ?? []
        guard !textures.isEmpty else { return }
        isPlayingEvent = true
        eventToken &+= 1
        let expectedToken = eventToken
        sprite.removeAction(forKey: "animation")
        let time = duration.map { $0 / Double(max(textures.count, 1)) } ?? move.frameTime
        let animation = SKAction.animate(with: textures, timePerFrame: max(0.025, time), resize: false, restore: false)
        sprite.run(.sequence([animation, .run { [weak self] in
            guard let self, self.eventToken == expectedToken else { return }
            self.isPlayingEvent = false
            self.playLoop(self.baseMove)
        }]), withKey: "animation")
    }

    private func playLoop(_ move: EchoMove) {
        let textures = Self.clips(for: hero)[move] ?? []
        guard !textures.isEmpty else { return }
        sprite.removeAction(forKey: "animation")
        sprite.run(.repeatForever(.animate(with: textures, timePerFrame: move.frameTime)), withKey: "animation")
    }

    private static func clips(for hero: EchoHeroKind) -> [EchoMove: [SKTexture]] {
        if let cached = clipCache[hero] {
            return cached
        }
        let atlas = SKTextureAtlas(named: "Echo\(hero.rawValue)")
        var built: [EchoMove: [SKTexture]] = [:]
        for move in EchoMove.allCases {
            built[move] = (0..<move.frameCount).map { index in
                let texture = atlas.textureNamed("\(hero.rawValue)_\(move.rawValue)_\(index)")
                texture.filteringMode = .nearest
                return texture
            }
        }
        clipCache[hero] = built
        return built
    }
}

extension PlayableCharacter {
    var echoHeroKind: EchoHeroKind {
        switch self {
        case .daybreak: .daybreak
        case .prism: .prism
        case .gravity: .gravity
        case .sprout: .sprout
        case .null: .null
        }
    }
}
