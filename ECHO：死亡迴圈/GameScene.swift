import SpriteKit
import UIKit

/// 五層房間探索戰鬥：清除全部數字房後解鎖魔王房，不設倒數時間。
@MainActor
final class GameScene: SKScene {
    private weak var session: GameSession?
    private let stage: Int
    private let upgrades: UpgradeState
    private let character: PlayableCharacter
    private let map: VaultMap
    private let world = SKNode()
    private let background = SKSpriteNode()
    private let doorLayer = SKNode()
    private let player = SKShapeNode(circleOfRadius: 24)
    private let encounter = RiftEncounter()
    private let recorder = EchoRecorder()
    private var playerArt: AnimatedEchoActor?
    private var projectiles: [SKSpriteNode] = []
    private var temporaryEffects: [SKNode] = []

    private static var projectileTextures: [PlayableCharacter: SKTexture] = [:]
    private var clearedRooms: Set<String> = []
    private var currentRoom = "S"
    private var availableDoors: [String: CGPoint] = [:]
    private var transitionProtection: TimeInterval = 1
    private var moveVector = CGVector.zero
    private var facing = CGVector(dx: 1, dy: 0)
    private var lastUpdateTime: TimeInterval = 0
    private var elapsed: TimeInterval = 0
    private var lastShotTime: TimeInterval = 0
    private var lastSkillTime: TimeInterval = -100
    private var invincibleUntil: TimeInterval = 0
    private var shieldUntil: TimeInterval = 0
    private var healingUntil: TimeInterval = 0
    private var nextHealingTick: TimeInterval = 0
    private var stateHistory: [(time: TimeInterval, position: CGPoint, health: Int)] = []
    private var hasCompletedStage = false

    init(session: GameSession, round: Int, recordings: [EchoRecording], upgrades: UpgradeState) {
        self.session = session
        stage = min(5, max(1, round))
        self.upgrades = upgrades
        character = session.selectedCharacter
        map = VaultMap.stages[min(5, max(1, round)) - 1]
        super.init(size: GameBalance.arenaSize)
        scaleMode = .aspectFit
        backgroundColor = SKColor(red: 5 / 255, green: 8 / 255, blue: 20 / 255, alpha: 1)
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        buildArena()
        buildEncounter()
        enterRoom("S", arrivalFrom: nil)
    }

    required init?(coder: NSCoder) { nil }

    private func buildArena() {
        addChild(world)

        background.texture = SKTexture(imageNamed: "EchoFloor\(stage)")
        background.size = size
        background.alpha = 0.64
        background.zPosition = -20
        world.addChild(background)

        let vignette = SKShapeNode(rectOf: CGSize(width: 1230, height: 670), cornerRadius: 28)
        vignette.strokeColor = stageColor.withAlphaComponent(0.7)
        vignette.fillColor = SKColor.black.withAlphaComponent(0.16)
        vignette.lineWidth = 5
        vignette.glowWidth = 12
        vignette.zPosition = -9
        world.addChild(vignette)

        doorLayer.zPosition = 4
        world.addChild(doorLayer)

        player.fillColor = .clear
        player.strokeColor = .clear
        player.zPosition = 10
        world.addChild(player)

        // 原本 96pt 放大至 132pt，戰鬥中更容易辨識角色與動作。
        let art = AnimatedEchoActor(hero: character.echoHeroKind, height: 132)
        player.addChild(art.node)
        playerArt = art
    }

    private func buildEncounter() {
        encounter.root.position = CGPoint(x: -size.width / 2, y: -size.height / 2)
        world.addChild(encounter.root)
    }

    func setMovement(_ vector: CGVector) {
        moveVector = vector
        if hypot(vector.dx, vector.dy) > 0.05 { facing = normalized(vector) }
    }

    func dash() {
        // 設計已移除閃避，保留空方法供舊鍵盤輸入相容。
    }

    func useCharacterSkill() {
        guard elapsed >= 0.5, elapsed - lastSkillTime >= character.skillCooldown else { return }
        lastSkillTime = elapsed
        playerArt?.play(.skill)
        applySkill(for: character, at: player.position)
    }

