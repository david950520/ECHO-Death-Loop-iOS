import Foundation
#if canImport(FirebaseAILogic)
import FirebaseAILogic
#endif

enum BossTactic: String, Codable, CaseIterable {
    case rapidCast
    case areaDenial
    case pursuit
}

enum AIDecisionSource: String, Codable {
    case gemini = "Gemini 決策"
    case offline = "離線規則"
}

struct BossDecision: Codable, Equatable {
    let tactic: BossTactic
    let cell: Int
    let line: String
    let reason: String
    let source: AIDecisionSource
}

struct PlayerBehaviorSummary: Codable, Equatable {
    let gridResidence: [Double]
    let damageCells: [Int]
    let dodgeDirections: [String: Int]
    let survivalSeconds: Double
    let echoDamageRatio: Double
    let availableEchoSeconds: Double
    let previousTactic: BossTactic?
    let language: String
}

/// AI 僅能選擇白名單戰術與格位；所有傷害、時間仍由本機規則控制。
enum BossDecisionValidator {
    static func decode(_ data: Data, hasUsableEcho: Bool) -> BossDecision? {
        guard data.count <= 4_096,
              let decision = try? JSONDecoder().decode(BossDecision.self, from: data),
              (0...8).contains(decision.cell),
              decision.line.count <= 80,
              decision.reason.count <= 120 else {
            return nil
        }

        return decision
    }

    static func offlineFallback(summary: PlayerBehaviorSummary) -> BossDecision {
        let cell = summary.gridResidence.enumerated().max(by: { $0.element < $1.element })?.offset ?? 4
        let line: String
        switch summary.language {
        case "en": line = "You always return there. Move."
        case "ja": line = "またそこか。今度は動け。"
        default: line = "又回到同一格？這次換你移動了。"
        }
        return BossDecision(
            tactic: summary.survivalSeconds > 45 ? .rapidCast : .areaDenial,
            cell: cell,
            line: line,
            reason: "玩家在此區域停留時間最長。".localized,
            source: .offline
        )
    }
}

protocol BossAIService {
    func requestDecision(summary: PlayerBehaviorSummary) async -> BossDecision
}

/// Firebase 尚未回覆、逾時或離線時的安全實作，確保戰局永遠可以繼續。
struct OfflineBossAIService: BossAIService {
    func requestDecision(summary: PlayerBehaviorSummary) async -> BossDecision {
        BossDecisionValidator.offlineFallback(summary: summary)
    }
}

#if canImport(FirebaseAILogic)
/// 真正透過 Firebase AI Logic 呼叫 Gemini；模型只選白名單戰術，數值仍由遊戲端控制。
struct FirebaseGeminiBossAIService: BossAIService {
    func requestDecision(summary: PlayerBehaviorSummary) async -> BossDecision {
        do {
            let input = try JSONEncoder().encode(summary)
            let statistics = String(decoding: input, as: UTF8.self)
            let prompt = """
            你是科幻動作遊戲的 Boss 導演。根據玩家統計，從 rapidCast、areaDenial、pursuit 選一項戰術。
            cell 必須是 0 到 8；line 最多 30 個中文字；reason 最多 50 個中文字。
            source 固定輸出 gemini。只輸出 JSON：
            {"tactic":"rapidCast","cell":4,"line":"台詞","reason":"原因","source":"Gemini 決策"}
            玩家統計：\(statistics)
            """
            let model = FirebaseAI.firebaseAI(backend: .googleAI())
                .generativeModel(modelName: "gemini-3.5-flash-lite")
            let response = try await withThrowingTaskGroup(of: GenerateContentResponse.self) { group in
                group.addTask {
                    try await model.generateContent(prompt)
                }
                group.addTask {
                    try await Task.sleep(for: .seconds(2.5))
                    throw AIServiceError.timeout
                }
                guard let first = try await group.next() else {
                    throw AIServiceError.emptyResponse
                }
                group.cancelAll()
                return first
            }
            guard let text = response.text else { throw AIServiceError.emptyResponse }
            let cleaned = text
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard let data = cleaned.data(using: .utf8),
                  let decision = BossDecisionValidator.decode(data, hasUsableEcho: false) else {
                throw AIServiceError.invalidResponse
            }
            return decision
        } catch {
            return BossDecisionValidator.offlineFallback(summary: summary)
        }
    }
}

private enum AIServiceError: Error {
    case emptyResponse
    case invalidResponse
    case timeout
}
#endif

enum BossAIServiceFactory {
    static var live: any BossAIService {
        #if canImport(FirebaseAILogic)
        FirebaseGeminiBossAIService()
        #else
        OfflineBossAIService()
        #endif
    }
}
