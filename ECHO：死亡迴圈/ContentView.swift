import SwiftUI
import UIKit
import SpriteKit
import SwiftData
import TipKit
import Charts

struct ContentView: View {
    @State private var session = GameSession()
    @State private var authService = AuthService()
    @State private var isGuest = false
    @State private var tutorialProgress = TutorialProgress()

    var body: some View {
        ZStack {
            CosmicBackground()

            if authService.isAuthenticated || isGuest {
                switch session.route {
                case .lobby:
                    LobbyView(session: session, tutorialProgress: tutorialProgress)
                case .history:
                    HistoryView { session.returnToLobby() }
                case .settings:
                    SettingsView(
                        session: session,
                        authService: authService,
                        isGuest: $isGuest
                    )
                case .animationDemo:
                    EchoDemoView { session.returnToLobby() }
                case .characterSelection:
                    CharacterSelectionView(session: session, tutorialProgress: tutorialProgress)
                case .battle:
                    BattleView(session: session, tutorialProgress: tutorialProgress)
                case .upgrade:
                    UpgradeView(session: session)
                case .result:
                    ResultView(session: session)
                }
            } else {
                LoginView(authService: authService) {
                    isGuest = true
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            BackgroundMusicPlayer.shared.applySavedPreference()
        }
    }
}

private struct LoginView: View {
    let authService: AuthService
    let continueAsGuest: () -> Void
    @State private var email = ""
    @State private var password = ""
    @State private var isRegistering = false

    var body: some View {
        HStack(spacing: 70) {
            VStack(alignment: .leading, spacing: 10) {
                Text("ECHO")
                    .font(.system(size: 76, weight: .black, design: .rounded))
                    .tracking(12)
                    .shadow(color: .cyan, radius: 24)
                Text("裂隙遠征")
                    .font(.title.weight(.black))
                    .tracking(8)
                    .foregroundStyle(.cyan)
                Text("登入後，讓每次戰鬥都屬於你的時間線。")
                    .foregroundStyle(.white.opacity(0.58))
            }
            .frame(maxWidth: 470, alignment: .leading)

            VStack(spacing: 16) {
                Text(isRegistering ? "建立特工檔案".localized : "登入時間實驗室".localized)
                    .font(.largeTitle.weight(.black))

                TextField("電子郵件", text: $email)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .neonField()

                SecureField("密碼（至少 6 個字元）", text: $password)
                    .textContentType(isRegistering ? .newPassword : .password)
                    .neonField()

                if let message = authService.errorMessage {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    Task {
                        if isRegistering {
                            await authService.register(email: email, password: password)
                        } else {
                            await authService.signIn(email: email, password: password)
                        }
                    }
                } label: {
                    HStack {
                        if authService.isWorking { ProgressView().tint(.black) }
                        Text(isRegistering ? "註冊並登入".localized : "登入".localized)
                    }
                    .font(.headline.weight(.black))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(NeonButtonStyle())
                .disabled(email.isEmpty || password.count < 6 || authService.isWorking)

                Button(isRegistering ? "已有帳號？返回登入".localized : "還沒有帳號？建立帳號".localized) {
                    isRegistering.toggle()
                    authService.clearError()
                }
                .buttonStyle(.plain)
                .foregroundStyle(.cyan)

                Divider().overlay(.white.opacity(0.15))

                Button(action: continueAsGuest) {
                    Label("訪客試玩", systemImage: "person.crop.circle.dashed")
                        .font(.headline.weight(.bold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white.opacity(0.72))
            }
            .padding(30)
            .frame(width: 430)
            .background(.black.opacity(0.68), in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(.cyan.opacity(0.45), lineWidth: 2))
            .shadow(color: .cyan.opacity(0.18), radius: 25)
        }
        .padding(44)
    }
}

private extension View {
    func neonField() -> some View {
        padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.cyan.opacity(0.3)))
    }
}

private struct BundleBackground: View {
    private let image: UIImage?
    private let alignment: Alignment

    init(resource: String, alignment: Alignment = .center) {
        self.alignment = alignment
        image = Bundle.main.url(forResource: resource, withExtension: "png")
            .flatMap { UIImage(contentsOfFile: $0.path) }
    }

    var body: some View {
        GeometryReader { proxy in
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: alignment)
                    .clipped()
            } else {
                Color(red: 8 / 255, green: 11 / 255, blue: 24 / 255)
            }
        }
    }
}

private struct CosmicBackground: View {
    var body: some View {
        ZStack {
            Color(red: 8 / 255, green: 11 / 255, blue: 24 / 255)
            RadialGradient(
                colors: [Color.purple.opacity(0.28), .clear],
                center: .center,
                startRadius: 20,
                endRadius: 520
            )
            Canvas { context, size in
                for index in 0..<70 {
                    let x = CGFloat((index * 83) % 997) / 997 * size.width
                    let y = CGFloat((index * 47) % 991) / 991 * size.height
                    context.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)),
                        with: .color(.white.opacity(index.isMultiple(of: 4) ? 0.65 : 0.2))
                    )
                }
            }
        }
        .ignoresSafeArea()
    }
}

private struct LobbyView: View {
    let session: GameSession
    let tutorialProgress: TutorialProgress
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var isCompactHeight: Bool {
        verticalSizeClass == .compact
    }