    override func update(_ currentTime: TimeInterval) {
        guard !isPaused, !hasCompletedStage else {
            lastUpdateTime = currentTime
            return
        }
        if lastUpdateTime == 0 { lastUpdateTime = currentTime }
        let delta = max(0, min(currentTime - lastUpdateTime, 0.1))
        lastUpdateTime = currentTime
        elapsed += delta
        transitionProtection = max(0, transitionProtection - delta)
        session?.updateElapsedTime(Int(elapsed))
        session?.updateSkillCooldown(character.skillCooldown - (elapsed - lastSkillTime))

        updatePlayer(delta: delta)
        recordStateHistory()
        updateActiveSkills()
        updateEncounter(delta: delta)
        guard !hasCompletedStage else { return }
        updateProjectiles(delta: delta)
        fireIfNeeded()
        processRoomProgress()
        guard !hasCompletedStage else { return }
        processDoorEntry()

        session?.updateEnemyCount(encounter.remainingEnemies,
                                  bossName: encounter.isBossRoom
                                      ? map.bossTitle
                                      : "%@清剿".localized(map.roomName(for: currentRoom)),
                                  bossHP: encounter.bossHP)
    }

    private func enterRoom(_ key: String, arrivalFrom: String?) {
        currentRoom = key
        transitionProtection = 1
        stateHistory.removeAll()
        clearTransientNodes()

        let safe = key == "S" || clearedRooms.contains(key)
        encounter.load(stage: stage,
                       room: key,
                       safe: safe,
                       tactic: session?.bossDecision.tactic ?? .areaDenial)

        if let arrivalFrom,
           let old = map.cells.first(where: { $0.key == arrivalFrom }),
           let new = map.cells.first(where: { $0.key == key }) {
            let rowDelta = new.row - old.row
            let columnDelta = new.column - old.column
            if columnDelta > 0 { player.position = CGPoint(x: -470, y: 0) }
            else if columnDelta < 0 { player.position = CGPoint(x: 470, y: 0) }
            else if rowDelta > 0 { player.position = CGPoint(x: 0, y: 210) }
            else { player.position = CGPoint(x: 0, y: -210) }
        } else {
            player.position = CGPoint(x: 0, y: -120)
        }

        rebuildDoors()
        session?.updateRoomState(
            currentRoom: currentRoom,
            clearedRooms: clearedRooms,
            isCleared: encounter.cleared,
            bossMaxHP: encounter.isBossRoom ? encounter.bossKind.hp : 0
        )
        session?.statusMessage = "第 %lld 層 · %@ / %@".localized(
            Int64(stage),
            map.title,
            map.roomName(for: key)
        )
    }

    private func rebuildDoors() {
        doorLayer.removeAllChildren()
        availableDoors.removeAll()
        guard encounter.cleared,
              let origin = map.cells.first(where: { $0.key == currentRoom }) else { return }

        for destination in map.exits(from: currentRoom) {
            guard destination != "B" || bossDoorUnlocked else { continue }
            guard let cell = map.cells.first(where: { $0.key == destination }) else { continue }
            let point: CGPoint
            let size: CGSize
            if cell.column > origin.column {
                point = CGPoint(x: 585, y: 0); size = CGSize(width: 46, height: 150)
            } else if cell.column < origin.column {
                point = CGPoint(x: -585, y: 0); size = CGSize(width: 46, height: 150)
            } else if cell.row > origin.row {
                point = CGPoint(x: 0, y: -290); size = CGSize(width: 170, height: 42)
            } else {
                point = CGPoint(x: 0, y: 290); size = CGSize(width: 170, height: 42)
            }
            availableDoors[destination] = point
            let gate = SKShapeNode(rectOf: size, cornerRadius: 12)
            gate.position = point
            gate.fillColor = (destination == "B" ? SKColor.systemYellow : stageColor).withAlphaComponent(0.2)
            gate.strokeColor = destination == "B" ? .systemYellow : stageColor
            gate.lineWidth = 4
            gate.glowWidth = 10
            doorLayer.addChild(gate)

            let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
            label.text = destination == "B" ? "BOSS" : destination
            label.fontSize = 16
            label.verticalAlignmentMode = .center
            label.position = point
            doorLayer.addChild(label)
        }
    }

