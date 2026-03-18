# Kintsugi — 技術設計書 v2（iOS Native）

## 1. アーキテクチャ概要

### 1.1 全体構成

```
┌──────────────────────────────────────────┐
│              SwiftUI Views               │
│    (Screens / Components / Navigation)   │
├──────────────────────────────────────────┤
│            3D Rendering Layer            │
│  (RealityKit + Metal Shader + CoreMotion)│
├──────────────────────────────────────────┤
│             ViewModel Layer              │
│          (@Observable ViewModels)        │
├──────────────────────────────────────────┤
│             Domain Layer                 │
│          (Models / UseCases)             │
├──────────────────────────────────────────┤
│             Data Layer                   │
│     (SwiftData / UserDefaults)           │
└──────────────────────────────────────────┘
```

### 1.2 ディレクトリ構成

```
Kintsugi/
├── App/
│   ├── KintsugiApp.swift          # @main エントリーポイント
│   └── ContentView.swift          # ルートビュー（タブ管理）
│
├── Models/                        # SwiftData モデル
│   ├── Habit.swift
│   ├── Relapse.swift
│   └── Enums.swift                # HabitCategory, Trigger, Emotion, Location
│
├── ViewModels/
│   ├── HabitViewModel.swift       # 習慣CRUD + カウンター
│   ├── RelapseViewModel.swift     # リラプス記録
│   └── KintsugiViewModel.swift    # 3D器の状態管理
│
├── Views/
│   ├── Home/
│   │   ├── HomeView.swift         # 習慣一覧
│   │   └── HabitCardView.swift    # 習慣カード（カウンター付き）
│   ├── Kintsugi/
│   │   ├── KintsugiView.swift     # 3D器の鑑賞画面
│   │   └── KintsugiARView.swift   # RealityKit ビュー
│   ├── Relapse/
│   │   └── RelapseFormView.swift  # リラプス記録フォーム
│   ├── HabitForm/
│   │   └── HabitFormView.swift    # 習慣追加/編集
│   ├── Onboarding/
│   │   └── OnboardingView.swift   # オンボーディング
│   ├── Settings/
│   │   └── SettingsView.swift     # 設定
│   └── Components/                # 共有UIコンポーネント
│       ├── CounterLabel.swift
│       └── PositiveMessage.swift
│
├── Kintsugi3D/                    # 3Dレンダリング関連
│   ├── VesselEntity.swift         # 器の3Dエンティティ
│   ├── CrackGenerator.swift       # ひび割れパターン生成
│   ├── GoldMaterial.swift         # 金のPBRマテリアル
│   ├── CeramicMaterial.swift      # 陶器のPBRマテリアル
│   ├── KintsugiAnimator.swift     # ひび→金アニメーション制御
│   ├── MotionManager.swift        # CoreMotion（傾き検知）
│   └── Shaders/
│       ├── GoldSpecular.metal     # 金のスペキュラ反射
│       └── CrackPattern.metal     # ひびパターン生成
│
├── Resources/
│   ├── Assets.xcassets/
│   ├── Models/                    # 3Dモデル (.usdz / .reality)
│   │   └── vessel_chawan.usdz    # 白磁の茶碗
│   └── Localizable.xcstrings     # 多言語文字列
│
└── Tests/
    ├── HabitTests.swift
    ├── RelapseTests.swift
    └── CrackGeneratorTests.swift
```

---

## 2. データモデル（SwiftData）

```swift
import SwiftData

// MARK: - 習慣

@Model
final class Habit {
    @Attribute(.unique) var id: UUID
    var name: String
    var category: HabitCategory
    var icon: String
    var costPerUnit: Double?        // 1回あたりのコスト（円）
    var timePerUnitMinutes: Int?    // 1回あたりの時間（分）
    var startedAt: Date             // カウント開始日時
    var createdAt: Date
    var updatedAt: Date
    var sortOrder: Int

    @Relationship(deleteRule: .cascade)
    var relapses: [Relapse] = []

    init(name: String, category: HabitCategory, icon: String,
         costPerUnit: Double? = nil, timePerUnitMinutes: Int? = nil,
         startedAt: Date = .now) {
        self.id = UUID()
        self.name = name
        self.category = category
        self.icon = icon
        self.costPerUnit = costPerUnit
        self.timePerUnitMinutes = timePerUnitMinutes
        self.startedAt = startedAt
        self.createdAt = .now
        self.updatedAt = .now
        self.sortOrder = 0
    }

    /// 経過時間
    var elapsed: TimeInterval { Date.now.timeIntervalSince(startedAt) }

    /// 節約金額（1日あたりのコストとして計算）
    var savedMoney: Double? {
        guard let cost = costPerUnit else { return nil }
        return cost * (elapsed / 86400.0)
    }
}

// MARK: - リラプス

@Model
final class Relapse {
    @Attribute(.unique) var id: UUID
    var habit: Habit?
    var occurredAt: Date
    var trigger: RelapseTrigger
    var emotion: RelapseEmotion
    var location: RelapseLocation
    var note: String?
    var streakBeforeSeconds: Int     // リラプス前の連続秒数
    var crackPatternData: Data       // CrackPattern のエンコード済みデータ
    var createdAt: Date

    init(habit: Habit, trigger: RelapseTrigger, emotion: RelapseEmotion,
         location: RelapseLocation, note: String? = nil,
         streakBeforeSeconds: Int, crackPatternData: Data) {
        self.id = UUID()
        self.habit = habit
        self.occurredAt = .now
        self.trigger = trigger
        self.emotion = emotion
        self.location = location
        self.note = note
        self.streakBeforeSeconds = streakBeforeSeconds
        self.crackPatternData = crackPatternData
        self.createdAt = .now
    }
}

// MARK: - Enums

enum HabitCategory: String, Codable, CaseIterable {
    case smoking, drinking, socialMedia, lateNight, snacking
    case nailBiting, shopping, caffeine, gambling, other
}

enum RelapseTrigger: String, Codable, CaseIterable {
    case stress, boredom, fatigue, social, habitual, other
}

enum RelapseEmotion: String, Codable, CaseIterable {
    case anxiety, anger, sadness, loneliness, joy, other
}

enum RelapseLocation: String, Codable, CaseIterable {
    case home, work, outside, restaurant, other
}
```

