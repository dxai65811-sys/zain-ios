import SwiftUI

struct ReciteView: View {
    @EnvironmentObject private var store: NoorStore
    @StateObject private var speech = SpeechManager()
    @State private var surahNumber = 1
    @State private var ayahIndex = 0
    @State private var revealed = false
    @State private var correctCount = 0
    @State private var answeredCount = 0
    @State private var voiceMode = true
    @State private var result: ReciteResult?
    @State private var pulsing = false

    private var surah: Surah {
        QuranData.surah(surahNumber) ?? QuranData.surahs[0]
    }

    private var currentText: String {
        guard surah.ayahs.indices.contains(ayahIndex) else { return "" }
        return surah.ayahs[ayahIndex]
    }

    private var firstWord: String {
        currentText.split(separator: " ").first.map(String.init) ?? ""
    }

    // MARK: - المتابعة الحية أثناء القراءة

    /// حالة كل كلمة في الآية أثناء التسميع: 0 لم تُقرأ بعد، 1 صحيحة، 2 فائتة/خاطئة.
    private var liveState: (ayahStates: [Int], spokenStates: [Bool?], currentIndex: Int, hasError: Bool, errorCount: Int) {
        let ayahWords = currentText.split(separator: " ").map(String.init)
        let expected = ayahWords.map { ArabicNormalizer.normalize($0) }
        let spokenRaw = speech.transcript.split(separator: " ").map(String.init)
        var ayahStates = [Int](repeating: 0, count: ayahWords.count)
        var spokenStates: [Bool?] = []
        var pointer = 0
        var hasError = false
        var errorCount = 0
        for (offset, raw) in spokenRaw.enumerated() {
            let word = ArabicNormalizer.normalize(raw)
            let isLast = offset == spokenRaw.count - 1
            if pointer < expected.count && word == expected[pointer] {
                ayahStates[pointer] = 1
                spokenStates.append(true)
                pointer += 1
                hasError = false
            } else if pointer + 1 < expected.count && word == expected[pointer + 1] {
                ayahStates[pointer] = 2
                ayahStates[pointer + 1] = 1
                spokenStates.append(true)
                pointer += 2
                hasError = true
                errorCount += 1
            } else if isLast && speech.isRecording && pointer < expected.count
                        && (expected[pointer].hasPrefix(word) || word.hasPrefix(expected[pointer])) {
                spokenStates.append(nil)
            } else {
                spokenStates.append(false)
                hasError = true
                errorCount += 1
            }
        }
        return (ayahStates, spokenStates, pointer, hasError, errorCount)
    }

    private var liveAyahText: AttributedString {
        let ayahWords = currentText.split(separator: " ").map(String.init)
        let state = liveState
        var colored = AttributedString()
        for (index, word) in ayahWords.enumerated() {
            var piece = AttributedString(word)
            if state.ayahStates[index] == 1 {
                piece.foregroundColor = Color.green
            } else if state.ayahStates[index] == 2 {
                piece.foregroundColor = Color.red
            } else if index == state.currentIndex && speech.isRecording {
                piece.foregroundColor = NoorTheme.brightGold
                piece.font = .system(size: store.fontSize + 2, design: .serif).bold()
            } else {
                piece.foregroundColor = Color.white.opacity(0.35)
            }
            colored += piece
            if index < ayahWords.count - 1 { colored += AttributedString(" ") }
        }
        return colored
    }

    private var liveTranscriptText: AttributedString {
        let spokenRaw = speech.transcript.split(separator: " ").map(String.init)
        let state = liveState
        var colored = AttributedString()
        for (index, word) in spokenRaw.enumerated() {
            var piece = AttributedString(word)
            if index < state.spokenStates.count {
                switch state.spokenStates[index] {
                case .some(true): piece.foregroundColor = Color.green
                case .some(false): piece.foregroundColor = Color.red
                case .none: piece.foregroundColor = NoorTheme.brightGold
                }
            }
            colored += piece
            if index < spokenRaw.count - 1 { colored += AttributedString(" ") }
        }
        return colored
    }

