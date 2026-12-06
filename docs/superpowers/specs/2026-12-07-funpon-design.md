# funpon 設計

fuda と tatami で共有する、デザインシステムの Swift パッケージ。部品、デザインシステムの文書、それを守らせるスキルを 1 つのリポジトリに置く。

## 意図

- ユーザーは fuda と tatami を同じ感覚で使いたい。ユーザーの言葉では「fudaとtatamiは同一感覚で使用できるようにしたいから」。
- 2026-12-06 の tatami PR #18 で、tatami の見た目と操作を fuda に揃えた。ただ、揃え方は両方に同じコードを書き写しただけなので、片方に機能を足すたびにまたずれていく。
- 正しい答えを 1 か所に集めて、ずれにくくする。
  - コードで縛れるもの（寸法、部品、窓の作り）: 共有パッケージの部品にする。
  - コードで縛れないもの（キー、文言、メニューの並び、設定タブの構成）: デザインシステムの文書に書き、スキルで守らせる。
- 名前の funpon（粉本）は、狩野派の絵師が手本として写した下絵のこと。

## 目標

1. Swift パッケージ `Funpon` を作る。値と部品をここに集める。
2. デザインシステムの文書と、それを守らせるスキルを同じリポジトリに置く。スキルは claude-plugins のマーケットプレイスから配る。
3. fuda と tatami の両方を Funpon に乗せ換える。今回はパネルの窓と設定ウインドウまで含め、1 回で全部移す（ユーザーの選択）。
4. fuda と tatami の両方に `CLAUDE.md` を置き、UI に触れる変更ではスキルを使うよう書く。

## 非目標

- アプリ固有の処理は共有しない。対象は次のとおり。
  - キー操作の振り分け
  - 閉じたときに元のアプリへ戻す処理
  - 入力ソースの切り替え
  - 設定画面の中身（各ペイン）
  - tatami の設定画面のルーティング（SettingsNavigation）
- 見た目と操作を新しく作り直さない。値は今の 2 つのアプリから取る。
- 保存済みの設定のキー名は移さない。文字サイズのキーは、各アプリの今の名前のまま使う。

## 失敗とみなすもの

- 乗せ換えたあとに、どちらかのアプリの見た目や操作が変わってしまう（「意図して揃えた点」に書いたものを除く）。
- デザインシステムの文書の値が、パッケージのコードと食い違う。

## 前提

- fuda の土台は、別セッション（fuda-ad）が tatami と同じ Swift 6 / macOS 26 に揃えた（fuda PR #26、未マージ）。fuda を乗せ換えるのは、その PR がマージされてから。
- fuda-ad の知見: 列挙型の `@MainActor @ViewBuilder` 計算プロパティが返す `some View` を NSHostingController に渡すと、isolated conformance の警告が出る。設定タブの中身を AnyView で受ける本設計（`Tab.content: AnyView`）は、これに沿っている。
- tatami は Swift 6 / macOS 26 で、Xcode プロジェクトを直接持つ。fuda は XcodeGen（`project.yml`）を使う。どちらも SPM の依存は KeyboardShortcuts で使った実績がある。

## 作り方の候補

- **A（採用）**: 共有パッケージ＋同じリポジトリの文書とスキル。縛れるものはコードで縛り、残りは文書とスキルで守らせる。正しい答えが 1 か所に集まる。
- B: claude-plugins のスキルに約束事を書くだけ。手順頼みなので書き忘れでずれる。ユーザーが「デザインシステムを作って準拠させる」案を出したので置き換えた。
- C: 文書としてのデザインシステムだけで、パッケージは作らない。B と同じ理由で弱い。

## 設計

### リポジトリ

- `github.com/hidekingerz/funpon`（公開）。ユーザーが作成済みで、LICENSE と README の初回コミットがある。
- ローカルの置き場所は `~/ghq/github.com/hidekingerz/funpon`。

