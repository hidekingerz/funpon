---
name: funpon
description: fuda、tatami、funpon で画面、キー、設定、HUD、メニュー、文言を足すときや変えるときに使う。funpon のデザインシステム（design-system.md）を読み、Funpon パッケージの部品で済むものは部品を使い、決まりに沿っているかを確かめ、新しい要素はもう片方のアプリにも入れるかをユーザーに聞く。「パネルにキーを足して」「設定タブを増やして」「HUD の文言を変えて」「メニューに項目を足して」「見た目を fuda に揃えて」のような UI に触れる依頼では、スキルの名前が出ていなくても使う。
---

# funpon

fuda と tatami を同じ感覚で使えるようにするためのスキル。正しい答えは `design-system.md`（このスキルと同じフォルダ）と Funpon パッケージ（https://github.com/hidekingerz/funpon ）にある。

## 手順

1. **`design-system.md` を読む。** 触る場所（窓、文字サイズ、タブの切り替え、一覧の行、フッター、キー、右クリックメニュー、失敗の知らせ方、設定タブ、ジェスチャー、入口とメインメニュー、初めての起動、メニューバー、文言）の節を必ず読む。
2. **Funpon の部品で済むかを確かめる。** 済むなら使う。アプリ側で同じものを作り直さない。
   - `TextSize` と `funponTextScale`、`KeyHint`、`KeyChip`、`funponRowBackground(isSelected:)`、`.funponSecondary`、`funponAnnouncesSelection(_:)`、`SectionHeader`、`TabSwitcher`、`Footer`、`OtherTabHint`、`PanelError`、`TextRole` と `funponFont(_:)`、`HUD`、`FloatingPanel`、`SettingsWindow`、`funponSettingsForm(width:)`、`StatusRow`、`SettingsAttention`、`NSScreen.underMouse`、`GestureTriggerPicker`、`GestureHoldDelayPicker`、`GestureHoldDelay`、`GestureRecorder`、`GestureChip`、`GestureText`、`GestureMonitor`（別の product `FunponGesture`。ジェスチャーを持つアプリだけが取り込む）
3. **文書の決まりに沿っているかを確かめる。** キーの割り当て、フッターの並び、メニューの並び、文言（体言止め、HUD のアイコン）を照らし合わせる。
4. **文書にない新しい要素なら、もう片方のアプリにも入れるかをユーザーに聞く。** 勝手に片方だけに足さない。
5. **決まった内容を funpon に足す。** 部品なら `Sources/Funpon` に、決まりなら `design-system.md` に足す。funpon の PR を先に作り、版を上げてから、アプリで取り込む。部品の見た目が変わるなら、スナップショットを撮り直して画像の差分を PR に載せる（`design-system.md` の「変更の手順」）。新しい部品には、`Sources/Funpon/Catalog.swift` に見本と `#Preview` を、`Tests/FunponTests/SnapshotTests.swift` にスナップショットを足す。
6. **意図して違いを残すなら、** `design-system.md` の「意図した違い」に理由と一緒に書く。

## してはいけないこと

- 部品の値（寸法、時間、位置）をアプリ側で上書きする。変えたいなら funpon で変える。
- 文書を直さずに、部品の値だけを変える（逆も同じ）。
- 片方のアプリにだけ UI の決まりを足して、文書に書かない。
