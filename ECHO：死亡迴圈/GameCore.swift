import Foundation
import Observation
import CoreGraphics
import SpriteKit

enum GameBalance {
    static let arenaSize = CGSize(width: 1280, height: 720)
    static let playerMaxHP = 100
    static let playerSpeed: CGFloat = 220
    static let shotDamage: CGFloat = 12
    static let shotInterval: TimeInterval = 0.35
    static let dashDistance: CGFloat = 110
    static let dashCooldown: TimeInterval = 2
    static let pulseRadius: CGFloat = 160
    static let pulseDamage: CGFloat = 40
    static let pulseCooldown: TimeInterval = 6
    static let enemySpawnInterval: TimeInterval = 2
    static let roundDuration: TimeInterval = 60
    static let bossHealth: CGFloat = 1_800
}

enum AppRoute: Equatable {
    case lobby
    case history
    case settings
    case animationDemo
    case characterSelection
    case battle
    case upgrade
    case result
}

enum ControlScheme: String, CaseIterable, Identifiable {
    case touchJoystick
    case keyboard

    var id: String { rawValue }

    var title: String {
        switch self {
        case .touchJoystick: "螢幕圓形搖桿".localized
        case .keyboard: "鍵盤方向鍵".localized
        }
    }

    var detail: String {
        switch self {
        case .touchJoystick: "使用左下角圓形搖桿自由移動".localized
        case .keyboard: "使用硬體鍵盤的 ↑ ↓ ← → 移動".localized
        }
    }

    var symbol: String {
        switch self {
        case .touchJoystick: "circle.circle"
        case .keyboard: "keyboard"
        }
    }
}

@MainActor
@Observable
final class GameSession {
    var route: AppRoute = .lobby
    var health = GameBalance.playerMaxHP
    var timeRemaining = Int(GameBalance.roundDuration)
    var elapsedTime = 0
    var enemiesRemaining = 0
    var bossName = ""
    var bossHealth = 0
    var bossMaxHealth = 0
    var currentRoom = "S"
    var clearedRooms: Set<String> = []
    var isRoomCleared = true
    var bossDecision = BossDecision(
        tactic: .areaDenial,
        cell: 4,
        line: "裂隙正在分析你的戰鬥方式。".localized,
        reason: "等待 AI 戰術決策。".localized,
        source: .offline
    )
    var score = 0
    var kills = 0
    var currentRound = 1
    var isPaused = false
    var didWin = false
    var statusMessage = "時間裂縫尚未穩定".localized
    var scene: GameScene?
    var recordings: [EchoRecording] = []
    var upgrades = UpgradeState()
    var upgradeChoices: [UpgradeKind] = []
    var roundDamage: [Int: CGFloat] = [:]
    var echoDamage: [Int: CGFloat] = [:]
    var didPersistCurrentRun = false
    var isDemoMode = false
    var selectedCharacter = PlayableCharacter.daybreak
    var skillCooldownRemaining: TimeInterval = 0
    var isPreparingRound = false
    private var pendingDemoMode = false
    private var lastObservedEnemyCount = 0
    var controlScheme: ControlScheme {
        didSet {
            UserDefaults.standard.set(controlScheme.rawValue, forKey: "controlScheme")
        }
    }

    init() {
        let savedValue = UserDefaults.standard.string(forKey: "controlScheme")
        controlScheme = ControlScheme(rawValue: savedValue ?? "") ?? .touchJoystick
    }

    var activeRoundDuration: TimeInterval {
        isDemoMode ? 12 : GameBalance.roundDuration
    }

    var effectiveMaxHealth: Int {
        selectedCharacter.maxHealth + upgrades.maxHealthLevel * 25
    }

    var currentMap: VaultMap {
        VaultMap.stages[min(5, max(1, currentRound)) - 1]
    }

    func prepareCharacterSelection(demoMode: Bool) {
        pendingDemoMode = demoMode
        route = .characterSelection
    }

    func selectCharacter(_ character: PlayableCharacter) {
        selectedCharacter = character
    }

    func confirmCharacterSelection(_ character: PlayableCharacter) {
        guard !isPreparingRound else { return }
        selectedCharacter = character
        startRun(demoMode: pendingDemoMode)
    }

    private func startRun(demoMode: Bool = false) {
        guard !isPreparingRound else { return }
        isPreparingRound = true
        isDemoMode = demoMode
        score = 0
        kills = 0
        currentRound = 1
        recordings = []
        upgrades = UpgradeState()
        roundDamage = [:]
        echoDamage = [:]
        didWin = false
        didPersistCurrentRun = false
        Task {
            await refreshBossDecision()
            beginRound()
        }
    }

    func beginRound() {
        isPreparingRound = false
        health = effectiveMaxHealth
        timeRemaining = 0
        elapsedTime = 0
        enemiesRemaining = 0
        bossHealth = 0
        bossMaxHealth = 0
        currentRoom = "S"
        clearedRooms = []
        isRoomCleared = true
        lastObservedEnemyCount = 0
        isPaused = false
        skillCooldownRemaining = 0
        statusMessage = currentRound == 5
            ? "最終關卡 · 終時皇帝".localized
            : "第 %lld 關 · 殲滅全部裂隙生物".localized(Int64(currentRound))
        scene = GameScene(session: self, round: currentRound, recordings: recordings, upgrades: upgrades)
        route = .battle
    }

