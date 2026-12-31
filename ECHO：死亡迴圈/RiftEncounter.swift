import SpriteKit
import UIKit

enum RiftKind: Int, CaseIterable {
    case tick, bat, crab, jelly, shade, fang, moth, titan, iris, kronos

    var key: String { ["Tick","Bat","Crab","Jelly","Shade","Fang","Moth","Titan","Iris","Kronos"][rawValue] }
    var title: String {
        ["裂隙蛛".localized, "電翼蝠".localized, "鐵鉗蟹".localized,
         "脈衝水母".localized, "幽影".localized, "霜牙狼王".localized,
         "燐火蛾后".localized, "斷層巨像".localized, "深淵之眼".localized,
         "終時皇帝".localized][rawValue]
    }
    var hp: Int { [30,42,105,72,88,450,700,1000,1350,1800][rawValue] }
    var speed: CGFloat { [94,135,52,66,114,30,34,38,42,46][rawValue] }
    var damage: Int { [8,9,15,12,14,12,16,20,24,28][rawValue] }
    var period: Double { [1.6,2,3,3.4,2.5,8,7,6,5,4][rawValue] }
    var warning: Double { [0.38,0.5,0.72,0.75,0.65,1.5,1.3,1.2,1.1,1][rawValue] }
    var boss: Bool { rawValue >= 5 }
    var radius: CGFloat { boss ? 53 : 23 }
    var ranged: Bool { [.bat, .jelly, .shade].contains(self) }
}

private enum RiftArea {
    case disk(CGPoint, CGFloat)
    case strip(CGPoint, CGFloat, CGFloat)

    func contains(_ point: CGPoint) -> Bool {
        switch self {
        case let .disk(origin, radius):
            return hypot(point.x - origin.x, point.y - origin.y) <= radius
        case let .strip(origin, angle, radius):
            return abs((point.y - origin.y) * cos(angle) - (point.x - origin.x) * sin(angle)) <= radius
        }
    }

    @MainActor
    func draw(in parent: SKNode) {
        let shape: SKShapeNode
        switch self {
        case let .disk(origin, radius):
            shape = SKShapeNode(circleOfRadius: radius)
            shape.position = origin
        case let .strip(origin, angle, radius):
            shape = SKShapeNode(rectOf: CGSize(width: 1600, height: radius * 2))
            shape.position = origin
            shape.zRotation = angle
        }
        shape.strokeColor = .orange
        shape.lineWidth = 2
        shape.fillColor = SKColor.red.withAlphaComponent(0.23)
        parent.addChild(shape)
    }
}

@MainActor
private final class RiftUnit {
    let kind: RiftKind
    let node = SKSpriteNode()
    let marker = SKNode()
    var hp: Int
    var delay: Double
    var shotDelay: Double
    var zones: [RiftArea] = []
    var state = ""
    var flash = 0.0
    private let clips: [String: [SKTexture]]
    let tactic: BossTactic

    private static var clipCache: [RiftKind: [String: [SKTexture]]] = [:]

    private static func clips(for kind: RiftKind) -> [String: [SKTexture]] {
        if let cached = clipCache[kind] {
            return cached
        }
        let atlas = SKTextureAtlas(named: "Rift" + kind.key)
        var built: [String: [SKTexture]] = [:]
        for (name, count) in [("idle", 4), ("move", 8), ("cast", 8), ("hit", 3), ("death", 6)] {
            built[name] = (0..<count).map { atlas.textureNamed("\(kind.key)_\(name)_\($0)") }
        }
        clipCache[kind] = built
        return built
    }

    init(_ kind: RiftKind, at point: CGPoint, parent: SKNode, tactic: BossTactic = .areaDenial) {
        self.kind = kind
        hp = kind.hp
        delay = kind.period
        shotDelay = 1.2 + Double(kind.rawValue) * 0.25
        self.tactic = tactic
        self.clips = Self.clips(for: kind)

        let side: CGFloat = kind.boss ? 195 : 94
        node.size = CGSize(width: side, height: side)
        node.position = point
        node.zPosition = 3
        marker.zPosition = 1
        parent.addChild(node)
        parent.addChild(marker)
        show("idle")
    }

    func show(_ name: String) {
        guard state != name, let textures = clips[name], !textures.isEmpty else { return }
        state = name
        let frameTime = name == "cast" ? kind.warning / 8 : (name == "hit" ? 0.045 : 0.09)
        let action = SKAction.animate(with: textures, timePerFrame: frameTime, resize: false, restore: false)
        node.texture = textures.first
        let loops = name == "move" || name == "idle"
        node.run(loops ? .repeatForever(action) : action, withKey: "clip")
    }