```
Package.swift                      swift-tools-version 6.2、platforms `.macOS(.v26)`、product Funpon
Sources/Funpon/                    部品
Tests/FunponTests/                 swift-testing
.claude/skills/funpon/SKILL.md     スキル
.claude/skills/funpon/design-system.md  デザインシステムの文書（唯一の正）
README.md                          命名の由来、使い方、文書へのリンク
```

- 版は git タグ `vX.Y.Z` で管理する。アプリは `from:` で取り込む。
- README の冒頭に、命名の由来を書く（ユーザーの要望）。書く内容は次のとおり。
  - 粉本は、狩野派などの絵師が手本として写した下絵のこと。
  - 決まった型を写して、同じ品質を保つためのものだった。
  - このパッケージも、fuda と tatami が同じ型を使い、同じ操作感を保つためのもの。
  - fuda（札）、tatami（畳）と同じく、日本の古い暮らしや文化から名前を取っている。

### 部品（Sources/Funpon）

| 部品 | 中身 | 元 |
|---|---|---|
| `TextSize` | standard / large / extraLarge。label は 標準 / 大 / 特大、scale は 1.0 / 1.2 / 1.4。`static func current(key: String, defaults: UserDefaults = .standard) -> TextSize` は、未設定と不正値で `.large` を返す。 | 両方 |
| `EnvironmentValues.funponTextScale` | 部品が読む倍率。アプリは各自の画面にこれを流す。 | 両方 |
| `KeyHint(key:label:)` | キーのチップ（10×scale、rounded、medium、余白 4/1、角丸 3、`.quaternary`）と、secondary の文言。 | 両方（同じ実装） |
| `KeyChip(label:isSelected:)` | 行に出す割当キーのチップ（11×scale）。 | tatami |
| `View.funponRowBackground(isSelected:)` | 余白 10/6、角丸 6、選択時は `accentColor`。 | 両方 |
| `HUD` | 詳しくは下の「HUD」。 | tatami 版を基準にする |
| `FloatingPanel` | 詳しくは下の「パネルの窓」。 | 両方 |
| `SettingsWindow` | 詳しくは下の「設定ウインドウ」。 | 両方 |
| `NSScreen.underMouse` | マウスのある画面。なければ main。 | 両方 |

#### HUD

- 窓は borderless と nonactivatingPanel。level は statusBar。collectionBehavior は canJoinAllSpaces、fullScreenAuxiliary、transient。
- 中身は、アイコン 22pt と文言 15pt medium。余白は横 22・縦 16、角丸 14、背景は regularMaterial。文言が幅 520 を超えたら折り返す。
- 出る位置は、マウスのある画面の可視領域で、横は中央、下端は高さの 2 割。
- `show(_ text: String, symbolName: String, duration: Duration? = nil)`: 時間を省くと文字数で決める（40 字まで 2 秒、そこから 20 字ごとに 0.5 秒足し、最長 4 秒）。0.3 秒で消えていく。クリックするとすぐ消える。
- `showPersistent(_:symbolName:)`: 次の show まで消えない。マウスは素通しする。
- `static func origin(for:in:)` と `static func duration(for:)` はテストできる形で公開する。

#### パネルの窓

`FloatingPanel: NSPanel`

- `init(contentSize: CGSize, activates: Bool)`
  - styleMask は titled、fullSizeContentView、closable。`activates == false` のときは nonactivatingPanel も足す（fuda は呼び出し元のアプリのフォーカスを残す。tatami は検索欄に入力させるため前面に出す。これは意図した違い）。
  - タイトルは隠し、タイトルバーは透明にする。背景のドラッグで動かせる。level は floating。collectionBehavior は canJoinAllSpaces、fullScreenAuxiliary、transient。`hidesOnDeactivate = false`、`isReleasedWhenClosed = false`。`canBecomeKey` は true、`canBecomeMain` は false。