    var body: some View {
        ZStack {
            BundleBackground(resource: "CommandHallBackground")
                .overlay(Color.black.opacity(0.24))
                .ignoresSafeArea()

            VStack(spacing: isCompactHeight ? 12 : 20) {
                VStack(spacing: isCompactHeight ? 3 : 6) {
                    Text("ECHO")
                        .font(.system(size: isCompactHeight ? 58 : 76, weight: .black, design: .rounded))
                        .tracking(isCompactHeight ? 11 : 14)
                        .foregroundStyle(.white)
                        .shadow(color: .cyan, radius: 20)
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)

                    Text("死亡迴圈")
                        .font((isCompactHeight ? Font.title2 : Font.title).weight(.semibold))
                        .tracking(isCompactHeight ? 6 : 8)
                        .foregroundStyle(.cyan)

                    Text("YOU ARE YOUR OWN ARMY.")
                        .font((isCompactHeight ? Font.caption2 : Font.caption).weight(.bold))
                        .tracking(isCompactHeight ? 3.5 : 4)
                        .foregroundStyle(.white.opacity(0.58))
                }
                .multilineTextAlignment(.center)
                .padding(.bottom, isCompactHeight ? 5 : 10)

                VStack(spacing: isCompactHeight ? 10 : 12) {
                    if tutorialProgress.step == .lobby {
                        TipView(tutorialProgress.startTip, arrowEdge: .bottom)
                    }

                    Button {
                        tutorialProgress.startTip.invalidate(reason: .actionPerformed)
                        tutorialProgress.advance(from: .lobby)
                        session.prepareCharacterSelection(demoMode: false)
                    } label: {
                        Label("開始迴圈", systemImage: "bolt.fill")
                            .font((isCompactHeight ? Font.title3 : Font.title2).weight(.black))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, isCompactHeight ? 13 : 16)
                    }
                    .buttonStyle(NeonButtonStyle())

                    HStack(spacing: 12) {
                        Button {
                            session.openHistory()
                        } label: {
                            Label("戰績紀錄", systemImage: "chart.bar.xaxis")
                                .font(.headline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactHeight ? 11 : 13)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.white.opacity(0.88))
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.22)))

                        Button {
                            session.openSettings()
                        } label: {
                            Label("設定", systemImage: "gearshape.fill")
                                .font(.headline.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactHeight ? 11 : 13)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.white.opacity(0.88))
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.22)))
                    }
                }

                Text("移動、射擊、釋放專屬技能。淨化五道裂隙，擊敗逐關變強的 Boss。")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.62))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, isCompactHeight ? 2 : 4)
            }
            .frame(maxWidth: isCompactHeight ? 500 : 560)
            .padding(.horizontal, isCompactHeight ? 36 : 48)
            .padding(.vertical, isCompactHeight ? 12 : 36)
        }
    }
}

private struct EchoHero: View {
    var compact = false

    var body: some View {
        let cardWidth: CGFloat = compact ? 88 : 118
        let cardHeight: CGFloat = compact ? 134 : 178
        let offsetX: CGFloat = compact ? 24 : 34
        let offsetY: CGFloat = compact ? 7 : 10
        let ringSize: CGFloat = compact ? 236 : 330

        ZStack {
            ForEach(0..<5, id: \.self) { index in
                RoundedRectangle(cornerRadius: compact ? 16 : 22)
                    .stroke(index == 4 ? Color.white : Color.cyan.opacity(0.12 + Double(index) * 0.1), lineWidth: index == 4 ? 3.5 : 2)
                    .frame(width: cardWidth, height: cardHeight)
                    .offset(x: CGFloat(index - 2) * offsetX, y: CGFloat(2 - index) * offsetY)
                    .shadow(color: index == 4 ? .white.opacity(0.8) : .cyan, radius: compact ? 14 : 18)
            }
            Circle()
                .trim(from: 0.08, to: 0.86)
                .stroke(Color.purple.opacity(0.65), style: StrokeStyle(lineWidth: compact ? 2.5 : 3, dash: [12, 10]))
                .frame(width: ringSize, height: ringSize)
                .rotationEffect(.degrees(-30))
        }
        .accessibilityHidden(true)
    }
}

private struct SettingsView: View {
    let session: GameSession
    let authService: AuthService
    @Binding var isGuest: Bool
    @AppStorage(BackgroundMusicPlayer.preferenceKey) private var isBackgroundMusicEnabled = true
    @Environment(LanguageManager.self) private var languageManager
    @State private var didReplayTutorial = false
    private let settingsTip = SettingsTip()

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
        VStack(spacing: 16) {
            HStack {
                Button {
                    session.returnToLobby()
                } label: {
                    Label("返回", systemImage: "chevron.left")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.cyan)

                Spacer()

                Text("控制與音效設定")
                    .font(.largeTitle.weight(.black))

                Spacer()

                Color.clear.frame(width: 70, height: 1)
            }

            Text("選擇你在戰鬥中控制角色移動的方式")
                .foregroundStyle(.white.opacity(0.6))

            TipView(settingsTip, arrowEdge: .bottom)

            HStack(spacing: 22) {
                ForEach(ControlScheme.allCases) { scheme in
                    ControlSchemeCard(
                        scheme: scheme,
                        isSelected: session.controlScheme == scheme
                    ) {
                        session.controlScheme = scheme
                    }
                }
            }

            Text(session.controlScheme == .keyboard
                 ? "請連接硬體鍵盤。方向鍵移動，空白鍵施放專屬技能。".localized
                 : "左下角圓形搖桿負責移動；連接鍵盤後按空白鍵施放技能。".localized)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.cyan.opacity(0.75))

            Divider().overlay(.white.opacity(0.15))