    private var nextExpectedWord: String {
        let ayahWords = currentText.split(separator: " ").map(String.init)
        let index = liveState.currentIndex
        return ayahWords.indices.contains(index) ? ayahWords[index] : ""
    }

    var body: some View {
        ZStack {
            NoorBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(title: "التسميع",
                                 subtitle: "سمّع الآية بصوتك، وسيتحقق نور من حفظك")

                    modeToggle
                    pickerCard
                    ayahCard

                    if voiceMode {
                        voiceCard
                    }

                    if let result {
                        resultCard(result)
                    }

                    answerButtons
                    scoreCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
        .onAppear {
            if speech.authState == .unknown {
                speech.requestAuthorization()
            }
        }
        .onDisappear {
            speech.stop()
        }
    }

    // MARK: - وضع التسميع

    private var modeToggle: some View {
        Picker("وضع التسميع", selection: $voiceMode) {
            Label("صوتي", systemImage: "mic.fill").tag(true)
            Label("يدوي", systemImage: "eye.fill").tag(false)
        }
        .pickerStyle(.segmented)
        .onChange(of: voiceMode) { _, isVoice in
            if !isVoice { speech.stop() }
        }
    }

    private var pickerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("اختر السورة", systemImage: "book.fill")
                .font(.headline)
                .foregroundStyle(NoorTheme.gold)

            Picker("السورة", selection: $surahNumber) {
                ForEach(QuranData.surahs) { item in
                    Text("\(item.n). \(item.name)").tag(item.n)
                }
            }
            .pickerStyle(.menu)
            .tint(NoorTheme.gold)
            .onChange(of: surahNumber) { _, _ in
                ayahIndex = 0
                revealed = false
                result = nil
                speech.stop()
            }

            Text("الآية \(ayahIndex + 1) من \(surah.ayahCount)")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard(cornerRadius: 24)
    }

