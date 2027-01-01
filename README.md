# funpon（粉本）

## 名前の由来

粉本（ふんぽん）は、狩野派などの絵師が手本として写した下絵のことです。決まった型を写すことで、誰が描いても同じ品質を保つためのものでした。

このパッケージも、fuda と tatami が同じ型を使い、同じ操作感を保つためのものです。fuda（札）、tatami（畳）と同じく、日本の古い暮らしや文化から名前を取っています。

## これは何か

fuda と tatami で共有する、macOS 向けのデザインシステムです。次の 3 つを 1 つのリポジトリに置いています。

- **Swift パッケージ**: 寸法、部品、窓の作りなど、コードで縛れるもの。product は `Funpon`（部品）と `FunponGesture`（マウスジェスチャーの監視）の 2 つ。
- **デザインシステムの文書**（[`.claude/skills/funpon/design-system.md`](.claude/skills/funpon/design-system.md)）: キー、文言、メニューの並び、設定タブの構成など、コードで縛れないもの。ここが唯一の正です。
- **スキル**（[`.claude/skills/funpon/SKILL.md`](.claude/skills/funpon/SKILL.md)）: UI に触れる変更で、文書と部品を守らせる Claude Code のスキル。

## 必要なもの

- macOS 26 以上
- Swift 6.2 以上（Xcode 26 以上）

## 取り込み方

Swift Package Manager:

```swift
.package(url: "https://github.com/hidekingerz/funpon.git", from: "0.5.0")
```

ターゲットには product `Funpon` を足します。`FunponGesture` は `CGEventTap` でマウスの入力を監視するので、ジェスチャーを使うアプリだけが足します。

XcodeGen（`project.yml`）:

```yaml
packages:
  Funpon:
    url: https://github.com/hidekingerz/funpon.git
    from: 0.5.0
```

ターゲットの依存に `product: FunponGesture` を足すのは、ジェスチャーを使うアプリだけです。

## 部品

| 部品 | 用途 |
|---|---|
| `TextSize` | 文字サイズ（標準 / 大 / 特大、倍率 1.0 / 1.2 / 1.4）。`TextSize.current(key:defaults:)` は未設定と不正値で大を返す |
| `EnvironmentValues.funponTextScale` | 部品が読む文字サイズの倍率 |
| `KeyHint(key:label:)` | フッターに並べるキーのヒント |
| `KeyChip(label:isSelected:)` | 行に出す割当キーのチップ |
| `View.funponRowBackground(isSelected:)` | 一覧の行の余白と、選択時とマウスが載ったときの背景。選択中の文字色も決める（地との比は 4.5:1 以上）。VoiceOver には、行をボタンとして、選択中かどうかと一緒に伝える |
| `View.funponAnnouncesSelection(_:)` | 一覧の選択が動いたときに、選んだ行の見出しを VoiceOver で読み上げる |
| `ShapeStyle.funponSecondary` | 一覧の行の補足の文字色。選択中の行でも読める色になる |
| `TabSwitcher(_:selection:)` | パネルのタブの切り替え。選択中のタブは、選択行と同じ色になる |
| `Footer(count:status:hints:)` | パネルのフッター。キーのヒントを左、今の状態の表示と件数を右に出す |
| `OtherTabHint(tabLabel:count:isOnlyMatch:showsKey:action:)` | 検索中に、ほかのタブにも一致があることを知らせる帯 |
| `TextRole`、`View.funponFont(_:)` | 行の見出し、補足、フッター、タブ、検索欄のフォントの大きさ |
| `SectionHeader(_:)` | 一覧の中のまとまりの見出し |
| `PanelError(message:)` | パネルの中に出すエラー。アイコンと文言で示し、VoiceOver で読み上げる |
| `EmptyState(symbolName:message:)` | 一覧が空のときの表示。検索で見つからないときは `EmptyState.noMatches` |
| `HUD` | 結果を画面の下寄りに短く出す窓。成功・失敗・一部だけ成功で時間を変え、VoiceOver で読み上げる |
| `FloatingPanel` | パネルやピッカーの窓（アプリが継承する） |
| `SettingsWindow` | ツールバーのタブで切り替える設定ウインドウ。⌘W で閉じる |
| `SettingsAttention(_:)` | 設定の行に出す、利用者がすることがある注意書き |
| `StatusRow(_:state:)` | 設定の権限タブに並べる、権限や OS の設定の状態の行 |
| `View.funponSettingsForm(width:)` | 設定タブの Form の共通の形 |
| `NSScreen.underMouse` | マウスのある画面 |
| `Gesture`、`GestureTrigger`、`GestureText` | マウスジェスチャーの向きの並び、きっかけ、決まった文言 |
| `GestureTriggerPicker(selection:)` | ジェスチャーのきっかけを選ぶ欄 |
| `GestureHoldDelayPicker(selection:)`、`GestureHoldDelay` | 右ボタンの長押しまでの時間を選ぶ欄と、選べる値 |
| `GestureRecorder(gesture:validate:onRecordingChange:)` | 動きを記録する欄 |
| `GestureChip(_:)` | 動きの矢印の並びを出すチップ |
| `GestureMonitor`（`FunponGesture`） | きっかけと動きを、ログインセッション全体で監視する。権限は聞かない |

例:

```swift
import Funpon
import SwiftUI

// 文字サイズ
let size = TextSize.current(key: "panelTextSize")
panel.place(size: FloatingPanel.size(base: CGSize(width: 520, height: 420), scale: size.scale))

// HUD
let hud = HUD()
hud.show("対象のウィンドウがありません", style: .failure)
hud.showProgress("「作業」を適用中…")

// 設定ウインドウ
let settings = SettingsWindow(tabs: [
    .init(label: "一般", systemSymbolName: "gearshape", content: AnyView(GeneralPane())),
    .init(label: "権限", systemSymbolName: "lock.shield", content: AnyView(PermissionsPane())),
])
settings.show()
```

## スキルの使い方

スキルは [claude-plugins](https://github.com/hidekingerz/claude-plugins) のマーケットプレイスから `funpon` プラグインとして配ります（`.claude/skills` を git-subdir で取り込みます）。fuda と tatami の `CLAUDE.md` には、UI に触れる変更で `funpon:funpon` スキルを使うよう書きます。

## 変更の手順

1. 値を変えるときは、部品（`Sources/Funpon`）とデザインシステムの文書を同じ PR で直します。
2. 版を上げて、git タグ `vX.Y.Z` を打ちます。
3. fuda と tatami の両方で新しい版を取り込みます。

## 開発

```sh
swift build
swift test
```

### 見た目の確認

- **プレビュー**: `Package.swift` を Xcode で開き、`Sources/Funpon/Catalog.swift` のプレビューを見ます。部品ごとに見本があります。
- **スナップショットテスト**: [swift-snapshot-testing](https://github.com/pointfreeco/swift-snapshot-testing) で、部品の見た目を画像で縛っています。文字サイズ 3 段階とライト・ダークの組み合わせです。画像は `Tests/FunponTests/__Snapshots__/` にあります。
  - 画像はいつも 2 倍の解像度で描きます。つないでいる画面によらないので、1 倍の画面が主画面でも同じ画像になります。描画は macOS の版で変わるので、OS を上げたら撮り直します。
  - 見た目を意図して変えたら、撮り直して画像の差分を PR に載せます。

    ```sh
    SNAPSHOT_TESTING_RECORD=all swift test
    ```

  - swift-snapshot-testing はテストだけで使う依存です。取り込む側のアプリには入りません。

## ライセンス

MIT