            HStack(spacing: 14) {
                Image(systemName: "globe")
                    .font(.title2)
                    .foregroundStyle(.cyan)
                    .frame(width: 34)

                VStack(alignment: .leading, spacing: 3) {
                    Text("語言")
                        .font(.headline.weight(.black))
                    Text("選擇介面語言")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer(minLength: 24)

                Picker("語言", selection: Binding(
                    get: { languageManager.selectedLanguage },
                    set: { languageManager.setLanguage($0) }
                )) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName)
                            .tag(language)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 430)
                .accessibilityLabel("選擇介面語言".localized)
            }

            Divider().overlay(.white.opacity(0.15))

            HStack(spacing: 14) {
                Image(systemName: isBackgroundMusicEnabled ? "speaker.wave.3.fill" : "speaker.slash.fill")
                    .font(.title2)
                    .foregroundStyle(.cyan)
                    .frame(width: 34)

                VStack(alignment: .leading, spacing: 3) {
                    Text("背景音樂")
                        .font(.headline.weight(.black))
                    Text("循環播放遊戲背景音樂")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Toggle("背景音樂", isOn: $isBackgroundMusicEnabled)
                    .labelsHidden()
                    .tint(.cyan)
                    .onChange(of: isBackgroundMusicEnabled) { _, isEnabled in
                        BackgroundMusicPlayer.shared.setPlaybackEnabled(isEnabled)
                    }
            }
            .padding(.horizontal, 4)

            Divider().overlay(.white.opacity(0.15))

            #if DEBUG
            HStack(spacing: 14) {
                Image(systemName: "questionmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.cyan)
                    .frame(width: 34)

                VStack(alignment: .leading, spacing: 3) {
                    Text("操作教學")
                        .font(.headline.weight(.black))
                    Text("讓大廳、選角與戰鬥提示重新顯示")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Button {
                    GameTips.requestReplayOnNextLaunch()
                    didReplayTutorial = true
                } label: {
                    Label("重播教學", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)
                .foregroundStyle(.black)
            }
            .alert("操作教學將在下次啟動時重設", isPresented: $didReplayTutorial) {
                Button("好", role: .cancel) {}
            } message: {
                Text("請從 Xcode 停止並重新執行 App；下次啟動時會再次展示所有 TipKit 提示。")
            }

            Divider().overlay(.white.opacity(0.15))
            #endif

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(authService.isAuthenticated ? "Firebase 帳號".localized : "訪客模式".localized)
                        .font(.headline.weight(.black))
                    Text(authService.email ?? "戰績僅保存在本機".localized)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                Button(role: .destructive) {
                    session.returnToLobby()
                    if authService.isAuthenticated {
                        authService.signOut()
                    } else {
                        isGuest = false
                    }
                } label: {
                    Label(authService.isAuthenticated ? "登出".localized : "離開訪客模式".localized, systemImage: "rectangle.portrait.and.arrow.right")
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: 760)
        .padding(.horizontal, 40)
        .padding(.vertical, 20)
        }
    }
}

private struct ControlSchemeCard: View {
    let scheme: ControlScheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 14) {
                Image(systemName: scheme.symbol)
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundStyle(isSelected ? .cyan : .white.opacity(0.65))
                Text(scheme.title)
                    .font(.title3.weight(.black))
                Text(scheme.detail)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .frame(height: 42)
                Label(isSelected ? "已選擇".localized : "選擇".localized, systemImage: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.caption.weight(.black))
                    .foregroundStyle(isSelected ? .cyan : .white.opacity(0.5))
            }
            .frame(width: 250, height: 188)
            .background(.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(isSelected ? .cyan : .white.opacity(0.15), lineWidth: isSelected ? 3 : 1)
            )
            .shadow(color: isSelected ? .cyan.opacity(0.35) : .clear, radius: 16)
        }
        .buttonStyle(.plain)
    }
}

private struct CharacterSelectionView: View {
    let session: GameSession
    let tutorialProgress: TutorialProgress
    @State private var selection: PlayableCharacter
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var isCompactHeight: Bool {
        verticalSizeClass == .compact
    }

    init(session: GameSession, tutorialProgress: TutorialProgress) {
        self.session = session
        self.tutorialProgress = tutorialProgress
        _selection = State(initialValue: session.selectedCharacter)
    }

