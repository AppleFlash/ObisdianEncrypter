import SwiftUI

struct SettingsView<Content: View>: View {
    private let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        content()
            .frame(minWidth: 420, minHeight: 300)
    }
}
