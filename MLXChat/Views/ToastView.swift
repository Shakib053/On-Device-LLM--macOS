import SwiftUI

struct ToastView: View {
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(Theme.success).frame(width: 6, height: 6)
            Text(text).font(.system(size: 12)).foregroundColor(Theme.textPrimary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Theme.bgElevated)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.borderStrong, lineWidth: 1))
        .cornerRadius(8)
        .shadow(color: .black.opacity(0.4), radius: 12, y: 6)
    }
}