    func togglePause() {
        isPaused.toggle()
        if isPaused {
            scene?.setMovement(.zero)
        }
        scene?.isPaused = isPaused
    }

    @discardableResult
    func registerDamage(_ amount: Int) -> Bool {
        guard route == .battle, !isPaused else { return false }
        health = max(0, health - amount)
        return health == 0
    }

    func registerKill() {
        kills += 1
        score += 100
    }

    func registerPlayerDamage(_ amount: CGFloat) {
        roundDamage[currentRound, default: 0] += amount
    }

    func registerEchoDamage(_ amount: CGFloat, sourceRound: Int) {
        echoDamage[sourceRound, default: 0] += amount
    }

    func updateTime(_ seconds: Int) {
        let clamped = max(0, seconds)
        if timeRemaining != clamped { timeRemaining = clamped }
    }

    func updateElapsedTime(_ seconds: Int) {
        let clamped = max(0, seconds)
        if elapsedTime != clamped { elapsedTime = clamped }
    }

    func updateEnemyCount(_ count: Int, bossName: String, bossHP: Int) {
        let clampedCount = max(0, count)
        let clampedBossHP = max(0, bossHP)
        if enemiesRemaining != clampedCount { enemiesRemaining = clampedCount }
        if self.bossName != bossName { self.bossName = bossName }
        if bossHealth != clampedBossHP { bossHealth = clampedBossHP }
        lastObservedEnemyCount = count
    }

    func updateRoomState(currentRoom: String, clearedRooms: Set<String>, isCleared: Bool, bossMaxHP: Int) {
        if self.currentRoom != currentRoom { self.currentRoom = currentRoom }
        if self.clearedRooms != clearedRooms { self.clearedRooms = clearedRooms }
        if self.isRoomCleared != isCleared { self.isRoomCleared = isCleared }
        if self.bossMaxHealth != bossMaxHP { self.bossMaxHealth = bossMaxHP }
    }

    func registerKillIfEnemyCountChanged(_ count: Int) {
        if count < lastObservedEnemyCount {
            for _ in 0..<(lastObservedEnemyCount - count) { registerKill() }
        }
        lastObservedEnemyCount = count
    }

    func updateSkillCooldown(_ remaining: TimeInterval) {
        let clamped = max(0, remaining)
        let quantized = clamped <= 0.01 ? 0 : (clamped * 10).rounded(.up) / 10
        if abs(skillCooldownRemaining - quantized) > 0.001 {
            skillCooldownRemaining = quantized
        }
    }

    func heal(_ amount: Int) {
        guard route == .battle else { return }
        health = min(effectiveMaxHealth, health + amount)
    }

    func restoreHealth(to value: Int) {
        guard route == .battle else { return }
        health = min(effectiveMaxHealth, max(1, value))
    }

    func spendHealthPreservingOne(_ amount: Int) {
        guard route == .battle else { return }
        health = max(1, health - amount)
    }

    func completeRound(recording: EchoRecording, bossDefeated: Bool) {
        guard route == .battle else { return }
        scene?.isPaused = true

        guard bossDefeated else {
            didWin = false
            statusMessage = "裂隙生物擊潰了這次遠征".localized
            route = .result
            return
        }

        if currentRound < 5 {
            score += Int(recording.duration) * 10
            prepareUpgradeChoices()
            statusMessage = "第 %lld 關已完全淨化".localized(Int64(currentRound))
            route = .upgrade
            return
        }

        didWin = true
        score += 3_000
        score += Int(recording.duration) * 10
        statusMessage = "五道裂隙全部關閉".localized
        route = .result
    }

    func chooseUpgrade(_ kind: UpgradeKind) {
        guard !isPreparingRound, route == .upgrade, upgradeChoices.contains(kind) else { return }
        isPreparingRound = true
        upgrades.apply(kind)
        currentRound += 1
        Task {
            await refreshBossDecision()
            beginRound()
        }
    }

    func returnToLobby() {
        isPreparingRound = false
        scene = nil
        route = .lobby
    }

    func openSettings() {
        route = .settings
    }

    func openHistory() {
        route = .history
    }

    func openAnimationDemo() {
        // 切換到獨立展示場景前停止舊戰鬥，避免背景中的回合計時改寫頁面路由。
        scene?.isPaused = true
        scene = nil
        route = .animationDemo
    }

    private func refreshBossDecision() async {
        statusMessage = "AI 正在為第 %lld 關調整 Boss 戰術".localized(Int64(currentRound))
        let summary = PlayerBehaviorSummary(
            gridResidence: Array(repeating: 0, count: 9),
            damageCells: [],
            dodgeDirections: [:],
            survivalSeconds: Double(elapsedTime),
            echoDamageRatio: 0,
            availableEchoSeconds: 0,
            previousTactic: bossDecision.tactic,
            language: LanguageManager.shared.selectedLanguage.rawValue
        )
        bossDecision = await BossAIServiceFactory.live.requestDecision(summary: summary)
    }

    private func prepareUpgradeChoices() {
        // 無殘影、無閃避版本只提供目前戰鬥中確實生效的三種強化。
        upgradeChoices = [.damage, .fireRate, .maxHealth]
    }
}