    func target(_ player: CGPoint) -> [RiftArea] {
        let origin = node.position
        let base: [RiftArea]
        switch kind {
        case .tick: base = [.disk(origin, 48)]
        case .bat: base = [.disk(player, 46)]
        case .crab: base = [.disk(origin, 90)]
        case .jelly: base = [.disk(player, 80)]
        case .shade: base = [.strip(player, atan2(player.y-origin.y, player.x-origin.x), 22)]
        case .fang: base = [.disk(player, 90)]
        case .moth: base = [-180,0,180].map { .disk(CGPoint(x: player.x + CGFloat($0), y: player.y), 78) }
        case .titan: base = [.strip(player,0,38), .strip(player,.pi/2,38), .disk(player,110)]
        case .iris: base = [.strip(player,.pi/4,40), .strip(player,-.pi/4,40), .disk(player,125)]
        case .kronos: base = [.strip(player,0,41), .strip(player,.pi/2,41), .strip(player,.pi/4,41), .strip(player,-.pi/4,41), .disk(player,132)]
        }
        guard kind.boss && tactic == .areaDenial else { return base }
        return base + [.disk(CGPoint(x: player.x + 150, y: player.y), 52),
                       .disk(CGPoint(x: player.x - 150, y: player.y), 52)]
    }

    func step(_ delta: Double, player: CGPoint) -> Int {
        delay -= delta
        shotDelay -= delta
        flash -= delta
        let dx = player.x - node.position.x
        let dy = player.y - node.position.y
        let distance = max(0.001, hypot(dx, dy))
        let stop: CGFloat = kind.boss ? 210 : ((kind == .tick || kind == .crab) ? 32 : 155)

        if zones.isEmpty && delay <= kind.warning {
            if (kind == .tick || kind == .crab) && distance > (kind == .tick ? 44 : 80) {
                delay = kind.warning + delta
            } else {
                marker.removeAllActions()
                marker.removeAllChildren()
                marker.alpha = 1
                zones = target(player)
                zones.forEach { $0.draw(in: marker) }
                show("cast")
            }
        }

        if !zones.isEmpty {
            marker.alpha = 0.55 + 0.45 * (1 - max(0, delay) / kind.warning)
            if delay <= 0 {
                let hit = zones.contains { $0.contains(player) }
                zones.removeAll()
                marker.run(.fadeOut(withDuration: 0.16))
                let base = (kind == .kronos && hp <= kind.hp / 2) ? 3 : kind.period
                delay += kind.boss && tactic == .rapidCast ? base * 0.78 : base
                show("idle")
                return hit ? kind.damage : 0
            }
        } else if flash <= 0 {
            if distance > stop {
                let pursuit: CGFloat = kind.boss && tactic == .pursuit ? 1.45 : 1
                let amount = min(distance - stop, kind.speed * pursuit * CGFloat(delta))
                node.position.x += amount * dx / distance
                node.position.y += amount * dy / distance
                show("move")
            } else {
                show("idle")
            }
        }
        return 0
    }
}

@MainActor
private final class HostileProjectile {
    let node: SKSpriteNode
    let velocity: CGVector
    let damage: Int

    private static let sharedTexture: SKTexture = {
        let size = CGSize(width: 40, height: 40)
        let image = UIGraphicsImageRenderer(size: size).image { rendererContext in
            let cg = rendererContext.cgContext
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            cg.setFillColor(UIColor.systemPink.withAlphaComponent(0.28).cgColor)
            cg.fillEllipse(in: CGRect(x: center.x - 16, y: center.y - 16, width: 32, height: 32))
            cg.setFillColor(UIColor.systemPink.cgColor)
            cg.fillEllipse(in: CGRect(x: center.x - 9, y: center.y - 9, width: 18, height: 18))
            cg.setStrokeColor(UIColor.orange.cgColor)
            cg.setLineWidth(2)
            cg.strokeEllipse(in: CGRect(x: center.x - 9, y: center.y - 9, width: 18, height: 18))
        }
        return SKTexture(image: image)
    }()

    init(origin: CGPoint, target: CGPoint, damage: Int, parent: SKNode) {
        let direction = CGVector(dx: target.x - origin.x, dy: target.y - origin.y)
        let length = max(0.001, hypot(direction.dx, direction.dy))
        velocity = CGVector(dx: direction.dx / length * 260, dy: direction.dy / length * 260)
        self.damage = damage
        node = SKSpriteNode(texture: Self.sharedTexture, size: CGSize(width: 40, height: 40))
        node.position = origin
        node.zPosition = 5
        parent.addChild(node)
    }
}

@MainActor
final class RiftEncounter {
    let root = SKNode()
    private var units: [RiftUnit] = []
    private var hostileProjectiles: [HostileProjectile] = []
    private var stage = 1
    private var protection = 0.0
    private var contactProtection = 0.0
    private var tactic: BossTactic = .areaDenial
    private(set) var cleared = false
    private(set) var isBossRoom = false

    var bossHP: Int { units.first(where: { $0.kind.boss })?.hp ?? 0 }
    var remainingEnemies: Int { units.count }
    var bossKind: RiftKind { RiftKind.allCases[stage + 4] }

