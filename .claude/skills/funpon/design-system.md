# funpon デザインシステム

fuda と tatami を同じ感覚で使えるようにするための決まり。ここが唯一の正で、値は Funpon パッケージのコードの定数と同じにする（`Sources/Funpon/Metrics.swift`、`HUD.swift`、`FloatingPanel.swift`、`SettingsWindow.swift`）。

- コードで縛れるもの（寸法、部品、窓の作り）は Funpon の部品を使う。アプリ側で同じものを作り直さない。
- コードで縛れないもの（キー、文言、メニューの並び、設定タブの構成）は、この文書の決まりに従う。

版: v0.2.0

---

## 窓

### パネル

- 部品: `FloatingPanel`（`NSPanel` のサブクラス。アプリが継承する）
- 窓: titled、fullSizeContentView、closable。タイトルは隠し、タイトルバーは透明。背景のドラッグで動かせる。level は floating。collectionBehavior は canJoinAllSpaces、fullScreenAuxiliary、transient。key にはなれるが main にはならない。
- `activates` の使い分け:
  - `false`: 非アクティブ化パネル。呼び出し元のアプリのフォーカスを残す（fuda。貼り付け先を変えないため）。
  - `true`: アプリを前面に出す（tatami。検索欄に入力させるため）。
- 標準の大きさ（文字サイズが標準のとき）: fuda 520×420、tatami 560×440。アプリごとに違ってよい。実際の大きさは `FloatingPanel.size(base:scale:)` で文字サイズの倍率を掛ける。
- 出る位置: マウスのある画面の可視領域で、横は中央、縦は中央から可視領域の高さの 1 割上（`FloatingPanel.origin(for:in:)`、`place(size:)`）。
- 表示（`makeKeyAndOrderFront`、`NSApp.activate()`）、キー操作、閉じる条件、元のアプリへ戻す処理はアプリが持つ。

### HUD

- 部品: `HUD`
- 窓: borderless と nonactivatingPanel。level は statusBar。collectionBehavior は canJoinAllSpaces、fullScreenAuxiliary、transient。
- 中身: アイコン 22pt、文言 15pt medium、間 10。余白は横 22・縦 16、角丸 14、背景は regularMaterial。文言が幅 520 を超えたら折り返す。
- 出る位置: マウスのある画面の可視領域で、横は中央、下端は高さの 2 割。
- `show(_:symbolName:duration:)`: 時間を省くと文字数で決める。40 字まで 2 秒、そこから 20 字ごとに 0.5 秒足し、最長 4 秒。0.3 秒で消えていく。クリックするとすぐ消える。
- `showPersistent(_:symbolName:)`: 次の `show` か `hide` まで消えない。マウスは素通しする。
- `hide()`: すぐ消す。
- HUD はアプリに 1 つ持ち、続けて出すと前の表示を置き換える。

### 設定ウインドウ

- 部品: `SettingsWindow(tabs:)`、`SettingsWindow.Tab`
- ツールバーのタブで切り替える（toolbarStyle は `.preference`）。切り替えのアニメーションはなし。タブの名前がウインドウのタイトルになる。
- ウインドウは titled と closable。ドラッグでのリサイズはしない。別のデスクトップや全画面のアプリを見ているときも、今の画面に出す（moveToActiveSpace、fullScreenAuxiliary）。最初の表示は画面の中央。
- タブを切り替えるときは、上端を動かさずに高さを中身に合わせる。
- 表示したタブでは、最初のフォーカスを外す（文字欄が勝手に選ばれて、打った文字が中身を置き換えないように）。
- 閉じたら前のアプリへフォーカスを返す。
- `show(tab:)`: 番号を省くと前回のタブで開く。
- タブの中身は `AnyView` で渡す（`@ViewBuilder` の `some View` をそのまま渡すと、isolated conformance の警告が出る）。

## 文字サイズ

