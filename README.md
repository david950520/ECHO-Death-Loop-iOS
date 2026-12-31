<a id="top"></a>

<div align="center">

# ⏳ ECHO: Death Loop｜ECHO：死亡迴圈

**A Landscape Sci-Fi Top-Down Action Roguelike built with SwiftUI, SpriteKit & Firebase AI Logic**  
**結合 SwiftUI、SpriteKit 與 Firebase AI Logic 打造的橫向科幻動作 Roguelike 遊戲**

<p>
  <a href="#english">🇺🇸 English</a> &nbsp;|&nbsp; <a href="#zh-hant">🇹🇼 繁體中文</a>
</p>

![Platform](https://img.shields.io/badge/Platform-iOS%2017.0%2B-000000?style=for-the-badge&logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-5.0%2B-F05138?style=for-the-badge&logo=swift&logoColor=white)
![Framework](https://img.shields.io/badge/UI%20%26%20Engine-SwiftUI%20%2B%20SpriteKit-0A84FF?style=for-the-badge)
![Firebase](https://img.shields.io/badge/Backend-Firebase%20Auth%20%26%20App%20Check-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![AI](https://img.shields.io/badge/AI-Gemini%20via%20Firebase%20AI%20Logic-8E75B2?style=for-the-badge&logo=googlegemini&logoColor=white)
![SwiftData](https://img.shields.io/badge/Storage-SwiftData-34C759?style=for-the-badge)
![Localization](https://img.shields.io/badge/Languages-EN%20%7C%20%E7%B9%81%E4%B8%AD%20%7C%20%E6%97%A5%E6%9C%AC%E8%AA%9E-AF52DE?style=for-the-badge)

</div>

---

<a id="english"></a>

## 🇺🇸 English

> **[⬇️ Switch to 繁體中文版](#zh-hant)**

### 📖 Overview

**ECHO: Death Loop** (`ECHO：死亡迴圈`) is a landscape-oriented sci-fi 2D action game developed for iOS (`iOS 17.0+`). Players choose one of **5 distinct heroes**, traverse **5 interconnected dungeon stages**, clear combat rooms with auto-firing and signature active skills, collect post-stage upgrades, and defeat escalating Bosses whose tactics adapt dynamically via **Gemini AI**.

---

### ✨ Key Features

| Category | Implementation Highlights |
| :--- | :--- |
| 🤖 **Adaptive Boss AI** | Integrates **Firebase AI Logic** (`gemini-3.5-flash-lite`) to analyze player survival time, preferred zones, and previous tactics, returning validated JSON decisions with a **2.5s timeout** and automatic **offline rule-based fallback**. |
| 🔐 **Authentication & Guest Mode** | Powered by **Firebase Authentication** (`AuthService`) with async/await Email sign-in, registration, localized error mapping, and a non-blocking **Guest Mode** for instant play. |
| 💾 **SwiftData Persistence** | Stores `PlayerProfile`, `GameRun`, and `RoundRecord` locally with atomic end-of-run writes (`SaveStore`) and live `@Query` loading in the Battle History view. |
| 💡 **Progressive TipKit Onboarding** | Step-by-step contextual `TipView` guidance across Lobby → Character Selection → Confirmation → Movement → Skill usage, plus a Debug tutorial replay option in Settings. |
| 📊 **Swift Charts Analytics** | Interactive `BarMark` charts in both **ResultView** and **HistoryView** visualizing per-round effective damage across each run. |
| 🌍 **Real-Time Localization** | Instant in-app switching across **Traditional Chinese (`zh-Hant`)**, **Japanese (`ja`)**, and **English (`en`)** via `LanguageManager` and `Localizable.xcstrings`. |
| 🎮 **Dual Control Schemes** | Built specifically for **Landscape** (`iPhone` & `iPad`), supporting both on-screen **Virtual Joystick** touch controls and **Keyboard** (`WASD` / Arrow Keys + `Space` for Skill). |
| 🎨 **SpriteKit Combat & Atlases** | Custom 2D combat engine with room-to-room traversal, enemy attack telegraphs, background BGM (`AVFAudio`), and 7 animation states across 5 hero sprite atlases. |

---

### 🦸 Playable Characters

| Hero | Role | HP | DMG | Interval | Speed | Signature Skill | Cooldown |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- | :---: |
| ⚡ **DAYBREAK** | High Mobility · Sustained DPS | `100` | `15` | `0.30s` | `280` | **Time Rewind** — Rewind 3s position & lost HP, 0.8s invulnerability, AoE blast (`60` DMG) | `12s` |
| 🛡️ **PRISM** | Tank · Defense | `180` | `12` | `0.40s` | `180` | **Absolute Domain** — Deploy a `200` HP barrier (5s) blocking projectiles, shatter blast (`50` DMG) | `15s` |
| 🌀 **GRAVITY** | Crowd Control · AoE Pull | `85` | `22` | `0.50s` | `210` | **Singularity** — Spawn a black hole (4s) pulling minions, `15/s` DoT + `70` implosion DMG | `14s` |
| 🌿 **SPROUT** | Healer · Sustain | `110` | `10` | `0.25s` | `240` | **Life Bloom** — Healing drone zone (6s) restoring `8 HP/s` + `+20%` attack speed | `18s` |
| 🔥 **NULL** | Burst DPS · Clear | `150` | `35` | `0.65s` | `190` | **Final Judgment** — Sacrifice `15` HP, charge 1.2s (`-60%` DMG taken), deal `180` AoE & execute minions `<30%` HP | `20s` |

---

### 🗺️ 5-Stage Dungeon Progression

```mermaid
flowchart LR
    S1["❄️ Stage 1<br/>Frostfang Cavern<br/>(Linear Corridor)"] --> S2["🦋 Stage 2<br/>Phosphor Garden<br/>(Dual-Wing Fork)"]
    S2 --> S3["🔥 Stage 3<br/>Molten Foundry<br/>(Loop Conveyor)"]
    S3 --> S4["🌌 Stage 4<br/>Abyssal Observatory<br/>(Twin Star Bridges)"]
    S4 --> S5["⏳ Stage 5<br/>Chrono Throne<br/>(Clockwork Outer Ring)"]
```

Between cleared stages, players choose from **3 tactical upgrades**:
- ⚡ **Overcharged Bolt** (`+25%` Projectile Damage)
- ⏱️ **Time Acceleration** (`-15%` Fire Interval)
- ❤️ **Vitality Expansion** (`+25` Max HP)

---

### 🛠️ Tech Stack & Architecture

- **UI & State Management**: `SwiftUI`, `Observation` (`@Observable`, `.environment(...)`)
- **2D Game Engine & Audio**: `SpriteKit`, `AVFAudio`
- **Persistence & Visualization**: `SwiftData`, `Swift Charts`
- **Guided Onboarding**: `TipKit`
- **Third-Party Dependencies (SPM)**: `firebase-ios-sdk` (`FirebaseCore`, `FirebaseAuth`, `FirebaseAILogic`, `FirebaseAppCheck`)

```text
ECHO：死亡迴圈/
├── ECHO：死亡迴圈.xcodeproj/
├── ECHO------Info.plist
└── ECHO：死亡迴圈/
    ├── MyApp.swift                  # App entry, Firebase, TipKit & SwiftData container setup
    ├── ContentView.swift            # Login, Lobby, Settings, Character Select, HUD, Upgrades & Result UI
    ├── GameCore.swift               # @Observable GameSession, AppRoute & core balance constants
    ├── GameScene.swift              # SpriteKit 2D combat loop, room transitions & skill execution
    ├── CharacterSystem.swift        # 5 playable heroes, stats & skill definitions
    ├── VaultMap.swift               # 5-stage grid topology & room exit definitions
    ├── RiftEncounter.swift          # Minions, Bosses & telegraphed AoE attack patterns
    ├── BossAIService.swift          # Firebase AI Logic (Gemini) + JSON validation & offline fallback
    ├── AuthService.swift            # Firebase Auth wrapper & localized error mapping
    ├── Persistence.swift            # SwiftData @Model definitions & atomic SaveStore
    ├── HistoryView.swift            # Battle history list & Swift Charts damage visualization
    ├── GameTips.swift               # TipKit progressive tutorial tips & state machine
    ├── LanguageManager.swift        # Dynamic zh-Hant / ja / en localization manager
    ├── EchoActor.swift              # Sprite atlas loader & animation state controller
    ├── EchoDemoView.swift           # 5-hero 7-animation showcase scene
    ├── TimeLoop.swift               # GameClock & 20Hz EchoRecorder telemetry
    ├── BackgroundMusicPlayer.swift  # Looping BGM player (AVAudioPlayer)
    ├── Localizable.xcstrings        # String Catalog (zh-Hant, ja, en)
    └── *.atlas / *.png / *.mp3      # Sprite atlases, backgrounds & audio assets
```

---

### 🚀 Getting Started

1. **Requirements**: `Xcode 16+`, `iOS 17.0+` Simulator or Device (Landscape orientation).
2. **Clone the repository**:
   ```bash
   git clone https://github.com/david950520/ECHO-Death-Loop-iOS.git
   cd "ECHO-Death-Loop-iOS"
   ```
3. **Firebase Configuration**:
   - Configured via `ECHO：死亡迴圈/GoogleService-Info.plist` (you may replace it with your own Firebase project config with **Authentication** and **Firebase AI Logic** enabled).
   - *(Even without network connectivity, Guest Mode and the offline Boss AI fallback allow full gameplay.)*
4. **Open & Run**:
   - Open `ECHO：死亡迴圈.xcodeproj` in Xcode, wait for Swift Package Manager (`firebase-ios-sdk`) to resolve, select an iPhone/iPad simulator, and press **⌘R**.

<div align="right">
  <a href="#top">⬆️ Back to Top</a>
</div>

---

<a id="zh-hant"></a>

## 🇹🇼 繁體中文

> **[⬆️ Switch to English Version](#english)**

### 📖 專案簡介

**《ECHO：死亡迴圈》** 是一款專為 iOS（`iOS 17.0+`）打造的**橫向科幻 2D 動作 Roguelike 遊戲**。玩家將從 **5 位定位截然不同的角色** 中擇一進入時間裂縫，依序挑戰 **5 個拓樸結構各異的區域**，透過走位、自動射擊與專屬主動技能清除房間威脅、選擇關卡強化，並擊敗會透過 **Gemini AI** 動態調整戰術的歷代 Boss。

---

### ✨ 核心功能亮點

| 功能模組 | 實作細節 |
| :--- | :--- |
| 🤖 **AI 動態戰術（Gemini）** | 透過 **Firebase AI Logic** 串接 `gemini-3.5-flash-lite`，依據玩家生存時間、停留區域與上一輪戰術回傳白名單 JSON 決策；內建 **2.5 秒逾時保護**與**本機離線保底規則**。 |
| 🔐 **帳號登入與訪客模式** | 整合 **Firebase Authentication**（`AuthService`），支援 Email 註冊／登入、Async/Await 非同步流程、在地化錯誤提示與免登入訪客試玩。 |
| 💾 **SwiftData 本機存檔** | 定義 `PlayerProfile`、`GameRun` 與 `RoundRecord` 三組 `@Model`，透過 `SaveStore` 在結算時原子寫入成績，並在戰績頁以 `@Query` 即時查詢。 |
| 💡 **TipKit 漸進式引導** | 依序涵蓋「大廳 ➔ 選角 ➔ 確認 ➔ 移動 ➔ 技能施放」的步驟式 `TipView` 教學，並於設定頁提供 Debug 重播教學機制。 |
| 📊 **Swift Charts 戰績視覺化** | 於結算畫面與歷史戰績頁使用 `BarMark` 繪製每一輪有效傷害長條圖，直觀比較各關卡輸出表現。 |
| 🌍 **三語系即時切換** | 透過 `LanguageManager` 搭配 String Catalog（`Localizable.xcstrings`），支援**繁體中文**、**日本語**、**English** 免重啟即時切換。 |
| 🎮 **雙操作模式支援** | 全程針對 **Landscape 橫向畫面**設計，同時支援螢幕**虛擬搖桿觸控**與外接**鍵盤操作**（`WASD` / 方向鍵移動、`Space` 施放技能）。 |
| 🎨 **SpriteKit 戰鬥與圖集動畫** | 自建 2D 戰鬥引擎，涵蓋房門解鎖探索、敵人範圍攻擊紅圈預警、循環 BGM（`AVFAudio`）與 5 位角色各 7 套精靈動畫圖集。 |

---

### 🦸 可選角色一覽

| 角色 | 戰鬥定位 | 生命值 | 基礎傷害 | 攻擊間隔 | 移動速度 | 專屬技能 | 冷卻 |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- | :---: |
| ⚡ **白晝 DAYBREAK** | 高機動・持續輸出 | `100` | `15` | `0.30s` | `280` | **時間回溯** — 回到 3 秒前位置並補回期間損失生命、無敵 0.8 秒且於原位引爆（`60` 傷害） | `12s` |
| 🛡️ **稜鏡 PRISM** | 坦克・防禦 | `180` | `12` | `0.40s` | `180` | **絕對領域** — 展開 `200` 耐久護罩（5 秒）攔截敵方彈幕，結束時釋放 `50` 傷害衝擊波 | `15s` |
| 🌀 **引潮 GRAVITY** | 範圍控制・聚怪 | `85` | `22` | `0.50s` | `210` | **奇點崩塌** — 生成黑洞（4 秒）吸引普通敵人，每秒 `15` 傷害並於結束時引爆 `70` 傷害 | `14s` |
| 🌿 **芽 SPROUT** | 治療・續航 | `110` | `10` | `0.25s` | `240` | **生命綻放** — 部署治療無人機區域（6 秒），每秒回復 `8` 生命值並提升 `20%` 攻速 | `18s` |
| 🔥 **逆相 NULL** | 爆發輸出・清場 | `150` | `35` | `0.65s` | `190` | **終焉審判** — 消耗 `15` 生命蓄力 1.2 秒（減傷 `60%`），造成 `180` 範圍傷害並處決低於 `30%` 血量小怪 | `20s` |

---

### 🗺️ 五層關卡與強化系統

```mermaid
flowchart LR
    S1["❄️ 第一關<br/>霜牙冰窟（直線長廊）"] --> S2["🦋 第二關<br/>燐光花園（雙翼岔路）"]
    S2 --> S3["🔥 第三關<br/>熔核工廠（環形輸送線）"]
    S3 --> S4["🌌 第四關<br/>深淵星臺（雙塔星橋）"]
    S4 --> S5["⏳ 第五關<br/>終時王座（時鐘外環）"]
```

每完成一層關卡後，玩家可從 **3 種強化模組** 中選擇一項累積戰力：
- ⚡ **過載光彈**（光彈傷害 `+25%`）
- ⏱️ **時間加速**（射擊間隔 `-15%`）
- ❤️ **生命擴容**（最大生命 `+25`）

---

### 🛠️ 技術架構與專案結構

- **介面與狀態管理**：`SwiftUI`、`Observation`（`@Observable`、`.environment(...)`）
- **2D 引擎與音效**：`SpriteKit`、`AVFAudio`
- **資料儲存與圖表**：`SwiftData`、`Swift Charts`
- **操作引導**：`TipKit`
- **SPM 第三方套件**：`firebase-ios-sdk`（`FirebaseCore`、`FirebaseAuth`、`FirebaseAILogic`、`FirebaseAppCheck`）

```text
ECHO：死亡迴圈/
├── ECHO：死亡迴圈.xcodeproj/
├── ECHO------Info.plist
└── ECHO：死亡迴圈/
    ├── MyApp.swift                  # App 進入點、Firebase、TipKit 與 SwiftData 容器設定
    ├── ContentView.swift            # 登入、大廳、設定、選角、戰鬥 HUD、強化與結算畫面
    ├── GameCore.swift               # @Observable GameSession、畫面路由與平衡常數
    ├── GameScene.swift              # SpriteKit 2D 戰鬥核心、房間切換與角色技能實作
    ├── CharacterSystem.swift        # 五名可選角色數值、定位與技能定義
    ├── VaultMap.swift               # 五大關卡網格拓樸與房間出口定義
    ├── RiftEncounter.swift          # 小怪、Boss 與攻擊範圍預警系統
    ├── BossAIService.swift          # Firebase AI Logic (Gemini) 串接、JSON 驗證與離線 Fallback
    ├── AuthService.swift            # Firebase Authentication 封裝與在地化錯誤訊息轉換
    ├── Persistence.swift            # SwiftData @Model 模型與原子寫入 SaveStore
    ├── HistoryView.swift            # 戰績紀錄列表與 Swift Charts 傷害長條圖
    ├── GameTips.swift               # TipKit 階段式操作提示與步驟控制器
    ├── LanguageManager.swift        # 繁體中文 / 日文 / 英文動態語系管理器
    ├── EchoActor.swift              # 精靈圖集載入與角色動畫狀態控制器
    ├── EchoDemoView.swift           # 五名角色七種動畫狀態展示場景
    ├── TimeLoop.swift               # 遊戲時鐘與 20Hz 玩家行為軌跡紀錄器
    ├── BackgroundMusicPlayer.swift  # AVAudioPlayer 背景音樂循環控制器
    ├── Localizable.xcstrings        # 多國語言字串目錄（繁中 / 日文 / 英文）
    └── *.atlas / *.png / *.mp3      # 角色／怪物圖集、場景底圖與背景音樂資源
```

---

### 🚀 環境需求與執行方式

1. **開發環境**：`Xcode 16+`、`iOS 17.0+` 模擬器或實機（橫向畫面）。
2. **下載專案**：
   ```bash
   git clone https://github.com/david950520/ECHO-Death-Loop-iOS.git
   cd "ECHO-Death-Loop-iOS"
   ```
3. **Firebase 設定**：
   - 專案內已附 `ECHO：死亡迴圈/GoogleService-Info.plist`（亦可替換為你自己的 Firebase 專案設定，需啟用 **Authentication** 與 **Firebase AI Logic**）。
   - *（即使未連線，仍可透過「訪客模式」與「離線 AI 備援機制」完整體驗遊戲。）*
4. **建置並執行**：
   - 使用 Xcode 開啟 `ECHO：死亡迴圈.xcodeproj`，等待 Swift Package Manager 自動下載 `firebase-ios-sdk` 後，選擇 iPhone / iPad 模擬器並按下 **⌘R** 即可遊玩。

<div align="right">
  <a href="#top">⬆️ 回到頂部</a>
</div>