    var body: some View {
        ZStack {
            BundleBackground(resource: "CharacterSelectionBackground", alignment: .leading)
                .overlay(
                    LinearGradient(
                        colors: [.black.opacity(0.18), .black.opacity(0.68)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .ignoresSafeArea()

            VStack(spacing: isCompactHeight ? 5 : 10) {
                HStack {
                    Button {
                        session.returnToLobby()
                    } label: {
                        Label("返回", systemImage: "chevron.left")
                            .font(.headline.weight(.bold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.cyan)

                    Spacer()
                }

                HStack(alignment: .top, spacing: isCompactHeight ? 14 : 22) {
                    VStack(spacing: 6) {
                        if tutorialProgress.step == .characterSelection {
                            TipView(tutorialProgress.characterSelectionTip, arrowEdge: .bottom)
                        }
                        if tutorialProgress.step == .confirmCharacter {
                            TipView(tutorialProgress.confirmCharacterTip, arrowEdge: .bottom)
                        }
                        CharacterRosterSelector(selection: selection) { character in
                            tutorialProgress.characterSelectionTip.invalidate(reason: .actionPerformed)
                            tutorialProgress.advance(from: .characterSelection)
                            selection = character
                        }
                    }
                    .frame(maxWidth: isCompactHeight ? 390 : 460)

                    SelectedCharacterPanel(
                        character: selection,
                        isCompactHeight: isCompactHeight,
                        tutorialProgress: tutorialProgress
                    ) {
                        session.confirmCharacterSelection(selection)
                    }
                    .frame(maxWidth: isCompactHeight ? 450 : 540)
                }
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: 1040)
            .padding(.horizontal, isCompactHeight ? 24 : 34)
            .padding(.vertical, isCompactHeight ? 6 : 12)
        }
    }
}

private struct CharacterRosterSelector: View {
    let selection: PlayableCharacter
    let onSelect: (PlayableCharacter) -> Void

    var body: some View {
        VStack(spacing: 7) {
            ZStack {
                Image("CharacterRoster")
                    .resizable()
                    .scaledToFit()
                    .accessibilityHidden(true)

                HStack(spacing: 0) {
                    ForEach(PlayableCharacter.allCases) { character in
                        Button {
                            onSelect(character)
                        } label: {
                            Color.clear
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("選擇\(character.chineseName)")
                        .accessibilityValue(selection == character ? "已選擇".localized : "未選擇".localized)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))

            HStack(spacing: 5) {
                ForEach(PlayableCharacter.allCases) { character in
                    Button {
                        onSelect(character)
                    } label: {
                        VStack(spacing: 2) {
                            Text(character.chineseName)
                                .font(.caption.weight(.black))
                            Text(character.englishName)
                                .font(.system(size: 9, weight: .bold))
                                .minimumScaleFactor(0.7)
                                .lineLimit(1)
                        }
                        .foregroundStyle(selection == character ? .black : character.color)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            selection == character ? character.color : .black.opacity(0.62),
                            in: RoundedRectangle(cornerRadius: 9)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct SelectedCharacterPanel: View {
    let character: PlayableCharacter
    let isCompactHeight: Bool
    let tutorialProgress: TutorialProgress
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: isCompactHeight ? 7 : 11) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(character.englishName)
                        .font(.caption2.weight(.black))
                        .tracking(1.4)
                        .foregroundStyle(character.color)
                    Text(character.chineseName)
                        .font((isCompactHeight ? Font.title2 : Font.title).weight(.black))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(character.role)
                        .font(.subheadline.weight(.bold))
                    Text("操作難度 \(character.difficulty) / 5")
                        .font(.caption)
                        .foregroundStyle(character.color)
                }
            }

            HStack(spacing: 7) {
                CharacterStatTile(title: "生命值", value: "\(character.maxHealth)", symbol: "heart.fill")
                CharacterStatTile(title: "攻擊", value: "\(Int(character.attackDamage))", symbol: "bolt.fill")
                CharacterStatTile(title: "速度", value: "\(Int(character.movementSpeed))", symbol: "figure.run")
                CharacterStatTile(title: "間隔", value: "\(character.attackInterval.formatted()) 秒", symbol: "timer")
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(character.skillEnglishName)
                            .font(.caption2.weight(.black))
                            .tracking(1)
                            .foregroundStyle(character.color)
                        Text(character.skillName)
                            .font(.headline.weight(.black))
                    }

                    Spacer()

                    Label("\(Int(character.skillCooldown)) 秒", systemImage: "clock.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(character.color)
                }

                ScrollView {
                    Text(character.skillDescription)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.78))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(height: isCompactHeight ? 76 : 110)
            }
            .padding(11)
            .background(character.color.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))

            Button {
                tutorialProgress.confirmCharacterTip.invalidate(reason: .actionPerformed)
                tutorialProgress.advance(from: .confirmCharacter)
                onConfirm()
            } label: {
                Text("以 \(character.chineseName) 進入迴圈")
                    .font(.headline.weight(.black))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, isCompactHeight ? 10 : 12)
            }
            .buttonStyle(NeonButtonStyle())

        }
        .padding(isCompactHeight ? 12 : 16)
        .background(.black.opacity(0.68), in: RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(character.color.opacity(0.45), lineWidth: 1)
        )
    }
}

private struct CharacterDetailView: View {
    let character: PlayableCharacter
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color(red: 8 / 255, green: 11 / 255, blue: 24 / 255)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top, spacing: 18) {
                        Image("CharacterRoster")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 180, height: 170, alignment: Alignment(
                                horizontal: character.rosterAlignment.x < 0.5 ? .leading : character.rosterAlignment.x > 0.5 ? .trailing : .center,
                                vertical: .center
                            ))
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18)
                                    .stroke(character.color.opacity(0.7), lineWidth: 2)
                            )
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 7) {
                            Text(character.englishName)
                                .font(.caption.weight(.black))
                                .tracking(2)
                                .foregroundStyle(character.color)

                            Text(character.chineseName)
                                .font(.largeTitle.weight(.black))

                            Text(character.role)
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.7))

                            Text("操作難度 \(character.difficulty) / 5")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(character.color)
                        }

                        Spacer()

                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("關閉角色介紹")
                    }

                    HStack(spacing: 10) {
                        CharacterStatTile(title: "生命值", value: "\(character.maxHealth)", symbol: "heart.fill")
                        CharacterStatTile(title: "普通攻擊", value: "\(Int(character.attackDamage))", symbol: "bolt.fill")
                        CharacterStatTile(title: "移動速度", value: "\(Int(character.movementSpeed))", symbol: "figure.run")
                        CharacterStatTile(title: "攻擊間隔", value: "\(character.attackInterval.formatted()) 秒", symbol: "timer")
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(character.skillEnglishName)
                                    .font(.caption.weight(.black))
                                    .tracking(1.5)
                                    .foregroundStyle(character.color)
                                Text(character.skillName)
                                    .font(.title2.weight(.black))
                            }

                            Spacer()

                            Label("冷卻 \(Int(character.skillCooldown)) 秒", systemImage: "clock.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(character.color)
                        }

                        Text(character.skillDescription)
                            .foregroundStyle(.white.opacity(0.78))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .background(character.color.opacity(0.1), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(character.color.opacity(0.35)))

                    Text("每位角色只有一項專屬技能；掌握冷卻時間與角色定位，是突破迴圈的關鍵。")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(24)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct CharacterStatTile: View {
    let title: LocalizedStringKey
    let value: String
    let symbol: String

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: symbol)
                .foregroundStyle(.cyan)
            Text(value)
                .font(.headline.weight(.black))
            Text(title)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct CharacterChoiceCard: View {
    let character: PlayableCharacter
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image("\(character.rawValue.capitalized)_idle_0")
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(height: 82)
                    .padding(.vertical, 4)
                    .opacity(isSelected ? 1 : 0.65)
                    .accessibilityHidden(true)

                Text(character.chineseName)
                    .font(.headline.weight(.black))
                    .lineLimit(1)

                Text(character.englishName)
                    .font(.caption2.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(character.color)
                    .lineLimit(1)

                Text(character.role)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.58))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                HStack(spacing: 8) {
                    Label("\(character.maxHealth)", systemImage: "heart.fill")
                    Label("\(Int(character.attackDamage))", systemImage: "bolt.fill")
                }
                .font(.caption2.weight(.bold))

                Text(character.skillName)
                    .font(.caption2.weight(.black))
                    .foregroundStyle(character.color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.black.opacity(isSelected ? 0.78 : 0.62), in: RoundedRectangle(cornerRadius: 13))
            .overlay(
                RoundedRectangle(cornerRadius: 13)
                    .stroke(isSelected ? character.color : .white.opacity(0.14), lineWidth: isSelected ? 3 : 1)
            )
            .shadow(color: isSelected ? character.color.opacity(0.3) : .clear, radius: 8)
        }
        .buttonStyle(.plain)
    }
}

