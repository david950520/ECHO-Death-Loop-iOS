import Foundation
import SwiftData

@Model
final class PlayerProfile {
    @Attribute(.unique) var ownerID: String
    var nickname: String
    var bestScore: Int
    var preferredLanguage: String
    var soundEnabled: Bool
    var hapticsEnabled: Bool
    var reduceFlashes: Bool

    init(
        ownerID: String,
        nickname: String = "時間旅人",
        bestScore: Int = 0,
        preferredLanguage: String = "zh-Hant",
        soundEnabled: Bool = true,
        hapticsEnabled: Bool = true,
        reduceFlashes: Bool = false
    ) {
        self.ownerID = ownerID
        self.nickname = nickname
        self.bestScore = bestScore
        self.preferredLanguage = preferredLanguage
        self.soundEnabled = soundEnabled
        self.hapticsEnabled = hapticsEnabled
        self.reduceFlashes = reduceFlashes
    }
}

@Model
final class GameRun {
    @Attribute(.unique) var id: UUID
    var ownerID: String
    var mode: String
    var createdAt: Date
    var reachedRound: Int
    var score: Int
    var didWin: Bool
    var title: String

    init(
        id: UUID = UUID(),
        ownerID: String,
        mode: String,
        reachedRound: Int,
        score: Int,
        didWin: Bool,
        title: String
    ) {
        self.id = id
        self.ownerID = ownerID
        self.mode = mode
        createdAt = .now
        self.reachedRound = reachedRound
        self.score = score
        self.didWin = didWin
        self.title = title
    }
}

@Model
final class RoundRecord {
    @Attribute(.unique) var id: UUID
    var runID: UUID
    var ownerID: String
    var round: Int
    var survivedSeconds: Double
    var playerDamage: Double
    var echoDamage: Double
    var replayData: Data
    var aiSource: String
    var tactic: String

    init(
        id: UUID = UUID(),
        runID: UUID,
        ownerID: String,
        round: Int,
        survivedSeconds: Double,
        playerDamage: Double,
        echoDamage: Double,
        replayData: Data,
        aiSource: String = "離線規則",
        tactic: String = "zoneLock"
    ) {
        self.id = id
        self.runID = runID
        self.ownerID = ownerID
        self.round = round
        self.survivedSeconds = survivedSeconds
        self.playerDamage = playerDamage
        self.echoDamage = echoDamage
        self.replayData = replayData
        self.aiSource = aiSource
        self.tactic = tactic
    }
}

/// 集中處理整局資料的原子寫入，避免結算畫面重繪造成重複計分。
@MainActor
enum SaveStore {
    static let guestOwnerID = "local-guest"

    static func saveCompletedRun(session: GameSession, context: ModelContext) throws {
        guard !session.didPersistCurrentRun else { return }
        let run = GameRun(
            ownerID: guestOwnerID,
            mode: session.isDemoMode ? "demo" : "standard",
            reachedRound: session.currentRound,
            score: session.score,
            didWin: session.didWin,
            title: session.didWin ? "時間操縱者".localized : "裂縫倖存者".localized
        )
        context.insert(run)

        let encoder = JSONEncoder()
        for recording in session.recordings {
            let record = RoundRecord(
                runID: run.id,
                ownerID: guestOwnerID,
                round: recording.round,
                survivedSeconds: recording.duration,
                playerDamage: Double(session.roundDamage[recording.round, default: 0]),
                echoDamage: Double(session.echoDamage[recording.round, default: 0]),
                replayData: try encoder.encode(recording)
            )
            context.insert(record)
        }

        let descriptor = FetchDescriptor<PlayerProfile>(
            predicate: #Predicate { $0.ownerID == guestOwnerID }
        )
        let profile = try context.fetch(descriptor).first ?? PlayerProfile(ownerID: guestOwnerID)
        if profile.modelContext == nil { context.insert(profile) }
        profile.bestScore = max(profile.bestScore, session.score)
        try context.save()
        session.didPersistCurrentRun = true
    }
}
