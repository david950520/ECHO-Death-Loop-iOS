import SwiftUI
import SpriteKit

enum PlayableCharacter: String, CaseIterable, Codable, Identifiable {
    case daybreak
    case prism
    case gravity
    case sprout
    case null

    var id: String { rawValue }

    var chineseName: String {
        switch self {
        case .daybreak: "白晝".localized
        case .prism: "稜鏡".localized
        case .gravity: "引潮".localized
        case .sprout: "芽".localized
        case .null: "逆相".localized
        }
    }

    var englishName: String {
        rawValue.uppercased()
    }

    var maxHealth: Int {
        switch self {
        case .daybreak: 100
        case .prism: 180
        case .gravity: 85
        case .sprout: 110
        case .null: 150
        }
    }

    var attackDamage: CGFloat {
        switch self {
        case .daybreak: 15
        case .prism: 12
        case .gravity: 22
        case .sprout: 10
        case .null: 35
        }
    }

    var movementSpeed: CGFloat {
        switch self {
        case .daybreak: 280
        case .prism: 180
        case .gravity: 210
        case .sprout: 240
        case .null: 190
        }
    }

    var attackInterval: TimeInterval {
        switch self {
        case .daybreak: 0.3
        case .prism: 0.4
        case .gravity: 0.5
        case .sprout: 0.25
        case .null: 0.65
        }
    }

    var skillCooldown: TimeInterval {
        switch self {
        case .daybreak: 12
        case .prism: 15
        case .gravity: 14
        case .sprout: 18
        case .null: 20
        }
    }

    var skillName: String {
        switch self {
        case .daybreak: "時間回溯".localized
        case .prism: "絕對領域".localized
        case .gravity: "奇點崩塌".localized
        case .sprout: "生命綻放".localized
        case .null: "終焉審判".localized
        }
    }

    var skillEnglishName: String {
        switch self {
        case .daybreak: "TIME REWIND"
        case .prism: "ABSOLUTE DOMAIN"
        case .gravity: "SINGULARITY"
        case .sprout: "LIFE BLOOM"
        case .null: "FINAL JUDGMENT"
        }
    }

    var role: String {
        switch self {
        case .daybreak: "高機動・持續輸出".localized
        case .prism: "坦克・防禦".localized
        case .gravity: "範圍控制・聚怪".localized
        case .sprout: "治療・續航".localized
        case .null: "爆發輸出・清場".localized
        }
    }

    var difficulty: Int {
        switch self {
        case .daybreak: 3
        case .prism: 1
        case .gravity: 4
        case .sprout: 2
        case .null: 5
        }
    }

    var skillDescription: String {
        switch self {
        case .daybreak:
            "瞬間回到 3 秒前的位置，補回這段時間損失的生命值，並保留期間獲得的治療。回溯後無敵 0.8 秒，施放地點會同時爆炸，造成 60 點範圍傷害。".localized
        case .prism:
            "在腳下展開半徑 150、耐久值 200 的防護罩，持續 5 秒，攔截從外部射入的敵方飛行物。護罩到期或破裂時釋放衝擊波，造成 50 點傷害。".localized
        case .gravity:
            "在最近的敵人腳下生成黑洞，吸引半徑 220 內的普通敵人，持續 4 秒。每秒造成 15 點傷害，結束時再造成 70 點爆炸傷害。Boss 免疫吸引，但移動速度降低 25%。".localized
        case .sprout:
            "醫療無人機在施放地點建立半徑 170 的治療區，持續 6 秒。區內玩家每秒恢復 8 點生命值，最多恢復 48 點，攻擊速度同時提高 20%。".localized
        case .null:
            "消耗 15 點生命值，至少保留 1 點。蓄力 1.2 秒期間無法移動，受到的傷害降低 60%。對半徑 260 內的敵人造成 180 點傷害，直接消滅生命值低於 30% 的普通敵人。Boss 免疫直接消滅效果。".localized
        }
    }

    var color: Color {
        switch self {
        case .daybreak: .cyan
        case .prism: .blue
        case .gravity: .purple
        case .sprout: .green
        case .null: .red
        }
    }

    var spriteColor: SKColor {
        switch self {
        case .daybreak: .cyan
        case .prism: .systemBlue
        case .gravity: .purple
        case .sprout: .systemGreen
        case .null: .systemRed
        }
    }

    var rosterAlignment: UnitPoint {
        switch self {
        case .daybreak: UnitPoint(x: 0.08, y: 0.5)
        case .prism: UnitPoint(x: 0.30, y: 0.5)
        case .gravity: UnitPoint(x: 0.51, y: 0.5)
        case .sprout: UnitPoint(x: 0.71, y: 0.5)
        case .null: UnitPoint(x: 0.92, y: 0.5)
        }
    }
}
