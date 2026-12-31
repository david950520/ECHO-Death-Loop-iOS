import SwiftUI
import TipKit
import Observation

@MainActor
@Observable
final class TutorialProgress {
    enum Step: Equatable {
        case lobby, characterSelection, confirmCharacter, movement, skill, complete
    }

    private(set) var step: Step = .lobby
    let startTip = StartLoopTip()
    let characterSelectionTip = CharacterSelectionTip()
    let confirmCharacterTip = ConfirmCharacterTip()
    let movementTip = MovementTip()
    let skillTip = PulseTip()

    func advance(from expectedStep: Step) {
        guard step == expectedStep else { return }
        switch expectedStep {
        case .lobby: step = .characterSelection
        case .characterSelection: step = .confirmCharacter
        case .confirmCharacter: step = .movement
        case .movement: step = .skill
        case .skill: step = .complete
        case .complete: break
        }
    }
}

enum GameTips {
    static let resetRequestedKey = "TipKitResetRequested"

    static let allTypes: [any Tip.Type] = [
        StartLoopTip.self,
        SettingsTip.self,
        CharacterSelectionTip.self,
        ConfirmCharacterTip.self,
        MovementTip.self,
        PulseTip.self
    ]

    static func requestReplayOnNextLaunch() {
        UserDefaults.standard.set(true, forKey: resetRequestedKey)
    }
}

struct StartLoopTip: Tip {
    var title: Text { Text("開始你的第一輪迴圈") }
    var message: Text? { Text("點擊「開始迴圈」選擇角色，依序淨化五個區域並擊敗 Boss。") }
    var image: Image? { Image(systemName: "bolt.fill") }
}

struct SettingsTip: Tip {
    var title: Text { Text("先調整操作與語言") }
    var message: Text? { Text("設定中可切換搖桿或鍵盤、介面語言、背景音樂，也能重播這套操作教學。") }
    var image: Image? { Image(systemName: "gearshape.fill") }
}

struct CharacterSelectionTip: Tip {
    var title: Text { Text("直接點擊角色選擇") }
    var message: Text? { Text("五名角色有不同生命值、速度、攻擊與專屬技能；點擊角色即可查看完整資料。") }
    var image: Image? { Image(systemName: "person.3.fill") }
}

struct ConfirmCharacterTip: Tip {
    var title: Text { Text("確認角色並進入戰鬥") }
    var message: Text? { Text("確認右側的能力與技能說明後，點擊下方按鈕開始本輪遊戲。") }
    var image: Image? { Image(systemName: "checkmark.circle.fill") }
}

struct MovementTip: Tip {
    var title: Text { Text("移動、射擊與探索") }
    var message: Text? { Text("使用左下角搖桿或方向鍵移動；角色會自動射擊最近的敵人，清除敵人後從發光出口前往下一區。") }
    var image: Image? { Image(systemName: "move.3d") }
}

struct PulseTip: Tip {
    var title: Text { Text("施放角色專屬技能") }
    var message: Text? { Text("按下空白鍵施放技能。右下角面板顯示技能名稱與冷卻時間，出現 READY 時即可再次施放。") }
    var image: Image? { Image(systemName: "sparkles") }
}
