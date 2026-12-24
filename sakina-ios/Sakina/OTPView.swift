import SwiftUI

// MARK: - خانات رمز تحقق OTP للحساب المحلي
// مفيش إرسال رمز حقيقي في التطبيق، فالرمز يتولد ويظهر على الجهاز نفسه
// بصراحة، والمستخدم يكتبه في الخانات لتأكيد تفعيل حسابه المحلي.
// الخانات تنتقل تلقائيًا، ولصق الرمز يوزعه عليها، والخطأ واضح.

struct OTPBoxesView: View {
    @Binding var digits: [String]
    var isError: Bool
    @Environment(\.colorScheme) private var scheme
    @FocusState private var focused: Int?

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { index in
                TextField("", text: Binding(
                    get: { digits.indices.contains(index) ? digits[index] : "" },
                    set: { newValue in handle(newValue, at: index) }
                ))
                .font(sakinaAppFont(26, .bold))
                .multilineTextAlignment(.center)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused($focused, equals: index)
                .frame(width: 58, height: 64)
                .background(SakinaTheme.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16)
                    .stroke(isError ? Color.red
                            : (focused == index ? SakinaTheme.gold : SakinaTheme.cardBorder(scheme)),
                            lineWidth: focused == index || isError ? 2 : 1))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .onAppear { focused = 0 }
    }

    private func handle(_ newValue: String, at index: Int) {
        let onlyDigits = newValue.filter { $0.isNumber }
        if onlyDigits.count > 1 {
            // لصق الرمز كله: يتوزع على الخانات من هنا.
            var next = digits
            for (offset, character) in onlyDigits.prefix(4 - index).enumerated() {
                next[index + offset] = String(character)
            }
            digits = next
            focused = min(3, index + onlyDigits.count)
            return
        }
        var next = digits
        next[index] = onlyDigits
        digits = next
        if !onlyDigits.isEmpty && index < 3 {
            focused = index + 1
        }
    }
}

/// تأكيد الحساب المحلي برمز يظهر على الجهاز (لا إرسال فعلي).
struct LocalAccountConfirmView: View {
    let onConfirmed: () -> Void
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject var toasts: ToastCenter
    @AppStorage("localVerified") private var localVerified = false
    @AppStorage("haptics") private var hapticsOn = true
    @State private var code = ""
    @State private var digits = ["", "", "", ""]
    @State private var isError = false
    @State private var note = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: localVerified ? "checkmark.shield.fill" : "lock.shield.fill")
                    .foregroundStyle(SakinaTheme.accentText(scheme))
                Text(L10n.t("otpTitle")).font(sakinaAppFont(17, .bold))
                Spacer()
                if localVerified {
                    Text(L10n.t("otpVerified"))
                        .font(sakinaAppFont(13, .bold))
                        .foregroundStyle(SakinaTheme.accentText(scheme))
                }
            }
            Text(L10n.t("otpNote"))
                .font(sakinaAppFont(13)).foregroundStyle(.secondary)

            if code.isEmpty {
                Button(L10n.t("otpGenerate")) {
                    code = String(format: "%04d", Int.random(in: 0...9999))
                    digits = ["", "", "", ""]
                    isError = false
                    note = ""
                    haptic(hapticsOn)
                }
                .font(sakinaAppFont(15, .semibold)).foregroundStyle(.white)
                .padding(.horizontal, 18).frame(minHeight: 46)
                .background(SakinaTheme.emerald).clipShape(Capsule())
            } else {
                HStack(spacing: 8) {
                    Text(L10n.t("otpCodeShown")).font(sakinaAppFont(14)).foregroundStyle(.secondary)
                    Text(code)
                        .font(sakinaAppFont(22, .bold))
                        .foregroundStyle(SakinaTheme.goldText(scheme))
                        .environment(\.layoutDirection, .leftToRight)
                }
                Text(L10n.t("otpEnter")).font(sakinaAppFont(14, .semibold))
                OTPBoxesView(digits: $digits, isError: isError)
                if !note.isEmpty {
                    Text(note).font(sakinaAppFont(13, .semibold))
                        .foregroundStyle(isError ? .red : SakinaTheme.accentText(scheme))
                }
                HStack(spacing: 10) {
                    Button(L10n.t("otpConfirm")) { confirm() }
                        .font(sakinaAppFont(15, .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 20).frame(minHeight: 46)
                        .background(SakinaTheme.emerald).clipShape(Capsule())
                    Button(L10n.t("otpGenerate")) {
                        code = String(format: "%04d", Int.random(in: 0...9999))
                        digits = ["", "", "", ""]
                        isError = false
                        note = ""
                    }
                    .font(sakinaAppFont(14, .semibold))
                    .foregroundStyle(SakinaTheme.accentText(scheme))
                    .frame(minHeight: 46)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SakinaTheme.card(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(SakinaTheme.cardBorder(scheme), lineWidth: 1))
    }

    private func confirm() {
        if digits.joined() == code && !code.isEmpty {
            isError = false
            note = L10n.t("otpSuccess")
            localVerified = true
            code = ""
            digits = ["", "", "", ""]
            haptic(hapticsOn)
            toasts.show(L10n.t("otpSuccess"), icon: "checkmark.shield.fill")
            onConfirmed()
        } else {
            isError = true
            note = L10n.t("otpWrong")
            if hapticsOn { UINotificationFeedbackGenerator().notificationOccurred(.error) }
        }
    }
}