- `static func size(base: CGSize, scale: CGFloat) -> CGSize`
- `static func origin(for size: CGSize, in visible: CGRect) -> CGPoint`: 横は中央、縦は中央から可視領域の高さの 1 割上。
- `func place(size: CGSize)`: マウスのある画面で大きさを決めて置く。表示（makeKey、activate）はアプリが行う。
- 標準の大きさはアプリごとに違ってよい（fuda 520×420、tatami 560×440）。ユーザーの言葉では「幅や高さは完全一致しなくていい」。
- キー操作、閉じる条件、元のアプリへ戻す処理は、アプリ側のサブクラスか持ち主が持つ。

#### 設定ウインドウ

`SettingsWindow`（@MainActor）

- `init(tabs: [SettingsWindow.Tab])`。`Tab` は label、image（NSImage）、content（AnyView）を持つ。
- 幅と高さは、各タブの中身が `.frame` で決める。部品は強制しない。今の幅は fuda が全タブ 420、tatami が一般 420、権限 520、ショートカット 520×560、セット 760×600。タブごとに幅が違ってよい（意図した違い）。
- NSTabViewController を toolbar スタイルで使う。切り替えのアニメーションはなし。中身は `NSHostingController` で、sizingOptions は `.preferredContentSize`。タブの名前がウインドウのタイトルになる。
- ウインドウは titled と closable。toolbarStyle は `.preference`。collectionBehavior は moveToActiveSpace と fullScreenAuxiliary。最初の表示は画面の中央。
- タブを切り替えるときは、上端を動かさずに高さを中身に合わせる（`static func frame(resizing:contentHeightDelta:)`）。
- 表示したタブでは、最初のフォーカスを外す。これは tatami の挙動で、文字欄が勝手に選ばれないようにする。
- 閉じたら `NSApp.deactivate()` で前のアプリへフォーカスを返す。これは tatami の挙動で、fuda も同じメニューバーアプリなので揃える。
- `func show(tab index: Int? = nil)`: nil なら前回のタブで開く。activate したうえで orderFrontRegardless する。
- tatami の「特定のセットやカテゴリを開く」は、アプリ側で `show(tab:)` と SettingsNavigation を組み合わせて作る。

### 意図して揃えた点（乗せ換えで fuda の挙動が変わるもの）

- HUD の表示時間: 固定 1.5 秒から、文字数で決める 2〜4 秒になる。長い文言を読み切れるようにするため。
- HUD をクリックで消せるようになる。
- 設定ウインドウを閉じたら前のアプリへフォーカスを返す。表示したタブで最初のフォーカスを外す。
- HUD の文言は、幅 520 を超えたら折り返す（fuda はこれまで折り返さなかった。fuda の文言は短いので見た目は変わらない）。
- これらは私の判断。違うと思えば戻す。

### デザインシステムの文書（design-system.md）

各項目に、決まり、使う部品、値を書く。値はコードの定数と同じにする。

- **窓**
  - パネル: FloatingPanel。標準の大きさ、出る位置、activates の使い分け。
  - HUD
  - 設定ウインドウ
- **文字サイズ**: 3 段階。初期値は大。設定は一般タブに、セグメントで「〇〇の文字サイズ」と置く。
- **一覧の行**: 行の背景、フォントの基準（13 / 11 / 16 × scale を目安にする）、KeyChip。
- **フッター**: KeyHint を左に並べ、件数を右に出す。並び順は、確定、補助操作、編集、タブ、閉じる。
- **キーの割り当て（パネル）**
  - ⏎: 確定
  - ↑↓ と ⌃P / ⌃N: 移動
  - ⇥ / ⇧⇥: タブ
  - ⌘1〜: タブを直接選ぶ
  - ⌘E: 編集
  - esc: 閉じる
  - 日本語入力の変換中は、⏎ と ↑↓ を入力メソッドに任せる。
  - アプリ固有の割り当て: fuda は ⇧⏎ でもう一方の確定、⌘N で新規。tatami は ⌘D でお気に入り。