- 部品: `TextSize`（standard / large / extraLarge）、`EnvironmentValues.funponTextScale`
- 3 段階。名前は 標準 / 大 / 特大、倍率は 1.0 / 1.2 / 1.4。
- 初期値は大。未設定や不正な値も大として読む（`TextSize.current(key:defaults:)`）。
- 保存先のキーは各アプリの今の名前のまま使う（fuda `panelTextSize`、tatami `picker.textSize`）。
- 倍率は、パネルの大きさ、フォント、部品（KeyHint、KeyChip）にまとめて掛ける。アプリはパネルの中身に `.environment(\.funponTextScale, size.scale)` を流す。
- 設定は一般タブの「表示」の節に、セグメントで「〇〇の文字サイズ」と置く（fuda「パネルの文字サイズ」、tatami「ピッカーの文字サイズ」）。

## 一覧の行

- 部品: `View.funponRowBackground(isSelected:)`。余白 横 10・縦 6、角丸 6、選択時は `accentColor` で塗る。
- フォントの目安（× 倍率）:
  - 行の見出し: 13
  - 行の補足、フッター: 11
  - タブの見出し: 12
  - 検索欄: 16
- 割当キーは `KeyChip(label:isSelected:)` で行の右に出す。文字 11、余白 横 6・縦 2、角丸 4。選択行の上では白い文字と白 0.2 の地、通常は secondary の文字と primary 0.08 の地。

## フッター

- `KeyHint(key:label:)` を左に並べ、件数（「N 件」）を右に出す。
  - KeyHint: キーのチップは 10 × 倍率、rounded、medium、余白 横 4・縦 1、角丸 3、`.quaternary` の地。チップと文言の間 4。文言は secondary で、周りのフォントを受け継ぐ。
- フッターの形: `HStack(spacing: 14)`、フォント 11 × 倍率、余白 横 12・縦 6。
- 並び順: 確定 → 補助操作 → 編集 → タブ → 閉じる → （右寄せ）件数。
- タブで使えない操作のヒントは出さない。件数の前に、今の状態の表示（並び順など）を置いてよい。
  - fuda: ⏎ 貼り付け / ⇧⏎ コピー（設定で入れ替わる）、⌘N 追加、⌘E 編集、⇥ 次のタブ、esc 閉じる
    - アクションのタブでは確定が「⏎ 実行」の 1 つだけになる。⌘N と ⌘E はスニペットのタブでだけ出す。
    - 並び順が既定と違うときは、件数の前に並び順の名前を出す。
  - tatami: ⏎ 適用、→← 内訳 または ⌘D お気に入り、⌘E 編集、⇥ 次のタブ、esc 閉じる
- タブのヒントの文言は、⇥ で移る先のタブの名前にする。

## キーの割り当て（パネル）

| キー | 動作 |
|---|---|
| ⏎ | 確定 |
| ↑↓、⌃P / ⌃N | 移動 |
| ⇥ / ⇧⇥ | 次 / 前のタブ |
| ⌘1〜 | タブを直接選ぶ |
| ⌘E | 編集 |
| esc | 閉じる |

- 日本語入力の変換中は、⏎ と ↑↓ を入力メソッドに任せる。
- アプリ固有の割り当て:
  - fuda: ⇧⏎ でもう一方の確定（貼り付け / コピー）、⌘N で新規。
  - tatami: ⌘D でお気に入り、→← でセットの内訳。

## 右クリックメニュー

- 行のキー操作と同じ項目を、同じ文言で並べる。並びはフッターと同じ（確定 → 補助操作 → 編集 → 削除などの破壊的な操作）。
- 破壊的な操作は `role: .destructive` で最後に置く。
- 状態で変わる項目は、今の状態から取れる操作を出す（例: 「ピン留め」/「ピンを外す」、「お気に入りに追加」/「お気に入りから外す」）。

## 設定ウインドウのタブ

- 一般が先頭、権限が最後。間にアプリ固有のタブを置く。
  - fuda: 一般、ショートカット、履歴、権限
  - tatami: 一般、ショートカット、セット、権限