---

## 3. 3D金繕いシステム（コア）

### 3.1 アーキテクチャ

```
┌─────────────────────────────────┐
│        KintsugiView (SwiftUI)   │
│  ┌───────────────────────────┐  │
│  │  RealityView              │  │  ← RealityKit のSwiftUI統合
│  │  ┌─────────────────────┐  │  │
│  │  │  VesselEntity       │  │  │  ← 3D器 (.usdz)
│  │  │  ├── CeramicMaterial│  │  │  ← PBR陶器マテリアル
│  │  │  └── GoldMaterial   │  │  │  ← PBR金マテリアル
│  │  └─────────────────────┘  │  │
│  │  ┌─────────────────────┐  │  │
│  │  │  CrackGenerator     │  │  │  ← ひびパターン生成
│  │  └─────────────────────┘  │  │
│  │  ┌─────────────────────┐  │  │
│  │  │  KintsugiAnimator   │  │  │  ← アニメーション制御
│  │  └─────────────────────┘  │  │
│  └───────────────────────────┘  │
│  ┌───────────────────────────┐  │
│  │  MotionManager            │  │  ← CoreMotion（傾き→光反射）
│  └───────────────────────────┘  │
└─────────────────────────────────┘
```

### 3.2 RealityKit ビュー

```swift
import RealityKit
import SwiftUI

struct KintsugiARView: View {
    let habit: Habit
    @State private var vesselEntity: ModelEntity?
    @StateObject private var motionManager = MotionManager()

    var body: some View {
        RealityView { content in
            // 1. 器の3Dモデルをロード
            let vessel = try await ModelEntity(named: "vessel_chawan")

            // 2. 陶器マテリアルを適用
            vessel.model?.materials = [CeramicMaterial.create()]

            // 3. 環境光を設定（IBL）
            let light = EnvironmentLightingConfiguration()
            content.add(vessel)
            vesselEntity = vessel

            // 4. 過去のひび（金修復済み）を適用
            for relapse in habit.relapses {
                let crack = CrackPattern.decode(relapse.crackPatternData)
                applyGoldenCrack(to: vessel, pattern: crack)
            }
        } update: { content in
            // デバイスモーションで光源を動かす
            if let vessel = vesselEntity {
                updateLighting(vessel, pitch: motionManager.pitch,
                             roll: motionManager.roll)
            }
        }
        .gesture(dragGesture)   // 指で回転
        .gesture(pinchGesture)  // ピンチでズーム
    }
}
```

### 3.3 PBR マテリアル

```swift
// 陶器マテリアル
struct CeramicMaterial {
    static func create() -> PhysicallyBasedMaterial {
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: .init(white: 0.95, alpha: 1))  // 白磁
        material.roughness = .init(floatLiteral: 0.8)   // ややマット
        material.metallic = .init(floatLiteral: 0.0)     // 非金属
        return material
    }
}

// 金マテリアル（ひび修復ライン用）
struct GoldMaterial {
    static func create() -> PhysicallyBasedMaterial {
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: UIColor(red: 0.83, green: 0.68, blue: 0.21, alpha: 1))
        material.roughness = .init(floatLiteral: 0.3)   // やや光沢
        material.metallic = .init(floatLiteral: 1.0)     // 完全金属
        return material
    }
}
```

### 3.4 デバイスモーション連動

```swift
import CoreMotion

@Observable
class MotionManager {
    private let manager = CMMotionManager()
    var pitch: Double = 0  // 前後の傾き
    var roll: Double = 0   // 左右の傾き
    var yaw: Double = 0    // 回転

    func start() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0  // 60Hz
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            self?.pitch = motion.attitude.pitch
            self?.roll = motion.attitude.roll
            self?.yaw = motion.attitude.yaw
        }
    }
}
```