    private var bossDoorUnlocked: Bool {
        map.combatRoomKeys.isSubset(of: clearedRooms)
    }

    private func updatePlayer(delta: TimeInterval) {
        let direction = normalized(moveVector)
        playerArt?.setMoving(hypot(moveVector.dx, moveVector.dy) > 0.05)
        if abs(moveVector.dx) > 0.05 { playerArt?.face(left: moveVector.dx < 0) }
        player.position.x += direction.dx * character.movementSpeed * delta
        player.position.y += direction.dy * character.movementSpeed * delta
        player.position.x = min(max(player.position.x, -570), 570)
        player.position.y = min(max(player.position.y, -285), 265)
    }

    private func updateEncounter(delta: TimeInterval) {
        let protected = elapsed < invincibleUntil || elapsed < shieldUntil
        let damage = encounter.update(delta: delta,
                                      player: toEncounter(player.position),
                                      invulnerable: protected)
        guard damage > 0 else { return }
        playerArt?.play(.hit)
        flashDamage()
        if session?.registerDamage(damage) == true {
            completeStage(cleared: false)
        }
    }

    private func processRoomProgress() {
        guard encounter.cleared else { return }

        if currentRoom == "B" {
            completeStage(cleared: true)
            return
        }

        if Int(currentRoom) != nil, !clearedRooms.contains(currentRoom) {
            clearedRooms.insert(currentRoom)
            // 普通戰鬥房只記錄淨化與分數，不恢復生命；擊敗 Boss 後下一關才回滿。
            session?.score += 150
            rebuildDoors()
            session?.updateRoomState(
                currentRoom: currentRoom,
                clearedRooms: clearedRooms,
                isCleared: encounter.cleared,
                bossMaxHP: encounter.isBossRoom ? encounter.bossKind.hp : 0
            )
        }
    }

    private func processDoorEntry() {
        guard transitionProtection <= 0, encounter.cleared else { return }
        guard let destination = availableDoors.first(where: {
            hypot($0.value.x - player.position.x, $0.value.y - player.position.y) < 72
        })?.key else { return }
        let previous = currentRoom
        enterRoom(destination, arrivalFrom: previous)
    }

    private func updateProjectiles(delta: TimeInterval) {
        for projectile in projectiles where projectile.parent != nil {
            guard let velocityX = projectile.userData?["velocityX"] as? Double,
                  let velocityY = projectile.userData?["velocityY"] as? Double else { continue }
            projectile.position.x += velocityX * delta
            projectile.position.y += velocityY * delta

            let damage = Int(projectile.userData?["damage"] as? Double ?? Double(character.attackDamage))
            if encounter.strike(at: toEncounter(projectile.position), damage: damage) {
                session?.registerPlayerDamage(CGFloat(damage))
                projectile.removeFromParent()
                session?.registerKillIfEnemyCountChanged(encounter.remainingEnemies)
            } else if abs(projectile.position.x) > 680 || abs(projectile.position.y) > 400 {
                projectile.removeFromParent()
            }
        }
        projectiles.removeAll { $0.parent == nil }
    }

    private func fireIfNeeded() {
        let interval = character.attackInterval * pow(0.85, Double(upgrades.fireRateLevel))
        guard elapsed - lastShotTime >= interval,
              let target = encounter.nearest(to: toEncounter(player.position)) else { return }
        lastShotTime = elapsed
        let targetPoint = fromEncounter(target)
        let direction = normalized(CGVector(dx: targetPoint.x - player.position.x,
                                            dy: targetPoint.y - player.position.y))
        facing = direction
        playerArt?.face(left: direction.dx < 0)
        playerArt?.play(.attack, duration: interval)
        let damage = character.attackDamage * pow(1.25, CGFloat(upgrades.damageLevel))
        createProjectile(at: player.position, direction: direction, damage: damage)
    }