private struct BattleView: View {
    let session: GameSession
    let tutorialProgress: TutorialProgress

    var body: some View {
        ZStack {
            Color(red: 5 / 255, green: 8 / 255, blue: 20 / 255)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                BattleHUD(
                    health: session.health,
                    maxHealth: session.effectiveMaxHealth,
                    round: session.currentRound,
                    map: session.currentMap,
                    currentRoom: session.currentRoom,
                    clearedRooms: session.clearedRooms,
                    isRoomCleared: session.isRoomCleared,
                    elapsedTime: session.elapsedTime,
                    kills: session.kills,
                    enemiesRemaining: session.enemiesRemaining,
                    bossHealth: session.bossHealth,
                    bossMaxHealth: session.bossMaxHealth,
                    aiSource: session.bossDecision.source,
                    onPause: session.togglePause
                )
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.black.opacity(0.76))
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(.white.opacity(0.09))
                        .frame(height: 1)
                }

                if let scene = session.scene {
                    SpriteView(scene: scene, options: [.ignoresSiblingOrder])
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Spacer()
                }

                BattleTutorialStrip(tutorialProgress: tutorialProgress)

                BattleControls(
                    scene: session.scene,
                    character: session.selectedCharacter,
                    cooldownRemaining: session.skillCooldownRemaining,
                    bossName: session.currentMap.bossTitle,
                    aiLine: session.bossDecision.line,
                    tutorialProgress: tutorialProgress
                )
                .environment(\.controlScheme, session.controlScheme)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.black.opacity(0.76))
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(.white.opacity(0.09))
                        .frame(height: 1)
                }
            }

            if session.isPaused {
                PauseOverlay(session: session)
            }
        }
    }
}

private struct BattleTutorialStrip: View {
    let tutorialProgress: TutorialProgress

    var body: some View {
        VStack(spacing: 0) {
            if tutorialProgress.step == .movement {
                TipView(tutorialProgress.movementTip, arrowEdge: .bottom)
            }
            if tutorialProgress.step == .skill {
                TipView(tutorialProgress.skillTip, arrowEdge: .bottom)
            }
        }
        .frame(maxWidth: 620)
        .padding(.horizontal, 16)
    }
}

private struct ControlSchemeKey: EnvironmentKey {
    static let defaultValue = ControlScheme.touchJoystick
}

private extension EnvironmentValues {
    var controlScheme: ControlScheme {
        get { self[ControlSchemeKey.self] }
        set { self[ControlSchemeKey.self] = newValue }
    }
}

private struct BattleHUD: View {
    let health: Int
    let maxHealth: Int
    let round: Int
    let map: VaultMap
    let currentRoom: String
    let clearedRooms: Set<String>
    let isRoomCleared: Bool
    let elapsedTime: Int
    let kills: Int
    let enemiesRemaining: Int
    let bossHealth: Int
    let bossMaxHealth: Int
    let aiSource: AIDecisionSource
    let onPause: () -> Void

    private var accentColor: Color {
        let colors: [Color] = [.cyan, .pink, .orange, .purple, .red]
        return colors[min(max(round, 1), 5) - 1]
    }

