import SwiftUI

struct SwapSheetView: View {
    @EnvironmentObject var store: ModelStore
    let newModelId: String

    private var newModel: LocalModel? { store.models.first { $0.id == newModelId } }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoundedRectangle(cornerRadius: 11)
                .fill(Theme.accentDim2)
                .frame(width: 40, height: 40)
                .overlay(Image(systemName: "arrow.triangle.2.circlepath").foregroundColor(Theme.accentStrong))
                .padding(.bottom, 12)

            Text("Only \(ModelStore.maxModels) models can stay on this Mac")
                .font(.system(size: 14.5, weight: .bold))
                .padding(.bottom, 6)

            (Text("To download ")
                + Text(newModel?.name ?? "this model").fontWeight(.semibold).foregroundColor(Theme.textPrimary)
                + Text(", remove one of the models below first. This deletes the model file from your Mac; your chat history for it will be cleared."))
                .font(.system(size: 12.5))
                .foregroundColor(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 16)

            VStack(spacing: 6) {
                ForEach(store.occupyingModels) { model in
                    swapRow(model)
                }
            }
            .padding(.bottom, 14)

            Divider().overlay(Theme.border)

            HStack {
                Spacer()
                Button("Cancel") { store.cancelSwap() }
                    .buttonStyle(.plain)
                    .foregroundColor(Theme.textSecondary)
                    .padding(.top, 8)
            }
        }
        .padding(20)
        .frame(width: 400)
        .background(Theme.bgPanel)
    }

    private func swapRow(_ model: LocalModel) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 7)
                .fill(Theme.bgElevatedHover)
                .frame(width: 28, height: 28)
                .overlay(Text(model.initials).font(Theme.mono(11, weight: .bold)).foregroundColor(Theme.textSecondary))

            VStack(alignment: .leading, spacing: 1) {
                Text(model.name).font(.system(size: 12.5, weight: .semibold))
                Text("\(model.params) · \(model.sizeLabel)" + (model.isDownloading ? " · downloading \(Int(model.progress))%" : ""))
                    .font(Theme.mono(10.5)).foregroundColor(Theme.textTertiary)
            }
            Spacer()
            Button(model.isDownloading ? "Cancel & use this slot" : "Remove & use this slot") {
                store.confirmSwap(remove: model.id)
            }
            .buttonStyle(.plain)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(Theme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Theme.borderStrong, lineWidth: 1))
        }
        .padding(9)
        .background(Theme.bgElevated)
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(Theme.border, lineWidth: 1))
        .cornerRadius(9)
    }
}
