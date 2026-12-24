import SwiftUI
import UniformTypeIdentifiers

// MARK: - ترتيب بطاقات الرئيسية بالسحب والإفلات
// في وضع الترتيب تظهر مقابض سحب على البطاقات، والسحب ينقل البطاقة
// لمكانها الجديد مباشرة، وبعد الإفلات يظهر إشعار فيه زر «تراجع».

struct BlockDropDelegate: DropDelegate {
    let target: String
    @Binding var order: [String]
    @Binding var dragged: String?
    let onDropFinished: () -> Void

    func dropEntered(info: DropInfo) {
        guard let dragged, dragged != target,
              let from = order.firstIndex(of: dragged),
              let to = order.firstIndex(of: target) else { return }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            order.move(fromOffsets: IndexSet(integer: from),
                       toOffset: to > from ? to + 1 : to)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        dragged = nil
        onDropFinished()
        return true
    }
}

/// مقبض السحب اللي يظهر على البطاقة في وضع الترتيب.
struct DragHandleBadge: View {
    var body: some View {
        Image(systemName: "line.3.horizontal")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 38, height: 38)
            .background(SakinaTheme.gold)
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
            .accessibilityLabel(L10n.t("dragHint"))
    }
}