    private var isLowHealth: Bool {
        health * 10 <= max(maxHealth, 1) * 3
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Image(systemName: "heart.fill")
                        .font(.caption2)
                        .foregroundStyle(isLowHealth ? .red : .cyan)
                    Text("生命同步率")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer(minLength: 4)
                    Text("\(health) / \(maxHealth)")
                        .font(.caption.monospacedDigit().weight(.bold))
                }
                ProgressView(value: Double(health), total: Double(max(maxHealth, 1)))
                    .tint(isLowHealth ? .red : .cyan)
            }
            .frame(minWidth: 135, idealWidth: 175, maxWidth: 200)

            Spacer(minLength: 6)

            VStack(spacing: 4) {
                HStack(spacing: 8) {
                    Text("關卡 \(round) / 5")
                        .font(.caption2.weight(.black))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(accentColor, in: Capsule())

                    Text("\(map.title) · \(map.roomName(for: currentRoom))")
                        .font(.subheadline.weight(.black))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                HStack(spacing: 10) {
                    if currentRoom == "B" {
                        HStack(spacing: 6) {
                            Text(map.bossTitle)
                                .font(.caption.weight(.black))
                                .foregroundStyle(.yellow)
                                .lineLimit(1)
                            ProgressView(value: Double(bossHealth), total: Double(max(bossMaxHealth, 1)))
                                .tint(.orange)
                                .frame(width: 90)
                            Text("HP \(bossHealth)")
                                .font(.caption.monospacedDigit().weight(.bold))
                                .foregroundStyle(.orange)
                        }
                    } else {
                        Text(isRoomCleared ? "已淨化 · 前往相鄰區域" : "消滅敵人開啟出口 · 剩餘 \(enemiesRemaining)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(isRoomCleared ? .mint : .cyan)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }

                    Text("殲滅 \(kills) · \(elapsedTime)s")
                        .font(.caption.monospacedDigit().weight(.medium))
                        .foregroundStyle(.white.opacity(0.68))
                        .lineLimit(1)
                }
            }
            .layoutPriority(1)

            Spacer(minLength: 6)

            HStack(spacing: 10) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(aiSource == .gemini ? Color.mint : Color.orange)
                        .frame(width: 7, height: 7)
                    Text(aiSource == .gemini ? "AI 已連線".localized : "AI 離線".localized)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(.white.opacity(0.06), in: Capsule())
                .accessibilityElement(children: .combine)
                .accessibilityLabel(aiSource == .gemini ? "AI 已連線".localized : "AI 離線模式".localized)

                BattleMinimap(
                    map: map,
                    currentRoom: currentRoom,
                    clearedRooms: clearedRooms,
                    accentColor: accentColor
                )

                Button(action: onPause) {
                    Image(systemName: "pause.fill")
                        .font(.headline)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.plain)
                .background(.white.opacity(0.1), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.22)))
                .accessibilityLabel("暫停")
            }
        }
    }
}

private struct BattleMinimap: View {
    let map: VaultMap
    let currentRoom: String
    let clearedRooms: Set<String>
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(Array(map.layout.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 3) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, character in
                        if character == "." {
                            Color.clear
                                .frame(width: 20, height: 14)
                        } else {
                            let key = String(character)
                            let isCurrent = key == currentRoom
                            let isCleared = key == "S" || clearedRooms.contains(key)
                            let isBoss = key == "B"

                            RoundedRectangle(cornerRadius: 4)
                                .fill(
                                    isCurrent
                                    ? accentColor.opacity(0.85)
                                    : (isCleared ? Color.mint.opacity(0.36) : Color.white.opacity(0.08))
                                )
                                .frame(width: 20, height: 14)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(
                                            isCurrent
                                            ? Color.white
                                            : (isBoss ? Color.yellow : Color.white.opacity(0.35)),
                                            lineWidth: isCurrent ? 1.8 : 1
                                        )
                                )
                                .overlay {
                                    Text(key)
                                        .font(.system(size: 9, weight: .black, design: .rounded))
                                        .foregroundStyle(isBoss && !isCurrent ? .yellow : .white)
                                        .shadow(color: .black.opacity(0.8), radius: 1)
                                }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(.white.opacity(0.14)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("房間小地圖，目前位於 \(map.roomName(for: currentRoom))")
    }
}

private struct BattleDialogueBar: View {
    let bossName: String
    let aiLine: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "waveform.and.mic")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.purple)
            Text(bossName)
                .font(.caption2.weight(.black))
                .foregroundStyle(.purple.opacity(0.95))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.purple.opacity(0.18), in: Capsule())
            Text(aiLine)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.black.opacity(0.82), in: Capsule())
        .overlay(Capsule().stroke(.purple.opacity(0.45), lineWidth: 1))
    }
}

private struct BattleControls: View {
    let scene: GameScene?
    let character: PlayableCharacter
    let cooldownRemaining: TimeInterval
    let bossName: String
    let aiLine: String
    let tutorialProgress: TutorialProgress
    @Environment(\.controlScheme) private var controlScheme

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            if controlScheme == .touchJoystick {
                VirtualJoystick { vector in
                    if vector != .zero {
                        tutorialProgress.movementTip.invalidate(reason: .actionPerformed)
                        tutorialProgress.advance(from: .movement)
                    }
                    scene?.setMovement(vector)
                }
                // 搖桿模式仍監聽硬體鍵盤空白鍵。
                .background(SpaceSkillCapture(scene: scene))
            } else {
                KeyboardMovementCapture(scene: scene) {
                    tutorialProgress.movementTip.invalidate(reason: .actionPerformed)
                    tutorialProgress.advance(from: .movement)
                }
            }

