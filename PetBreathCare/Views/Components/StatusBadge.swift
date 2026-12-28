import SwiftUI

/// 呼吸数ステータス表示用バッジ
struct StatusBadge: View {
    let status: BreathingStatus

    var body: some View {
        Label(status.localizedLabel, systemImage: status.systemImageName)
            .font(.caption.weight(.semibold))
            .foregroundStyle(status.color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(status.color.opacity(0.14), in: Capsule())
    }
}