- **右クリックメニュー**: 行のキー操作と同じ項目を並べる。
- **設定ウインドウのタブ**: 一般が先頭、権限が最後。間にアプリ固有のタブを置く。各タブの大きさは中身で決める。フォームだけのタブは幅 420 を基準にする。補足の書式も決める。
- **メニューバーのメニューの並び**: パネルを開く → アプリ固有の項目 → 権限の状態 → 設定…（⌘,）→ 終了（⌘Q）。
- **文言**: 日本語。ボタンは動詞で終える。「〜します」ではなく体言止めにする。HUD のアイコンは、適用や実行の結果を出すときに、成功 `checkmark.circle`、失敗 `xmark.circle`、一部だけ成功 `exclamationmark.triangle` を使い分ける。操作そのものを表すアイコンも使ってよい（例: fuda のゴミ箱は `trash`）。
- **意図した違い**と**既知のずれ**: 既知のずれの例は、tatami の「設定…」が常に一般タブで開くこと。乗せ換えで `show(tab: nil)` に変えて解消するかは、作る人に任せる（下記）。
- **変更の手順**: 値を変えるときは、部品と文書を同じ PR で直し、版を上げて、両方のアプリで取り込む。

### スキル（SKILL.md）

- **発火する場面**: fuda、tatami、funpon で、画面、キー、設定、HUD、メニュー、文言を足すときや変えるとき。
- **手順**
  1. design-system.md を読む。
  2. Funpon の部品で済むかを確かめる。済むなら使う。アプリ側で同じものを作り直さない。
  3. 文書の決まりに沿っているかを確かめる。
  4. 文書にない新しい要素なら、もう片方のアプリにも入れるかをユーザーに聞く。
  5. 決まった内容を、部品なら funpon に、決まりなら design-system.md に足す。funpon の PR を先に作る。
  6. 意図して違いを残すなら、「意図した違い」に理由と一緒に書く。
- **配り方**: claude-plugins の marketplace.json に、dokumi と同じく git-subdir（path `.claude/skills`）で `funpon` プラグインとして載せる。README の「別リポジトリのプラグイン」に追記する。

### 乗せ換え

- **tatami**
  - パッケージの依存に funpon を足す。
  - 次の自前の部品を Funpon に置き換えて消す: PickerTextSize、KeyHint、KeyChip、pickerRowBackground、ResultHUD、PickerPanel の窓の設定、SettingsWindowController の汎用部分。
  - 既存のテストのうち、Funpon に移った部分のテストは funpon 側に移す。
- **fuda**
  - Swift 6 の PR がマージされてから行う。`project.yml` の packages に funpon を足す。
  - 次の自前の部品を置き換える: PanelTextSize、KeyHint、rowBackground、HUD、PanelController の窓の設定、SettingsWindowController と SettingsTabViewController。
- **両方**
  - `CLAUDE.md` を置き、UI に触れる変更では `funpon:funpon` スキルを使うと書く。
  - 乗せ換えたら実機で見比べ、前と同じ見た目かを確かめる（下の「順番」を参照）。

### 順番

1. funpon リポジトリを作る（部品、テスト、文書、スキル）。v0.1.0 のタグを打つ。担当は funpon のスペース。
2. tatami を乗せ換え、tatami に CLAUDE.md を置く。claude-plugins にも登録する。fuda を待たない。
3. fuda を乗せ換え、fuda に CLAUDE.md を置く（fuda PR #26 がマージされてから）。

各アプリの乗せ換えでは、作業する側が `screencapture -l` で前後のスクリーンショットを撮って並べる。最後はユーザーが、/Applications に入れた版を実機で確かめる。

## 作る人に任せること

- 部品の細かい API 名。上に書いた名前は目安。
- tatami の「設定…」を前回のタブで開くように変えるか。変えるなら「意図して揃えた点」に足す。
- `TextSize` の環境値を、アプリの今の名前（`pickerTextScale` / `panelTextScale`）から置き換える範囲。