            Spacer(minLength: 4)

            BattleDialogueBar(
                bossName: bossName,
                aiLine: aiLine
            )

            Spacer(minLength: 4)

            SkillCooldownPanel(
                character: character,
                cooldownRemaining: cooldownRemaining
            )
            .onChange(of: cooldownRemaining) { oldValue, newValue in
                if oldValue <= 0.01, newValue > 0.01 {
                    tutorialProgress.skillTip.invalidate(reason: .actionPerformed)
                    tutorialProgress.advance(from: .skill)
                }
            }
        }
    }
}

/// 純資訊面板，不再顯示或提供可點擊的技能圖標。
private struct SkillCooldownPanel: View {
    let character: PlayableCharacter
    let cooldownRemaining: TimeInterval

    private var isReady: Bool {
        cooldownRemaining <= 0.01
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(character.skillName)
                .font(.caption.weight(.black))
                .foregroundStyle(character.color)

            Text(isReady ? "READY" : "CD \(cooldownRemaining, format: .number.precision(.fractionLength(1)))s")
                .font(.headline.monospacedDigit().weight(.black))
                .foregroundStyle(isReady ? .cyan : .white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(.black.opacity(0.76), in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isReady ? Color.cyan : Color.blue.opacity(0.45), lineWidth: 2)
        )
        .shadow(color: isReady ? .cyan.opacity(0.45) : .clear, radius: 10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(character.skillName)，\(isReady ? "已就緒" : "冷卻中")")
    }
}

private struct SpaceSkillCapture: View {
    let scene: GameScene?
    @FocusState private var hasKeyboardFocus: Bool

    var body: some View {
        Color.clear
            .frame(width: 1, height: 1)
            .focusable()
            .focused($hasKeyboardFocus)
            .onAppear { hasKeyboardFocus = true }
            .onKeyPress(keys: [.space], phases: .down) { _ in
                scene?.useCharacterSkill()
                return .handled
            }
            .accessibilityHidden(true)
    }
}

private struct KeyboardMovementCapture: View {
    let scene: GameScene?
    let onInteraction: () -> Void
    @State private var pressedKeys: Set<KeyEquivalent> = []
    @FocusState private var hasKeyboardFocus: Bool

    private let movementKeys: Set<KeyEquivalent> = [
        .upArrow, .downArrow, .leftArrow, .rightArrow
    ]

    private var handledKeys: Set<KeyEquivalent> {
        movementKeys.union([.space])
    }

    var body: some View {
        Color.clear
            .frame(width: 116, height: 80)
            .contentShape(Rectangle())
            .focusable()
            .focused($hasKeyboardFocus)
            .onAppear { hasKeyboardFocus = true }
            .onDisappear { scene?.setMovement(.zero) }
            .onKeyPress(keys: handledKeys, phases: .all) { press in
                onInteraction()
                if press.key == .space {
                    if press.phase == .down {
                        scene?.useCharacterSkill()
                    }
                    return .handled
                }

                if press.phase == .up {
                    pressedKeys.remove(press.key)
                } else {
                    pressedKeys.insert(press.key)
                }
                updateMovement()
                return .handled
            }
            .accessibilityHidden(true)
    }

    private func updateMovement() {
        let horizontal = (pressedKeys.contains(.rightArrow) ? 1.0 : 0.0)
            - (pressedKeys.contains(.leftArrow) ? 1.0 : 0.0)
        let vertical = (pressedKeys.contains(.upArrow) ? 1.0 : 0.0)
            - (pressedKeys.contains(.downArrow) ? 1.0 : 0.0)
        scene?.setMovement(CGVector(dx: horizontal, dy: vertical))
    }
}

private struct VirtualJoystick: View {
    let onChange: (CGVector) -> Void
    @State private var knobOffset = CGSize.zero

    var body: some View {
        ZStack {
            Circle()
                .fill(.black.opacity(0.45))
                .overlay(Circle().stroke(.cyan.opacity(0.32), lineWidth: 2))
            Circle()
                .fill(.white.opacity(0.88))
                .frame(width: 48, height: 48)
                .shadow(color: .cyan, radius: 10)
                .offset(knobOffset)
        }
        .frame(width: 116, height: 116)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let vector = CGSize(width: value.translation.width, height: value.translation.height)
                    let length = hypot(vector.width, vector.height)
                    let limit: CGFloat = 34
                    let scale = length > limit ? limit / length : 1
                    knobOffset = CGSize(width: vector.width * scale, height: vector.height * scale)
                    onChange(CGVector(dx: knobOffset.width / limit, dy: -knobOffset.height / limit))
                }
                .onEnded { _ in
                    knobOffset = .zero
                    onChange(.zero)
                }
        )
        .accessibilityLabel("移動搖桿")
    }
}

private struct AbilityButton: View {
    let title: LocalizedStringKey
    let symbol: String
    let color: Color
    var large = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(large ? .title : .title2)
                Text(title)
                    .font(.caption.weight(.black))
            }
            .foregroundStyle(color)
            .frame(width: large ? 104 : 82, height: large ? 104 : 82)
            .background(.black.opacity(0.58), in: Circle())
            .overlay(Circle().stroke(color.opacity(0.7), lineWidth: 2))
            .shadow(color: color.opacity(0.55), radius: 12)
        }
        .buttonStyle(.plain)
    }
}

private struct PauseOverlay: View {
    let session: GameSession

