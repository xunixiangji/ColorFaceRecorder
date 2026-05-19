import SwiftUI

// 复刻 Android 的 Toast：屏幕下方短暂浮层提示。
final class ToastCenter: ObservableObject {
    @Published var message: String?
    private var workItem: DispatchWorkItem?

    func show(_ text: String) {
        message = text
        workItem?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.message = nil }
        workItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: item)
    }
}

struct ToastOverlay: ViewModifier {
    @ObservedObject var center: ToastCenter

    func body(content: Content) -> some View {
        ZStack {
            content
            if let msg = center.message {
                VStack {
                    Spacer()
                    Text(msg)
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.75))
                        .clipShape(Capsule())
                        .padding(.bottom, 80)
                }
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.2), value: center.message)
                .allowsHitTesting(false)
            }
        }
    }
}

extension View {
    func toast(_ center: ToastCenter) -> some View {
        modifier(ToastOverlay(center: center))
    }
}
