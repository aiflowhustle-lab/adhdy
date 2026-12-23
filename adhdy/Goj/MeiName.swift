import SwiftUI

/// Mei's nickname (owner, 2026-12-17: "people will have more feeling if they name something").
/// Mei stays the app's and the cat's real name: the app name, store page, widget, notifications and
/// anything shared keep "Mei". Only what Mei says and the screens inside the app use the nickname.
/// Saved as `goj.meiName`, backed up to iCloud, cleared by Start over. Empty means "Mei".
enum MeiName {
    static let key = "goj.meiName"
    static let maxLength = 14

    /// The name to show inside the app: the nickname, or "Mei".
    static var shown: String {
        let n = clean(UserDefaults.standard.string(forKey: key) ?? "")
        return n.isEmpty ? "Mei" : n
    }

    static func clean(_ s: String) -> String {
        String(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxLength))
    }
}

/// Settings' nickname row: a field that saves as you type (empty = "Mei").
struct MeiNicknameRow: View {
    @AppStorage(MeiName.key) private var saved = ""
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Nickname")
                .font(Theme.font(18, .heavy))
                .foregroundStyle(Theme.ink)
            TextField("Mei", text: $text)
                .font(Theme.font(17, .heavy))
                .foregroundStyle(Theme.ink)
                .textContentType(nil)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)          // grows with large text, which was cut off
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.periWash))
                .onChange(of: text) {
                    if text.count > MeiName.maxLength { text = String(text.prefix(MeiName.maxLength)) }
                    saved = MeiName.clean(text)
                }
                .accessibilityLabel("Nickname for Mei")
            Text("Leave it empty to keep Mei.")
                .font(Theme.font(13, .semibold))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
        .onAppear { text = saved }
    }
}
