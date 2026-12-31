import Foundation

/// 五關探索地圖資料。字串座標直接對應企劃圖，方便期末報告說明關卡拓樸。
struct VaultMap {
    struct Cell: Hashable {
        let key: String
        let row: Int
        let column: Int
    }

    let title: String
    let subtitle: String
    let bossTitle: String
    let layout: [String]
    let roomNames: [String: String]

    static var stages: [VaultMap] { [
        VaultMap(title: "霜牙冰窟".localized, subtitle: "直線長廊".localized, bossTitle: "霜牙狼王".localized, layout: ["S123B"],
                 roomNames: ["S": "入口".localized, "1": "冰橋".localized, "2": "霜門".localized, "3": "狼穴".localized, "B": "王室".localized]),
        VaultMap(title: "燐光花園".localized, subtitle: "雙翼岔路".localized, bossTitle: "燐火蛾后".localized, layout: [".2..","S14B",".3.."],
                 roomNames: ["S": "入口".localized, "1": "花心".localized, "2": "北蕊".localized, "3": "南蕊".localized, "4": "蛹室".localized, "B": "王室".localized]),
        VaultMap(title: "熔核工廠".localized, subtitle: "環形輸送線".localized, bossTitle: "斷層巨像".localized, layout: [".345B","S12.."],
                 roomNames: ["S": "入口".localized, "1": "鍋爐".localized, "2": "輸送帶".localized, "3": "熔爐".localized, "4": "壓床".localized, "5": "核心".localized, "B": "王室".localized]),
        VaultMap(title: "深淵星臺".localized, subtitle: "雙塔星橋".localized, bossTitle: "深淵之眼".localized, layout: [".2..5.","S1346B"],
                 roomNames: ["S": "入口".localized, "1": "西臺".localized, "2": "星鏡".localized, "3": "星橋".localized, "4": "月廊".localized, "5": "觀測室".localized, "6": "東臺".localized, "B": "王室".localized]),
        VaultMap(title: "終時王座".localized, subtitle: "時鐘外環".localized, bossTitle: "終時皇帝".localized, layout: [".234.","S1.5B",".876."],
                 roomNames: ["S": "入口".localized, "1": "西鐘".localized, "2": "晨光".localized, "3": "正午".localized, "4": "黃昏".localized, "5": "東鐘".localized, "6": "入夜".localized, "7": "午夜".localized, "8": "黎明".localized, "B": "王座".localized])
    ] }

    var cells: [Cell] {
        layout.enumerated().flatMap { row, value in
            value.enumerated().compactMap { column, character in
                character == "." ? nil : Cell(key: String(character), row: row, column: column)
            }
        }
    }

    var combatRoomKeys: Set<String> {
        Set(cells.map(\.key).filter { Int($0) != nil })
    }

    func exits(from key: String) -> [String] {
        guard let origin = cells.first(where: { $0.key == key }) else { return [] }
        return cells.filter {
            abs($0.row - origin.row) + abs($0.column - origin.column) == 1
        }.map(\.key)
    }

    func roomName(for key: String) -> String {
        roomNames[key] ?? key
    }
}