    /// 五名英雄各自使用不同輪廓、顏色與光暈的攻擊投射物（快取貼圖避免每發重建 SKShapeNode）。
    private func createProjectile(at origin: CGPoint, direction: CGVector, damage: CGFloat) {
        let texture = Self.projectileTexture(for: character)
        let bolt = SKSpriteNode(texture: texture, size: texture.size())
        bolt.position = origin
        bolt.zRotation = atan2(direction.dy, direction.dx)
        bolt.zPosition = 8
        bolt.userData = [
            "velocityX": direction.dx * 620,
            "velocityY": direction.dy * 620,
            "damage": Double(damage)
        ]
        world.addChild(bolt)
        projectiles.append(bolt)
    }

    private static func projectileTexture(for character: PlayableCharacter) -> SKTexture {
        if let cached = projectileTextures[character] {
            return cached
        }
        let canvasSize = CGSize(width: 56, height: 56)
        let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        let image = UIGraphicsImageRenderer(size: canvasSize).image { context in
            let cg = context.cgContext
            cg.translateBy(x: center.x, y: center.y)

            let path: CGPath
            let fillColor: UIColor
            let strokeColor: UIColor
            var innerCoreRadius: CGFloat?

            switch character {
            case .daybreak:
                path = CGPath(roundedRect: CGRect(x: -15, y: -3.5, width: 30, height: 7), cornerWidth: 3, cornerHeight: 3, transform: nil)
                fillColor = .cyan
                strokeColor = .white
            case .prism:
                let mutable = CGMutablePath()
                mutable.move(to: CGPoint(x: 0, y: 12))
                mutable.addLine(to: CGPoint(x: 12, y: 0))
                mutable.addLine(to: CGPoint(x: 0, y: -12))
                mutable.addLine(to: CGPoint(x: -12, y: 0))
                mutable.closeSubpath()
                path = mutable
                fillColor = .systemBlue
                strokeColor = .white
            case .gravity:
                path = CGPath(ellipseIn: CGRect(x: -11, y: -11, width: 22, height: 22), transform: nil)
                fillColor = .purple
                strokeColor = .magenta
                innerCoreRadius = 4
            case .sprout:
                path = CGPath(ellipseIn: CGRect(x: -13, y: -6.5, width: 26, height: 13), transform: nil)
                fillColor = .systemGreen
                strokeColor = .yellow
            case .null:
                let mutable = CGMutablePath()
                mutable.move(to: CGPoint(x: 18, y: 0))
                mutable.addLine(to: CGPoint(x: -9, y: 9))
                mutable.addLine(to: CGPoint(x: -3, y: 0))
                mutable.addLine(to: CGPoint(x: -9, y: -9))
                mutable.closeSubpath()
                path = mutable
                fillColor = .systemRed
                strokeColor = .white
            }

            cg.saveGState()
            cg.setShadow(offset: .zero, blur: 10, color: fillColor.withAlphaComponent(0.9).cgColor)
            cg.addPath(path)
            cg.setFillColor(fillColor.cgColor)
            cg.fillPath()
            cg.restoreGState()

            cg.addPath(path)
            cg.setStrokeColor(strokeColor.cgColor)
            cg.setLineWidth(2)
            cg.strokePath()

            if let innerCoreRadius {
                cg.setFillColor(UIColor.black.cgColor)
                cg.fillEllipse(in: CGRect(x: -innerCoreRadius, y: -innerCoreRadius, width: innerCoreRadius * 2, height: innerCoreRadius * 2))
            }
        }
        let texture = SKTexture(image: image)
        projectileTextures[character] = texture
        return texture
    }