    var body: some View {
        VStack(spacing: 18) {
            Text("時間已凍結")
                .font(.largeTitle.weight(.black))
            Button("繼續戰鬥") {
                session.togglePause()
            }
            .buttonStyle(NeonButtonStyle())
            Button("放棄本輪") {
                session.returnToLobby()
            }
            .foregroundStyle(.white.opacity(0.7))
        }
        .padding(42)
        .background(.black.opacity(0.88), in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(.purple.opacity(0.7), lineWidth: 2))
    }
}

private struct UpgradeView: View {
    let session: GameSession

    var body: some View {
        VStack(spacing: 22) {
            VStack(spacing: 6) {
                Text("第 \(session.currentRound) 關已淨化")
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .foregroundStyle(.cyan)
                    .shadow(color: .cyan.opacity(0.65), radius: 16)
                Text("選擇一項強化，準備迎戰下一道裂隙")
                    .foregroundStyle(.white.opacity(0.65))
            }

            HStack(spacing: 18) {
                ForEach(session.upgradeChoices) { upgrade in
                    UpgradeCard(kind: upgrade) {
                        session.chooseUpgrade(upgrade)
                    }
                }
            }

            HStack(spacing: 20) {
                Label("敵人與 Boss 將更加危險", systemImage: "exclamationmark.triangle.fill")
                Label("下一輪 \(session.currentRound + 1) / 5", systemImage: "arrow.triangle.2.circlepath")
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(.white.opacity(0.55))
        }
        .padding(36)
    }
}

private struct UpgradeCard: View {
    let kind: UpgradeKind
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 14) {
                Image(systemName: kind.symbol)
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(.cyan)
                    .frame(height: 48)
                Text(kind.title)
                    .font(.title3.weight(.black))
                Text(kind.detail)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.65))
                Text("選擇")
                    .font(.caption.weight(.black))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 9)
                    .background(.cyan, in: Capsule())
            }
            .frame(width: 210, height: 230)
            .background(.black.opacity(0.62), in: RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(.cyan.opacity(0.45), lineWidth: 2)
            )
            .shadow(color: .cyan.opacity(0.22), radius: 18)
        }
        .buttonStyle(.plain)
    }
}

private struct ResultView: View {
    let session: GameSession
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        GeometryReader { geometry in
            let compactHeight = geometry.size.height < 650

            VStack(spacing: compactHeight ? 8 : 14) {
                Text(session.didWin ? "迴圈突破".localized : "時間線崩壞".localized)
                    .font(.system(size: compactHeight ? 38 : 48, weight: .black, design: .rounded))
                    .foregroundStyle(session.didWin ? .cyan : .red)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(session.statusMessage)
                    .font(compactHeight ? .body : .title3)
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                HStack(spacing: compactHeight ? 18 : 30) {
                    ResultStat(label: "分數", value: "\(session.score)")
                    ResultStat(label: "擊殺", value: "\(session.kills)")
                    ResultStat(label: "戰鬥時間", value: "\(session.elapsedTime)s")
                }
                .padding(.vertical, compactHeight ? 6 : 12)

                DamageContributionChart(
                    playerDamage: session.roundDamage,
                    echoDamage: [:],
                    reachedRound: session.currentRound
                )
                .frame(maxWidth: 620)
                .frame(height: compactHeight ? 130 : 170)

                HStack(spacing: 28) {
                    Button {
                        session.prepareCharacterSelection(demoMode: session.isDemoMode)
                    } label: {
                        Text("再次進入")
                            .font(.headline)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(NeonButtonStyle())

                    Button("返回大廳") {
                        session.returnToLobby()
                    }
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.7))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 44)
            .padding(.vertical, compactHeight ? 12 : 24)
        }
        .task {
            try? SaveStore.saveCompletedRun(session: session, context: modelContext)
        }
    }
}

private struct DamagePoint: Identifiable {
    let id = UUID()
    let round: Int
    let source: String
    let damage: Double
}

private struct DamageContributionChart: View {
    let points: [DamagePoint]

    init(playerDamage: [Int: CGFloat], echoDamage: [Int: CGFloat], reachedRound: Int) {
        var prepared: [DamagePoint] = []
        for round in 1...max(reachedRound, 1) {
            prepared.append(DamagePoint(round: round, source: "真人", damage: Double(playerDamage[round, default: 0])))
        }
        points = prepared
    }

    var body: some View {
        Chart(points) { point in
            BarMark(
                x: .value("輪次", "R\(point.round)"),
                y: .value("有效傷害", point.damage)
            )
            .foregroundStyle(by: .value("來源", point.source))
            .position(by: .value("來源", point.source))
        }
        .chartForegroundStyleScale([
            "真人": Color.cyan
        ])
        .chartLegend(position: .top, alignment: .trailing)
        .accessibilityLabel("每關玩家有效傷害比較")
    }
}

private struct ResultStat: View {
    let label: LocalizedStringKey
    let value: String

    var body: some View {
        VStack(spacing: 5) {
            Text(value)
                .font(.title.monospacedDigit().weight(.black))
            Text(label)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.55))
        }
        .frame(minWidth: 100)
    }
}

private struct NeonButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Color(red: 8 / 255, green: 11 / 255, blue: 24 / 255))
            .background(.cyan, in: RoundedRectangle(cornerRadius: 14))
            .shadow(color: .cyan.opacity(configuration.isPressed ? 0.35 : 0.8), radius: configuration.isPressed ? 6 : 16)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

#Preview {
    ContentView()
}
