import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: ModelStore

    var body: some View {
        ZStack {
            HStack(spacing: 0) {
                SidebarView()
                    .frame(width: 290)

                Divider().overlay(Theme.border)

                ChatView()

                if store.showSettings {
                    SettingsDrawerView()
                        .transition(.move(edge: .trailing))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: store.showSettings)
            .background(Theme.bgPanel)

            if let text = store.toastText {
                VStack {
                    Spacer()
                    ToastView(text: text)
                        .padding(.bottom, 20)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.easeOut(duration: 0.2), value: store.toastText)
                .allowsHitTesting(false)
            }
        }
        .sheet(item: swapBinding) { target in
            SwapSheetView(newModelId: target.id)
        }
    }

    /// Bridges `ModelStore.swapTargetId` (a plain String?) to SwiftUI's
    /// item-based `.sheet` presentation, which needs an Identifiable value.
    private var swapBinding: Binding<IdentifiableString?> {
        Binding<IdentifiableString?>(
            get: { store.swapTargetId.map(IdentifiableString.init) },
            set: { newValue in
                if newValue == nil { store.cancelSwap() }
            }
        )
    }
}

struct IdentifiableString: Identifiable, Equatable {
    let id: String
}

#Preview {
    ContentView()
        .environmentObject(ModelStore())
        .frame(width: 1180, height: 760)
}