### 3.5 アニメーションシーケンス（リラプス時）

```
[0.0s]     ユーザーが「リラプスした」を確定
             ↓
[0.0-0.5s] 衝撃エフェクト
           - 器が軽く振動（Transform animation）
           - HapticFeedback（UIImpactFeedbackGenerator）
             ↓
[0.5-1.5s] ひびが走る
           - Metal Shaderでひびパターンを器の表面に描画
           - パスの進捗を0%→100%にアニメーション
           - ひびの色: 暗いグレー（陶器の内部が見える表現）
             ↓
[1.5-2.5s] 金が流れ込む
           - ひびのラインに沿って金色が充填されるアニメーション
           - GoldMaterial（metallic 1.0）が徐々に適用
           - 金のスペキュラ反射が光る
             ↓
[2.5-3.0s] 完成
           - 器全体が一瞬金色に光るグローエフェクト
           - 「○日間、よく頑張りました」メッセージ
```

---

## 4. 画面構成

### 4.1 画面遷移

```
[スプラッシュ] → [オンボーディング（初回）] → [ホーム]
                                              ├── タブ: ホーム
                                              │   ├── 習慣カード一覧
                                              │   └── → 金繕い画面
                                              │       ├── 3D器鑑賞
                                              │       └── → リラプス記録
                                              └── タブ: 設定
```

### 4.2 ホーム画面

```
┌─────────────────────────┐
│  Kintsugi               │
├─────────────────────────┤
│                         │
│  ┌───────────────────┐  │
│  │  🚬 禁煙          │  │  習慣カード
│  │  12日 3時間 45分   │  │  リアルタイムカウンター
│  │  ¥3,600 節約       │  │
│  │  [器を見る →]      │  │  → 3D金繕い画面へ
│  └───────────────────┘  │
│                         │
│  ┌───────────────────┐  │
│  │  📱 SNS断ち        │  │
│  │  5日 8時間 12分    │  │
│  │  [器を見る →]      │  │
│  └───────────────────┘  │
│                         │
│       [+ 習慣を追加]    │
│                         │
├─────────┬───────────────┤
│  🏠     │      ⚙️      │  TabView
│  ホーム  │     設定      │
└─────────┴───────────────┘
```

### 4.3 金繕い画面（3D器鑑賞）

```
┌─────────────────────────┐
│  ← 禁煙                 │
├─────────────────────────┤
│                         │
│    ┌─────────────────┐  │
│    │                 │  │
│    │   3D 器         │  │  RealityView
│    │   (回転・ズーム) │  │  指で回転
│    │   (傾けると光る) │  │  傾けると金が光る
│    │                 │  │
│    └─────────────────┘  │
│                         │
│   12日 3時間 45分       │  経過カウンター
│   リラプス: 3回          │
│   最長連続: 18日         │
│                         │
│  ┌──────────────────┐   │
│  │  リラプスを記録   │   │  メインCTA
│  └──────────────────┘   │
│                         │
│  [シェア]               │
└─────────────────────────┘
```

---

## 5. ローカライゼーション

### String Catalog (.xcstrings)

```
"habit_card_saved_money" = "¥%@ saved";        // en
"habit_card_saved_money" = "¥%@ 節約";          // ja

"relapse_message" = "You did great for %@ days"; // en
"relapse_message" = "%@日間、よく頑張りました";    // ja

"onboarding_title_1" = "What is Kintsugi?";     // en
"onboarding_title_1" = "金繕いとは？";            // ja
```

---

## 6. テスト戦略

| レイヤー | テスト内容 | フレームワーク |
|---------|-----------|--------------|
| Model | SwiftData CRUD、Habit/Relapse バリデーション | Swift Testing |
| ViewModel | 状態遷移、経過時間計算、節約金額計算 | Swift Testing |
| CrackGenerator | シード固定でのパターン再現性 | Swift Testing |
| UI | 主要画面の表示・操作 | XCTest + ViewInspector |
| 3D | 金繕いアニメーションのスクリーンショット | XCTest (スナップショット) |

---

## 7. 依存関係

MVP時点では**外部依存ゼロ**。全てApple標準フレームワーク。

| 用途 | フレームワーク |
|------|--------------|
| UI | SwiftUI |
| 3D | RealityKit |
| シェーダー | Metal |
| データ | SwiftData |
| モーション | CoreMotion |
| テスト | Swift Testing / XCTest |
| ローカライゼーション | Foundation (String Catalog) |

将来追加:
| 用途 | フレームワーク |
|------|--------------|
| 課金 | StoreKit 2 |
| ウィジェット | WidgetKit |
| 通知 | UserNotifications |
| ML | Core ML / Create ML |
| クラウド同期 | CloudKit |