    /// 進入新房間時建立固定敵群；入口房不生成敵人。
    func load(stage value: Int, room: String, safe: Bool, tactic: BossTactic = .areaDenial) {
        root.removeAllChildren()
        units.removeAll()
        hostileProjectiles.removeAll()
        stage = min(5, max(1, value))
        self.tactic = tactic
        isBossRoom = room == "B"
        protection = 0
        contactProtection = 0
        cleared = safe

        guard !safe else { return }
        if isBossRoom {
            units.append(RiftUnit(bossKind, at: CGPoint(x: 640, y: 500), parent: root, tactic: tactic))
            return
        }

        let count = min(6, 2 + stage + (Int(room) ?? 1) / 2)
        let points = [
            CGPoint(x: 180, y: 560), CGPoint(x: 1100, y: 560),
            CGPoint(x: 180, y: 175), CGPoint(x: 1100, y: 175),
            CGPoint(x: 640, y: 550), CGPoint(x: 640, y: 180)
        ]
        for index in 0..<count {
            let kindIndex = (index + (Int(room) ?? 1) + stage - 1) % min(5, stage + 1)
            units.append(RiftUnit(RiftKind.allCases[kindIndex], at: points[index], parent: root))
        }
    }

    /// 回傳本幀玩家受到的最高傷害。包含招式、接觸傷害與敵方飛行物。
    func update(delta: TimeInterval, player: CGPoint, invulnerable: Bool = false) -> Int {
        guard !cleared, delta > 0 else { return 0 }
        let dt = min(delta, 0.1)
        protection -= dt
        contactProtection -= dt
        var damage = 0

        for enemy in units {
            damage = max(damage, enemy.step(dt, player: player))

            // 遠程小怪會定期發射真正移動的彈丸。
            if enemy.kind.ranged && enemy.shotDelay <= 0 && enemy.zones.isEmpty {
                hostileProjectiles.append(
                    HostileProjectile(origin: enemy.node.position,
                                      target: player,
                                      damage: max(5, enemy.kind.damage - 2),
                                      parent: root)
                )
                enemy.shotDelay = 1.6 + Double(enemy.kind.rawValue) * 0.2
                enemy.show("cast")
            }

            // 玩家碰到敵人也會扣血，並以短暫保護避免每幀連續扣除。
            let contactDistance = enemy.kind.radius + 25
            if contactProtection <= 0,
               hypot(enemy.node.position.x - player.x, enemy.node.position.y - player.y) <= contactDistance {
                damage = max(damage, max(5, enemy.kind.damage / 2))
                contactProtection = 0.55
            }
        }

        for projectile in hostileProjectiles where projectile.node.parent != nil {
            projectile.node.position.x += projectile.velocity.dx * dt
            projectile.node.position.y += projectile.velocity.dy * dt
            if hypot(projectile.node.position.x - player.x, projectile.node.position.y - player.y) <= 28 {
                damage = max(damage, projectile.damage)
                projectile.node.removeFromParent()
            } else if projectile.node.position.x < -40 || projectile.node.position.x > 1320 ||
                        projectile.node.position.y < -40 || projectile.node.position.y > 760 {
                projectile.node.removeFromParent()
            }
        }
        hostileProjectiles.removeAll { $0.node.parent == nil }

        if units.isEmpty {
            cleared = true
            hostileProjectiles.forEach { $0.node.removeFromParent() }
            hostileProjectiles.removeAll()
        }
        guard damage > 0, !invulnerable, protection <= 0 else { return 0 }
        protection = 0.32
        return damage
    }

    func nearest(to point: CGPoint) -> CGPoint? {
        units.map { $0.node.position }.min {
            hypot($0.x - point.x, $0.y - point.y) < hypot($1.x - point.x, $1.y - point.y)
        }
    }

    @discardableResult
    func strike(at point: CGPoint, damage: Int, splash: CGFloat = 0) -> Bool {
        guard !cleared, damage > 0 else { return false }
        var touched = false
        for enemy in Array(units) {
            guard hypot(point.x - enemy.node.position.x, point.y - enemy.node.position.y)
                    <= enemy.kind.radius + max(0, splash) else { continue }
            touched = true
            enemy.hp = max(0, enemy.hp - damage)
            if enemy.hp == 0 {
                enemy.marker.removeFromParent()
                enemy.show("death")
                enemy.node.run(.sequence([.wait(forDuration: 0.55), .removeFromParent()]))
                units.removeAll { $0 === enemy }
                if units.isEmpty { cleared = true }
            } else if enemy.zones.isEmpty {
                enemy.flash = 0.135
                enemy.show("hit")
            }
            if splash <= 0 { break }
        }
        return touched
    }

    @discardableResult
    func strikeArea(center: CGPoint, radius: CGFloat, damage: Int) -> Int {
        let targets = units.filter {
            hypot($0.node.position.x - center.x, $0.node.position.y - center.y) <= radius + $0.kind.radius
        }
        var hits = 0
        for target in targets where strike(at: target.node.position, damage: damage) {
            hits += 1
        }
        return hits
    }
}
