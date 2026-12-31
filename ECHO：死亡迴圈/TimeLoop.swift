import Foundation
import CoreGraphics

/// 可被測試替換的遊戲時鐘，所有真人與殘影共用同一條時間軸。
protocol GameClock {
    var now: TimeInterval { get }
}

struct SystemGameClock: GameClock {
    var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
}

/// 正規化座標讓回放資料不受實際裝置解析度影響。
struct EchoSample: Codable, Equatable {
    let time: TimeInterval
    let x: Double
    let y: Double
    let facingX: Double
    let facingY: Double
}

enum EchoEventKind: String, Codable {
    case shot
    case dash
    case skill
}

struct EchoEvent: Codable, Equatable {
    let time: TimeInterval
    let kind: EchoEventKind
    let x: Double
    let y: Double
    let directionX: Double
    let directionY: Double
    let magnitude: Double
}

struct EchoRecording: Codable, Equatable, Identifiable {
    let id: UUID
    let version: Int
    let round: Int
    let duration: TimeInterval
    let samples: [EchoSample]
    let events: [EchoEvent]

    init(
        id: UUID = UUID(),
        version: Int = 1,
        round: Int,
        duration: TimeInterval,
        samples: [EchoSample],
        events: [EchoEvent]
    ) {
        self.id = id
        self.version = version
        self.round = round
        self.duration = duration
        self.samples = samples
        self.events = events
    }
}

/// 戰鬥中只寫入記憶體，換輪時才一次封裝，避免每幀存取資料庫。
final class EchoRecorder {
    private let sampleInterval: TimeInterval
    private var nextSampleTime: TimeInterval = 0
    private(set) var samples: [EchoSample] = []
    private(set) var events: [EchoEvent] = []

    init(sampleRate: Double = 20) {
        sampleInterval = 1 / sampleRate
    }

    func recordPosition(
        at time: TimeInterval,
        position: CGPoint,
        facing: CGVector,
        arenaSize: CGSize
    ) {
        guard time + 0.0001 >= nextSampleTime else { return }
        while nextSampleTime <= time + 0.0001 {
            samples.append(
                EchoSample(
                    time: nextSampleTime,
                    x: position.x / arenaSize.width + 0.5,
                    y: position.y / arenaSize.height + 0.5,
                    facingX: facing.dx,
                    facingY: facing.dy
                )
            )
            nextSampleTime += sampleInterval
        }
    }

    func recordEvent(
        _ kind: EchoEventKind,
        at time: TimeInterval,
        position: CGPoint,
        direction: CGVector,
        magnitude: CGFloat,
        arenaSize: CGSize
    ) {
        events.append(
            EchoEvent(
                time: time,
                kind: kind,
                x: position.x / arenaSize.width + 0.5,
                y: position.y / arenaSize.height + 0.5,
                directionX: direction.dx,
                directionY: direction.dy,
                magnitude: magnitude
            )
        )
    }

    func finish(round: Int, duration: TimeInterval) -> EchoRecording {
        EchoRecording(
            round: round,
            duration: duration,
            samples: samples,
            events: events
        )
    }
}

/// 事件游標會一次吐出 (上一幀, 本幀] 內的全部事件，掉幀也不漏播或重播。
struct EchoPlaybackCursor {
    private(set) var eventIndex = 0

    mutating func events(upTo time: TimeInterval, in recording: EchoRecording) -> [EchoEvent] {
        var ready: [EchoEvent] = []
        while eventIndex < recording.events.count,
              recording.events[eventIndex].time <= time {
            ready.append(recording.events[eventIndex])
            eventIndex += 1
        }
        return ready
    }

    func interpolatedSample(at time: TimeInterval, in recording: EchoRecording) -> EchoSample? {
        guard let first = recording.samples.first else { return nil }
        guard time > first.time else { return first }
        guard let last = recording.samples.last else { return first }
        guard time < last.time else { return last }

        var lower = 0
        var upper = recording.samples.count - 1
        while lower + 1 < upper {
            let middle = (lower + upper) / 2
            if recording.samples[middle].time <= time {
                lower = middle
            } else {
                upper = middle
            }
        }

        let lhs = recording.samples[lower]
        let rhs = recording.samples[upper]
        let span = max(rhs.time - lhs.time, 0.0001)
        let progress = (time - lhs.time) / span
        return EchoSample(
            time: time,
            x: lhs.x + (rhs.x - lhs.x) * progress,
            y: lhs.y + (rhs.y - lhs.y) * progress,
            facingX: lhs.facingX + (rhs.facingX - lhs.facingX) * progress,
            facingY: lhs.facingY + (rhs.facingY - lhs.facingY) * progress
        )
    }
}

enum UpgradeKind: String, CaseIterable, Codable, Identifiable {
    case damage
    case fireRate
    case maxHealth
    case dashCooldown
    case pulseRadius
    case echoDamage

    var id: String { rawValue }

    var title: String {
        switch self {
        case .damage: "過載光彈".localized
        case .fireRate: "時間加速".localized
        case .maxHealth: "生命擴容".localized
        case .dashCooldown: "相位折返".localized
        case .pulseRadius: "脈衝擴張".localized
        case .echoDamage: "殘響共振".localized
        }
    }

    var detail: String {
        switch self {
        case .damage: "光彈傷害 +25%".localized
        case .fireRate: "射擊間隔 -15%".localized
        case .maxHealth: "最大生命 +25".localized
        case .dashCooldown: "閃避冷卻 -20%".localized
        case .pulseRadius: "脈衝半徑 +40".localized
        case .echoDamage: "殘影傷害倍率 +0.15".localized
        }
    }

    var symbol: String {
        switch self {
        case .damage: "bolt.fill"
        case .fireRate: "timer"
        case .maxHealth: "heart.fill"
        case .dashCooldown: "forward.end.fill"
        case .pulseRadius: "dot.radiowaves.left.and.right"
        case .echoDamage: "person.3.fill"
        }
    }
}

struct UpgradeState: Codable, Equatable {
    var damageLevel = 0
    var fireRateLevel = 0
    var maxHealthLevel = 0
    var dashCooldownLevel = 0
    var pulseRadiusLevel = 0
    var echoDamageLevel = 0

    var shotDamage: CGFloat { GameBalance.shotDamage * pow(1.25, CGFloat(damageLevel)) }
    var shotInterval: TimeInterval { GameBalance.shotInterval * pow(0.85, Double(fireRateLevel)) }
    var maxHealth: Int { GameBalance.playerMaxHP + maxHealthLevel * 25 }
    var dashCooldown: TimeInterval { GameBalance.dashCooldown * pow(0.8, Double(dashCooldownLevel)) }
    var pulseRadius: CGFloat { GameBalance.pulseRadius + CGFloat(pulseRadiusLevel * 40) }
    var echoMultiplier: CGFloat { 0.5 + CGFloat(echoDamageLevel) * 0.15 }

    mutating func apply(_ kind: UpgradeKind) {
        switch kind {
        case .damage: damageLevel += 1
        case .fireRate: fireRateLevel += 1
        case .maxHealth: maxHealthLevel += 1
        case .dashCooldown: dashCooldownLevel += 1
        case .pulseRadius: pulseRadiusLevel += 1
        case .echoDamage: echoDamageLevel += 1
        }
    }
}
