import Charts
import SwiftData
import SwiftUI

struct HistoryView: View {
    let onBack: () -> Void

    @Query(sort: \GameRun.createdAt, order: .reverse) private var runs: [GameRun]
    @State private var selectedRunID: UUID?

    private var selectedRun: GameRun? {
        guard let selectedRunID else { return runs.first }
        return runs.first(where: { $0.id == selectedRunID }) ?? runs.first
    }

    var body: some View {
        VStack(spacing: 14) {
            HistoryHeader(onBack: onBack)

            if runs.isEmpty {
                HistoryEmptyState()
            } else {
                HStack(alignment: .top, spacing: 18) {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 10) {
                            ForEach(runs) { run in
                                HistoryRunRow(
                                    run: run,
                                    isSelected: selectedRun?.id == run.id
                                ) {
                                    selectedRunID = run.id
                                }
                            }
                        }
                    }
                    .frame(width: 330)

                    if let selectedRun {
                        HistoryRunDetail(run: selectedRun)
                            .id(selectedRun.id)
                    }
                }
            }
        }
        .padding(.horizontal, 40)
        .padding(.vertical, 18)
    }
}

private struct HistoryHeader: View {
    let onBack: () -> Void

    var body: some View {
        HStack {
            Button(action: onBack) {
                Label("返回", systemImage: "chevron.left")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.cyan)

            Spacer()

            Label("戰績紀錄", systemImage: "chart.bar.xaxis")
                .font(.largeTitle.weight(.black))

            Spacer()

            Color.clear.frame(width: 70, height: 1)
        }
    }
}

private struct HistoryEmptyState: View {
    var body: some View {
        ContentUnavailableView {
            Label("尚無戰績", systemImage: "clock.arrow.circlepath")
        } description: {
            Text("完成一場遊戲後，戰績會自動保存在這裡。")
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct HistoryRunRow: View {
    let run: GameRun
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(run.didWin ? "勝利" : "失敗", systemImage: run.didWin ? "trophy.fill" : "xmark.octagon.fill")
                        .font(.headline.weight(.black))
                        .foregroundStyle(run.didWin ? .cyan : .red)
                    Spacer()
                    Text(run.createdAt, format: .dateTime.month().day().hour().minute())
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.55))
                }

                HStack {
                    Label("\(run.score)", systemImage: "star.fill")
                    Spacer()
                    Text("第 \(run.reachedRound) 關")
                }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white.opacity(0.8))
            }
            .padding(14)
            .background(isSelected ? Color.cyan.opacity(0.15) : Color.black.opacity(0.42), in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.cyan : Color.white.opacity(0.14), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct HistoryRunDetail: View {
    let run: GameRun

    @Query private var records: [RoundRecord]

    init(run: GameRun) {
        self.run = run
        let runID = run.id
        _records = Query(
            filter: #Predicate<RoundRecord> { $0.runID == runID },
            sort: \RoundRecord.round
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(run.title)
                        .font(.title2.weight(.black))
                    Text(run.createdAt, format: .dateTime.year().month().day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                Text(run.mode == "demo" ? "示範模式" : "標準模式")
                    .font(.caption.weight(.black))
                    .foregroundStyle(.cyan)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.cyan.opacity(0.12), in: Capsule())
            }

            HStack(spacing: 12) {
                HistoryStatCard(title: "分數", value: "\(run.score)", symbol: "star.fill")
                HistoryStatCard(title: "抵達關卡", value: "\(run.reachedRound) / 5", symbol: "flag.checkered")
                HistoryStatCard(title: "結果", value: run.didWin ? "勝利" : "失敗", symbol: run.didWin ? "trophy.fill" : "xmark.octagon.fill")
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("每關有效傷害")
                    .font(.headline.weight(.black))

                if records.isEmpty {
                    Text("這場對局沒有可顯示的回合傷害資料。")
                        .foregroundStyle(.white.opacity(0.55))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Chart(records) { record in
                        BarMark(
                            x: .value("輪次", "R\(record.round)"),
                            y: .value("有效傷害", record.playerDamage)
                        )
                        .foregroundStyle(Color.cyan.gradient)
                    }
                    .chartLegend(.hidden)
                    .accessibilityLabel("每關玩家有效傷害比較")
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.black.opacity(0.42), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.14)))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct HistoryStatCard: View {
    let title: LocalizedStringKey
    let value: String
    let symbol: String

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: symbol)
                .foregroundStyle(.cyan)
            Text(value)
                .font(.title3.monospacedDigit().weight(.black))
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }
}
