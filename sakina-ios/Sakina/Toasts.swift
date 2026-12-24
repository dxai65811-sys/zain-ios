import SwiftUI

// MARK: - إشعارات داخلية بأسلوب Sonner (نسخة SwiftUI أصلية)
// متراكبة أسفل الشاشة فوق البار، فيها تراجع وتحميل، وتختفي لوحدها.
// تحترم قسم «الحركات والمؤثرات»: لو الإشعارات مقفولة لا تظهر أصلًا،
// ولو تقليل الحركة شغال تظهر وتختفي من غير حركة انزلاق.

struct SakinaToast: Identifiable {
    let id = UUID()
    var title: String
    var icon: String = "checkmark.circle.fill"
    var isLoading: Bool = false
    var undo: (() -> Void)? = nil
}

final class ToastCenter: ObservableObject {
    @Published var toasts: [SakinaToast] = []
    private var timers: [UUID: DispatchWorkItem] = [:]

    private var enabled: Bool { MotionPrefs.toastsEnabled }

    /// إشعار عادي يختفي لوحده بعد ثواني، مع زر تراجع اختياري.
    func show(_ title: String, icon: String = "checkmark.circle.fill",
              undo: (() -> Void)? = nil) {
        guard enabled else { return }
        let toast = SakinaToast(title: title, icon: icon, undo: undo)
        push(toast)
        scheduleDismiss(toast.id, after: undo == nil ? 2.6 : 4.5)
    }

    /// إشعار تحميل يفضل ظاهر لحد ما ننادي finish بنفس المعرّف.
    @discardableResult
    func showLoading(_ title: String) -> UUID? {
        guard enabled else { return nil }
        let toast = SakinaToast(title: title, icon: "", isLoading: true)
        push(toast)
        scheduleDismiss(toast.id, after: 12) // أمان: لا يعلق للأبد
        return toast.id
    }

    func finish(_ id: UUID?, title: String, icon: String = "checkmark.circle.fill") {
        guard let id, let index = toasts.firstIndex(where: { $0.id == id }) else {
            show(title, icon: icon)
            return
        }
        toasts[index].title = title
        toasts[index].icon = icon
        toasts[index].isLoading = false
        scheduleDismiss(id, after: 2.6)
    }

    func dismiss(_ id: UUID) {
        timers[id]?.cancel()
        timers[id] = nil
        toasts.removeAll { $0.id == id }
    }

    private func push(_ toast: SakinaToast) {
        // أحدث إشعار تحت، وسقف ثلاثة حتى لا تغطي الشاشة.
        toasts.append(toast)
        while toasts.count > 3 {
            let old = toasts.removeFirst()
            timers[old.id]?.cancel()
            timers[old.id] = nil
        }
    }

    private func scheduleDismiss(_ id: UUID, after seconds: Double) {
        timers[id]?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.dismiss(id) }
        timers[id] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }
}

struct ToastOverlay: View {
    @EnvironmentObject var center: ToastCenter
    @Environment(\.accessibilityReduceMotion) private var systemReduce
    @AppStorage("motionReduceAll") private var reduceAll = false
    @Environment(\.colorScheme) private var scheme

    private var still: Bool { reduceAll || systemReduce }

    var body: some View {
        VStack(spacing: 8) {
            ForEach(center.toasts) { toast in
                HStack(spacing: 10) {
                    if toast.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: toast.icon)
                            .foregroundStyle(SakinaTheme.goldOnEmerald)
                    }
                    Text(toast.title)
                        .font(sakinaAppFont(14, .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    Spacer(minLength: 4)
                    if let undo = toast.undo {
                        Button(L10n.t("undo")) {
                            undo()
                            center.dismiss(toast.id)
                        }
                        .font(sakinaAppFont(14, .bold))
                        .foregroundStyle(SakinaTheme.goldOnEmerald)
                        .frame(minHeight: 36)
                    }
                    Button {
                        center.dismiss(toast.id)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(width: 30, height: 36)
                    }
                    .accessibilityLabel(L10n.t("cancel"))
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(Color(red: 0.05, green: 0.13, blue: 0.10).opacity(0.96))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1))
                .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
                .transition(still ? .opacity
                            : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: 560)
        .animation(still ? nil : .spring(response: 0.38, dampingFraction: 0.85),
                   value: center.toasts.map(\.id))
        .accessibilityElement(children: .contain)
    }
}