    private func applySkill(for character: PlayableCharacter, at origin: CGPoint) {
        switch character {
        case .daybreak:
            let targetTime = max(0, elapsed - 3)
            if let snapshot = stateHistory.last(where: { $0.time <= targetTime }) {
                player.position = snapshot.position
                session?.restoreHealth(to: snapshot.health)
            }
            invincibleUntil = elapsed + 0.8
            strikeArea(origin: origin, radius: 160, damage: 60, color: .cyan)
        case .prism:
            shieldUntil = elapsed + 5
            showPersistentField(at: origin, radius: 150, color: .systemBlue, duration: 5)
        case .gravity:
            strikeArea(origin: origin, radius: 220, damage: 70, color: .purple)
            showPersistentField(at: origin, radius: 220, color: .purple, duration: 4)
        case .sprout:
            healingUntil = elapsed + 6
            nextHealingTick = elapsed
            showPersistentField(at: origin, radius: 170, color: .systemGreen, duration: 6)
        case .null:
            session?.spendHealthPreservingOne(15)
            strikeArea(origin: origin, radius: 260, damage: 180, color: .systemRed)
        }
    }

    private func strikeArea(origin: CGPoint, radius: CGFloat, damage: Int, color: SKColor) {
        let hits = encounter.strikeArea(center: toEncounter(origin), radius: radius, damage: damage)
        if hits > 0 {
            session?.registerPlayerDamage(CGFloat(hits * damage))
            session?.registerKillIfEnemyCountChanged(encounter.remainingEnemies)
        }
        showPulse(at: origin, radius: radius, color: color)
    }

    private func updateActiveSkills() {
        if elapsed < healingUntil, elapsed >= nextHealingTick {
            nextHealingTick += 1
            session?.heal(8)
        }
    }

    private func recordStateHistory() {
        if let last = stateHistory.last, elapsed - last.time < 0.08 {
            return
        }
        stateHistory.append((elapsed, player.position, session?.health ?? character.maxHealth))
        stateHistory.removeAll { $0.time < elapsed - 3.2 }
    }

    private func completeStage(cleared: Bool) {
        guard !hasCompletedStage else { return }
        hasCompletedStage = true
        moveVector = .zero
        let record = recorder.finish(round: stage, duration: elapsed)
        session?.completeRound(recording: record, bossDefeated: cleared)
    }

    private func clearTransientNodes() {
        projectiles.forEach { $0.removeFromParent() }
        projectiles.removeAll()
        temporaryEffects.forEach { $0.removeFromParent() }
        temporaryEffects.removeAll()
    }

    private func showPersistentField(at position: CGPoint, radius: CGFloat, color: SKColor, duration: TimeInterval) {
        temporaryEffects.removeAll { $0.parent == nil }
        let field = SKShapeNode(circleOfRadius: radius)
        field.position = position
        field.strokeColor = color
        field.fillColor = color.withAlphaComponent(0.08)
        field.lineWidth = 5
        field.zPosition = 2
        world.addChild(field)
        temporaryEffects.append(field)
        field.run(.sequence([.wait(forDuration: duration), .fadeOut(withDuration: 0.25), .removeFromParent()]))
    }

    private func showPulse(at position: CGPoint, radius: CGFloat, color: SKColor) {
        temporaryEffects.removeAll { $0.parent == nil }
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.position = position
        ring.strokeColor = color
        ring.lineWidth = 8
        ring.setScale(0.1)
        world.addChild(ring)
        temporaryEffects.append(ring)
        ring.run(.sequence([.group([.scale(to: 1, duration: 0.24),
                                    .fadeOut(withDuration: 0.3)]),
                            .removeFromParent()]))
    }

    private func flashDamage() {
        player.run(.sequence([.fadeAlpha(to: 0.35, duration: 0.06),
                              .fadeAlpha(to: 1, duration: 0.14)]))
    }

    private var stageColor: SKColor {
        [.cyan, .systemPink, .orange, .purple, .systemRed][stage - 1]
    }

    private func toEncounter(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x + size.width / 2, y: point.y + size.height / 2)
    }

    private func fromEncounter(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2)
    }

    private func normalized(_ vector: CGVector) -> CGVector {
        let length = hypot(vector.dx, vector.dy)
        guard length > 0.001 else { return .zero }
        return CGVector(dx: vector.dx / length, dy: vector.dy / length)
    }
}