    private var ayahCard: some View {
        Button {
            withAnimation(.snappy) { revealed = true }
        } label: {
            VStack(spacing: 14) {
                if revealed || result != nil {
                    Text(currentText)
                        .font(.system(size: store.fontSize + 2, design: .serif))
                        .foregroundStyle(.white)
                        .lineSpacing(12)
                        .multilineTextAlignment(.center)
                } else {
                    Text("\(firstWord) …")
                        .font(.system(size: store.fontSize + 2, design: .serif))
                        .foregroundStyle(.white)
                    Text(currentText)
                        .font(.system(size: store.fontSize, design: .serif))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineSpacing(12)
                        .multilineTextAlignment(.center)
                        .blur(radius: 14)
                    Label("اضغط لكشف الآية", systemImage: "eye.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(NoorTheme.gold)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 190)
            .padding(20)
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .glassCard(cornerRadius: 26, interactive: true)
        }
        .buttonStyle(PressAnimationStyle())
    }

    // MARK: - التسميع الصوتي

    private var voiceCard: some View {
        VStack(spacing: 16) {
            if speech.authState == .denied {
                VStack(spacing: 10) {
                    Image(systemName: "mic.slash.fill")
                        .font(.largeTitle)
                        .foregroundStyle(NoorTheme.gold)
                    Text("التسميع الصوتي يحتاج إذن الميكروفون والتعرف على الصوت.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                    Text("فعّله من: الإعدادات ← نور ← الميكروفون والتعرف على الصوت.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                    Button("طلب الإذن مرة أخرى") {
                        speech.requestAuthorization()
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(NoorTheme.gold)
                    .buttonStyle(PressAnimationStyle())
                }
            } else {
                Button {
                    toggleRecording()
                } label: {
                    ZStack {
                        if speech.isRecording {
                            Circle()
                                .stroke(NoorTheme.gold.opacity(0.55), lineWidth: 3)
                                .frame(width: 118, height: 118)
                                .scaleEffect(pulsing ? 1.18 : 1.0)
                                .opacity(pulsing ? 0.25 : 0.9)
                                .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true),
                                           value: pulsing)
                        }
                        Circle()
                            .fill(speech.isRecording
                                  ? AnyShapeStyle(Color.red.opacity(0.85))
                                  : AnyShapeStyle(NoorTheme.goldGradient))
                            .frame(width: 96, height: 96)
                            .shadow(color: NoorTheme.gold.opacity(0.45), radius: 18, y: 8)
                        Image(systemName: speech.isRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 40, weight: .semibold))
                            .foregroundStyle(speech.isRecording ? .white : .black)
                    }
                }
                .buttonStyle(PressAnimationStyle())

                Text(speech.isRecording ? "جاري الاستماع… سمّع الآية ثم اضغط إنهاء" : "اضغط الميكروفون وسمّع الآية بصوتك")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)

                if speech.isRecording || !speech.transcript.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("النص أمامك — الصحيح بالأخضر والخطأ بالأحمر", systemImage: "text.book.closed.fill")
                            .font(.caption.bold())
                            .foregroundStyle(NoorTheme.gold)

                        Text(liveAyahText)
                            .font(.system(size: store.fontSize + 2, design: .serif))
                            .lineSpacing(12)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if liveState.hasError && speech.isRecording {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                Text(nextExpectedWord.isEmpty
                                     ? "انتبه، في خطأ في القراءة"
                                     : "انتبه، في خطأ — الكلمة الصحيحة: «\(nextExpectedWord)»")
                                    .font(.subheadline.bold())
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.red.opacity(0.85),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        if !speech.transcript.isEmpty {
                            Divider().overlay(Color.white.opacity(0.15))
                            Label("ما سمعه نور منك", systemImage: "waveform")
                                .font(.caption.bold())
                                .foregroundStyle(NoorTheme.gold)
                            Text(liveTranscriptText)
                                .font(.system(size: store.fontSize, design: .serif))
                                .lineSpacing(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.07),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(liveState.hasError && speech.isRecording
                                    ? Color.red.opacity(0.9) : Color.clear, lineWidth: 2)
                    )
                    .sensoryFeedback(.error, trigger: liveState.errorCount)
                }

                if let error = speech.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red.opacity(0.9))
                        .multilineTextAlignment(.center)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .glassCard(cornerRadius: 26)
    }

    private func toggleRecording() {
        if speech.isRecording {
            speech.stop()
            pulsing = false
            evaluate()
        } else {
            result = nil
            revealed = false
            if speech.authState == .unknown {
                speech.requestAuthorization()
            }
            speech.start()
            pulsing = true
        }
    }

    // MARK: - النتيجة

    private func resultCard(_ result: ReciteResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(result.verdict, systemImage: result.accuracy >= 90 ? "star.fill" : "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundStyle(result.accuracy >= 70 ? NoorTheme.emerald : NoorTheme.gold)
                Spacer()
                Text("\(result.accuracy)٪")
                    .font(.title2.bold())
                    .foregroundStyle(NoorTheme.gold)
            }

            Text(result.coloredAyah)
                .font(.system(size: store.fontSize, design: .serif))
                .lineSpacing(12)

            Text("الكلمات الصحيحة بالأخضر، وما فاتك أو أخطأت فيه بالأحمر.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))

            Button {
                withAnimation(.snappy) {
                    self.result = nil
                    revealed = false
                }
            } label: {
                Label("إعادة المحاولة", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.bold())
                    .foregroundStyle(NoorTheme.gold)
            }
            .buttonStyle(PressAnimationStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .glassCard(cornerRadius: 24)
    }

    private func evaluate() {
        let spoken = ArabicNormalizer.words(speech.transcript)
        guard !spoken.isEmpty else { return }
        let ayahWords = currentText.split(separator: " ").map(String.init)
        let normalizedAyah = ayahWords.map { ArabicNormalizer.normalize($0) }

        // مطابقة كلمة بكلمة مع السماح بتجاوز كلمات زائدة في الكلام
        var matched = [Bool](repeating: false, count: ayahWords.count)
        var spokenIndex = 0
        for index in normalizedAyah.indices {
            var lookahead = spokenIndex
            while lookahead < spoken.count && lookahead < spokenIndex + 3 {
                if spoken[lookahead] == normalizedAyah[index] {
                    matched[index] = true
                    spokenIndex = lookahead + 1
                    break
                }
                lookahead += 1
            }
        }

        let correct = matched.filter { $0 }.count
        let accuracy = ayahWords.isEmpty ? 0 : Int(Double(correct) / Double(ayahWords.count) * 100)

        var colored = AttributedString()
        for (index, word) in ayahWords.enumerated() {
            var piece = AttributedString(word)
            piece.foregroundColor = matched[index] ? Color.green : Color.red.opacity(0.9)
            colored += piece
            if index < ayahWords.count - 1 {
                colored += AttributedString(" ")
            }
        }

        let verdict: String
        if accuracy >= 90 {
            verdict = "ممتاز، بارك الله فيك"
        } else if accuracy >= 70 {
            verdict = "جيد، واصل التثبيت"
        } else {
            verdict = "حاول مرة أخرى"
        }

        withAnimation(.snappy) {
            result = ReciteResult(accuracy: accuracy, verdict: verdict, coloredAyah: colored)
            revealed = true
        }
    }

    // MARK: - أزرار الإجابة

    private var answerButtons: some View {
        HStack(spacing: 14) {
            Button {
                answer(correct: true)
            } label: {
                Label("حفظتها", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(NoorTheme.goldGradient, in: Capsule())
            }
            .buttonStyle(PressAnimationStyle())

            Button {
                answer(correct: false)
            } label: {
                Label("لسه", systemImage: "arrow.counterclockwise")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.white.opacity(0.12), in: Capsule())
                    .overlay(Capsule().stroke(NoorTheme.gold.opacity(0.5), lineWidth: 1))
            }
            .buttonStyle(PressAnimationStyle())
        }
    }

    private var scoreCard: some View {
        HStack(spacing: 24) {
            VStack(spacing: 4) {
                Text("\(correctCount)")
                    .font(.title2.bold())
                    .foregroundStyle(NoorTheme.emerald)
                Text("صحيحة")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
            }
            VStack(spacing: 4) {
                Text("\(answeredCount)")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("إجمالي الجلسة")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
            if answeredCount > 0 {
                Text("\(Int(Double(correctCount) / Double(answeredCount) * 100))٪")
                    .font(.title.bold())
                    .foregroundStyle(NoorTheme.gold)
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 24)
    }

    private func answer(correct: Bool) {
        speech.stop()
        pulsing = false
        answeredCount += 1
        if correct {
            correctCount += 1
            store.markMemorized(surah: surah.n, ayah: ayahIndex + 1)
        } else {
            store.unmark(surah: surah.n, ayah: ayahIndex + 1)
        }
        withAnimation(.snappy) {
            revealed = false
            result = nil
            if ayahIndex + 1 < surah.ayahCount {
                ayahIndex += 1
            } else if surahNumber < 114 {
                surahNumber += 1
                ayahIndex = 0
            } else {
                ayahIndex = 0
            }
        }
    }
}

struct ReciteResult {
    let accuracy: Int
    let verdict: String
    let coloredAyah: AttributedString
}

/// تطبيع النص العربي للمقارنة: إزالة التشكيل وتوحيد الحروف المتشابهة.
enum ArabicNormalizer {
    static func normalize(_ text: String) -> String {
        var result = ""
        for scalar in text.unicodeScalars {
            let value = scalar.value
            // التشكيل وعلامات الضبط القرآنية
            if (0x064B...0x065F).contains(value) || value == 0x0670
                || (0x06D6...0x06ED).contains(value) || value == 0x0640 {
                continue
            }
            switch scalar {
            case "إ", "أ", "آ", "ٱ":
                result.append("ا")
            case "ة":
                result.append("ه")
            case "ى":
                result.append("ي")
            case "ؤ":
                result.append("و")
            case "ئ":
                result.append("ي")
            default:
                if CharacterSet.alphanumerics.contains(scalar) {
                    result.unicodeScalars.append(scalar)
                }
            }
        }
        return result
    }

    static func words(_ text: String) -> [String] {
        text.split(separator: " ")
            .map { normalize(String($0)) }
            .filter { !$0.isEmpty }
    }
}
