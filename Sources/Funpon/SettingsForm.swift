import SwiftUI

extension View {
    /// 設定タブの Form の共通の形。幅を決め、高さは中身に合わせる。フォームだけのタブは幅 420 を基準にする。
    public func funponSettingsForm(width: CGFloat = 420) -> some View {
        formStyle(.grouped)
            .frame(width: width)
            .fixedSize(horizontal: false, vertical: true)
    }
}