- アイコン: 一般 `gearshape`、ショートカット `keyboard`、権限 `lock.shield`。
- 各タブの大きさは中身の `.frame` で決める。フォームだけのタブは幅 420 を基準にし、`funponSettingsForm(width:)`（grouped、幅固定、高さは中身に合わせる）を使う。
- 補足の書式: 節の最後に `Text(...)` を `.font(.caption)` と `.foregroundStyle(.secondary)` で置く。文は「〜できます。」で終えてよい（説明文はボタンではないため）。

## メニューバーのメニュー

並び:

1. パネルを開く（fuda「パネルを開く」、tatami「ピッカーを開く」）
2. ─ アプリ固有の項目（tatami はセットの一覧。fuda はなし）
3. ─ 権限の状態
4. 設定…（⌘,）
5. ─ 終了（「〇〇 を終了」、⌘Q）

## 文言

- 日本語。
- ボタンとメニューの項目は動詞で終える。「〜します」ではなく体言止めにする（例: 「適用」「貼り付け」「編集」「削除」）。
- 開くと別の窓や確認が出る項目は「…」で終える（例: 「設定…」）。
- HUD の文言は文で書いてよい（例: 「対象のウィンドウがありません」「〇〇 を適用中…」）。
- HUD のアイコン:
  - 適用や実行の結果: 成功 `checkmark.circle`、失敗 `xmark.circle`、一部だけ成功 `exclamationmark.triangle`。
  - 操作そのものを表すアイコンも使ってよい（例: fuda のゴミ箱は `trash`）。

## 意図した違い

| 項目 | fuda | tatami | 理由 |
|---|---|---|---|
| パネルの activates | false | true | fuda は貼り付け先のフォーカスを残す。tatami は検索欄に入力させる |
| パネルの標準の大きさ | 520×420 | 560×440 | 中身の量が違う。ユーザーの言葉では「幅や高さは完全一致しなくていい」 |
| 設定タブの幅 | 全タブ 420 | 一般 420、権限 520、ショートカット 520×560、セット 760×600 | 中身の量が違う |
| パネルの呼び名 | パネル | ピッカー | 各アプリの用語 |

## 既知のずれ

- tatami のメニューの「設定…」は、常に一般タブで開く（fuda は前回のタブで開く）。乗せ換えで `show(tab: nil)` に変えて解消するかは、tatami の乗せ換えで決める。
- 権限の項目: fuda は「アクセシビリティ権限…」、tatami は状態を出す（「アクセシビリティ権限: 許可済み」/「アクセシビリティ権限を許可…」）。

## 意図して揃えた点（乗せ換えで fuda の挙動が変わるもの）

- HUD の表示時間: 固定 1.5 秒から、文字数で決める 2〜4 秒になる。
- HUD をクリックで消せるようになる。
- HUD の文言は、幅 520 を超えたら折り返す。
- HUD は、fuda が前面でなくなっても時間が切れるまで残る（fuda はこれまで `hidesOnDeactivate` が既定の true で、すぐ消えていた）。
- 設定ウインドウを閉じたら前のアプリへフォーカスを返す。表示したタブで最初のフォーカスを外す。

## 変更の手順

1. 値を変えるときは、部品（`Sources/Funpon`）と、この文書を同じ PR で直す。
2. スナップショットを撮り直す（`SNAPSHOT_TESTING_RECORD=all swift test`）。変わった画像を PR に載せ、意図した変化かを見比べる。
   - 画像は `Tests/FunponTests/__Snapshots__/SnapshotTests/` にある。文字サイズ 3 段階とライト・ダークの組み合わせ。
   - 値を変えていないのにテストが落ちたら、見た目が意図せず変わっている。撮り直さずに原因を探す。
   - macOS を上げると描画が変わることがある。そのときは撮り直しだけの PR にする。
3. 版を上げてタグを打つ（`vX.Y.Z`）。
4. fuda と tatami の両方で新しい版を取り込む。
