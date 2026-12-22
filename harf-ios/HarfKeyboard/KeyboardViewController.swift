import UIKit
import Speech
import AVFoundation

final class KeyboardViewController: UIInputViewController, UIInputViewAudioFeedback {

    var enableInputClicksWhenVisible: Bool { true }

    private enum Mode { case arabic, english, symbols, emoji, clipboard, shortcuts }
    private var mode: Mode = .arabic
    private var lastTextMode: Mode = .arabic
    private var shifted = false
    private var capsLock = false
    private var theme: HarfTheme { HarfThemes.theme(id: HarfSettings.themeId) }

    private let rootStack = UIStackView()
    private let suggestionBar = UIStackView()
    private var suggestionButtons: [UIButton] = []
    private var clipboardHistory: [String] = []

    // Voice
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "ar-SA"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private var isRecording = false
    private var voiceTranscript = ""
    private weak var micButton: UIButton?

    private var deleteTimer: Timer?
    private var heightConstraint: NSLayoutConstraint?

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(hex: theme.background)
        rootStack.axis = .vertical
        rootStack.spacing = 6
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(rootStack)
        NSLayoutConstraint.activate([
            rootStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            rootStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            rootStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            rootStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -4),
        ])
        let height = view.heightAnchor.constraint(equalToConstant: 300)
        height.priority = UILayoutPriority(999)
        height.isActive = true
        heightConstraint = height
        rebuild()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = UIColor(hex: theme.background)
        rebuild()
    }

    // MARK: Layout building

    private func rebuild() {
        for sub in rootStack.arrangedSubviews {
            rootStack.removeArrangedSubview(sub)
            sub.removeFromSuperview()
        }
        suggestionButtons = []
        rootStack.addArrangedSubview(makeSuggestionBar())
        switch mode {
        case .emoji:
            rootStack.addArrangedSubview(makeEmojiPanel())
            rootStack.addArrangedSubview(makeBottomRow())
        case .clipboard:
            rootStack.addArrangedSubview(makeClipboardPanel())
            rootStack.addArrangedSubview(makeBottomRow())
        case .shortcuts:
            rootStack.addArrangedSubview(makeShortcutsPanel())
            rootStack.addArrangedSubview(makeBottomRow())
        case .arabic, .english, .symbols:
            if HarfSettings.numberRow && mode != .symbols {
                rootStack.addArrangedSubview(makeRow(["١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩", "٠"], numeric: true))
            }
            for row in currentRows() {
                rootStack.addArrangedSubview(makeLetterRow(row))
            }
            rootStack.addArrangedSubview(makeBottomRow())
        }
        updateSuggestions()
        heightConstraint?.constant = mode == .emoji || mode == .clipboard || mode == .shortcuts ? 320 : 300
    }

    private func currentRows() -> [[String]] {
        switch mode {
        case .arabic:
            if shifted {
                return [["َ", "ً", "ُ", "ٌ", "ِ", "ٍ", "ّ", "ْ", "ـ", "ٰ"],
                        ["آ", "أ", "إ", "ؤ", "ئ", "ء", "ة", "ى", "لا", "لآ"],
                        ["ذ", "ٱ", "ٰ", "ٓ", "ٔ", "ٕ", "ٖ", "ٗ", "٘", "ٙ"]]
            }
            return [["ض", "ص", "ث", "ق", "ف", "غ", "ع", "ه", "خ", "ح", "ج", "د"],
                    ["ش", "س", "ي", "ب", "ل", "ا", "ت", "ن", "م", "ك", "ط"],
                    ["ذ", "ئ", "ء", "ؤ", "ر", "لا", "ى", "ة", "و", "ز", "ظ"]]
        case .english:
            let rows = [["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
                        ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
                        ["z", "x", "c", "v", "b", "n", "m"]]
            if shifted || capsLock {
                return rows.map { $0.map { $0.uppercased() } }
            }
            return rows
        case .symbols:
            return [["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
                    ["-", "/", ":", "؛", "(", ")", "£", "&", "@", "\""],
                    [".", ",", "؟", "!", "'", "×", "÷", "+", "=", "%"]]
        default:
            return []
        }
    }

    private func makeSuggestionBar() -> UIView {
        suggestionBar.axis = .horizontal
        suggestionBar.spacing = 6
        suggestionBar.distribution = .fill
        for sub in suggestionBar.arrangedSubviews {
            suggestionBar.removeArrangedSubview(sub)
            sub.removeFromSuperview()
        }
        let mic = toolButton(title: isRecording ? "⏹" : "🎙", action: #selector(micTapped))
        micButton = mic
        suggestionBar.addArrangedSubview(mic)
        for _ in 0..<3 {
            let b = UIButton(type: .system)
            b.titleLabel?.font = keyFont(size: 16)
            b.setTitleColor(UIColor(hex: theme.accent), for: .normal)
            b.backgroundColor = UIColor(hex: theme.key).withAlphaComponent(0.55)
            b.layer.cornerRadius = 10
            b.addTarget(self, action: #selector(suggestionTapped(_:)), for: .touchUpInside)
            b.heightAnchor.constraint(equalToConstant: 38).isActive = true
            suggestionButtons.append(b)
            suggestionBar.addArrangedSubview(b)
        }
        suggestionBar.addArrangedSubview(toolButton(title: "📋", action: #selector(clipboardTapped)))
        suggestionBar.addArrangedSubview(toolButton(title: "⚡", action: #selector(shortcutsTapped)))
        return suggestionBar
    }

    private func toolButton(title: String, action: Selector) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 18)
        b.backgroundColor = UIColor(hex: theme.specialKey).withAlphaComponent(0.8)
        b.layer.cornerRadius = 10
        b.widthAnchor.constraint(equalToConstant: 44).isActive = true
        b.heightAnchor.constraint(equalToConstant: 38).isActive = true
        b.addTarget(self, action: action, for: .touchUpInside)
        return b
    }

    private func keyFont(size: CGFloat) -> UIFont {
        switch HarfSettings.fontChoice {
        case "serif": return UIFont(name: "GeezaPro", size: size) ?? .systemFont(ofSize: size)
        case "bold": return .systemFont(ofSize: size, weight: .bold)
        default: return .systemFont(ofSize: size, weight: .medium)
        }
    }

    private func makeKey(title: String, special: Bool = false, fontSize: CGFloat = 21) -> UIButton {
        let b = UIButton(type: .custom)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = keyFont(size: fontSize)
        b.setTitleColor(UIColor(hex: special ? theme.accent : theme.keyText), for: .normal)
        b.backgroundColor = UIColor(hex: special ? theme.specialKey : theme.key)
            .withAlphaComponent(theme.id == "glass" && !special ? 0.92 : 1)
        b.layer.cornerRadius = theme.cornerRadius
        b.layer.shadowColor = UIColor.black.cgColor
        b.layer.shadowOpacity = theme.isDark ? 0.35 : 0.18
        b.layer.shadowOffset = CGSize(width: 0, height: 1)
        b.layer.shadowRadius = 1
        b.heightAnchor.constraint(equalToConstant: 46).isActive = true
        return b
    }

    private func makeRow(_ keys: [String], numeric: Bool = false) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 5
        stack.distribution = .fillEqually
        let digits = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
        for (i, key) in keys.enumerated() {
            let title = numeric && mode == .english ? digits[i] : key
            let b = makeKey(title: title, fontSize: 17)
            b.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(b)
        }
        return stack
    }

    private func makeLetterRow(_ keys: [String]) -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 5
        stack.distribution = .fill
        let isLast = keys == currentRows().last
        if isLast && mode != .symbols {
            let shift = makeKey(title: capsLock ? "⇪" : "⇧", special: true, fontSize: 18)
            shift.widthAnchor.constraint(equalToConstant: 46).isActive = true
            shift.addTarget(self, action: #selector(shiftTapped), for: .touchUpInside)
            let dbl = UITapGestureRecognizer(target: self, action: #selector(shiftDoubleTapped))
            dbl.numberOfTapsRequired = 2
            shift.addGestureRecognizer(dbl)
            stack.addArrangedSubview(shift)
        }
        for key in keys {
            let b = makeKey(title: key)
            b.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(b)
        }
        if isLast {
            let del = makeKey(title: "⌫", special: true, fontSize: 19)
            del.widthAnchor.constraint(equalToConstant: 46).isActive = true
            del.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
            let long = UILongPressGestureRecognizer(target: self, action: #selector(deleteLongPressed(_:)))
            long.minimumPressDuration = 0.45
            del.addGestureRecognizer(long)
            stack.addArrangedSubview(del)
        }
        // Equal widths for letter keys
        let letterButtons = stack.arrangedSubviews.filter { ($0 as? UIButton)?.currentTitle?.count ?? 0 <= 2 }
        for b in letterButtons.dropFirst() {
            b.widthAnchor.constraint(equalTo: letterButtons[0].widthAnchor).isActive = true
        }
        return stack
    }

    private func makeBottomRow() -> UIView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 5
        stack.distribution = .fill

        let globe = makeKey(title: "🌐", special: true, fontSize: 17)
        globe.widthAnchor.constraint(equalToConstant: 46).isActive = true
        globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        stack.addArrangedSubview(globe)

        let langTitle = (mode == .arabic) ? "EN" : "ع"
        let lang = makeKey(title: langTitle, special: true, fontSize: 16)
        lang.widthAnchor.constraint(equalToConstant: 46).isActive = true
        lang.addTarget(self, action: #selector(languageTapped), for: .touchUpInside)
        stack.addArrangedSubview(lang)

        let symbols = makeKey(title: mode == .symbols ? "حرف" : "١٢٣", special: true, fontSize: 15)
        symbols.widthAnchor.constraint(equalToConstant: 52).isActive = true
        symbols.addTarget(self, action: #selector(symbolsTapped), for: .touchUpInside)
        stack.addArrangedSubview(symbols)

        let emoji = makeKey(title: "😀", special: true, fontSize: 18)
        emoji.widthAnchor.constraint(equalToConstant: 46).isActive = true
        emoji.addTarget(self, action: #selector(emojiTapped), for: .touchUpInside)
        stack.addArrangedSubview(emoji)

        let space = makeKey(title: "حرف", fontSize: 15)
        space.addTarget(self, action: #selector(spaceTapped), for: .touchUpInside)
        stack.addArrangedSubview(space)

        let ret = makeKey(title: "⏎", special: true, fontSize: 18)
        ret.widthAnchor.constraint(equalToConstant: 58).isActive = true
        ret.addTarget(self, action: #selector(returnTapped), for: .touchUpInside)
        stack.addArrangedSubview(ret)
        return stack
    }

    // MARK: Panels

    private func makeEmojiPanel() -> UIView {
        let emojis = ["😀","😂","🥰","😍","😘","😎","🤔","😴","😭","😡","🥳","😇","🤲","🙏","👍","👎","👏","💪","🔥","❤️","💔","💯","✨","🌙","⭐","☀️","🌹","🍀","🎉","🎁","☕","🍰","⚽","🏆","🚗","✈️","🏠","📱","💻","📚","✍️","✅","❌","⚠️","💡","📌","⏰","📅","💰","🛒","🍎","🍕","🍔","🥤","😺","🐶","🦁","🌊","❄️","🌧️"]
        let scroll = UIScrollView()
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 6
        grid.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            grid.topAnchor.constraint(equalTo: scroll.topAnchor),
            grid.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            grid.widthAnchor.constraint(equalTo: scroll.widthAnchor),
        ])
        for chunkStart in stride(from: 0, to: emojis.count, by: 8) {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 6
            row.distribution = .fillEqually
            for emoji in emojis[chunkStart..<min(chunkStart + 8, emojis.count)] {
                let b = makeKey(title: emoji, fontSize: 24)
                b.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
                row.addArrangedSubview(b)
            }
            grid.addArrangedSubview(row)
        }
        scroll.heightAnchor.constraint(equalToConstant: 190).isActive = true
        return scroll
    }

    private func makeClipboardPanel() -> UIView {
        captureClipboard()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6
        if !hasFullAccess {
            stack.addArrangedSubview(panelLabel("فعّل «السماح بالوصول الكامل» من الإعدادات عشان الحافظة تشتغل"))
        } else if clipboardHistory.isEmpty {
            stack.addArrangedSubview(panelLabel("الحافظة فارغة — انسخ أي نص وهيظهر هنا"))
        } else {
            for item in clipboardHistory.prefix(5) {
                let b = makeKey(title: String(item.prefix(42)), fontSize: 15)
                b.contentHorizontalAlignment = .right
                b.titleLabel?.lineBreakMode = .byTruncatingTail
                b.accessibilityValue = item
                b.addTarget(self, action: #selector(clipboardItemTapped(_:)), for: .touchUpInside)
                stack.addArrangedSubview(b)
            }
        }
        stack.heightAnchor.constraint(equalToConstant: 190).isActive = true
        return stack
    }

    private func makeShortcutsPanel() -> UIView {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6
        for shortcut in HarfSettings.shortcuts.prefix(5) {
            let b = makeKey(title: "\(shortcut.code)  ←  \(String(shortcut.text.prefix(30)))", fontSize: 15)
            b.contentHorizontalAlignment = .right
            b.accessibilityValue = shortcut.text
            b.addTarget(self, action: #selector(clipboardItemTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(b)
        }
        stack.heightAnchor.constraint(equalToConstant: 190).isActive = true
        return stack
    }

    private func panelLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = keyFont(size: 15)
        label.textColor = UIColor(hex: theme.keyText)
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }

    private func captureClipboard() {
        guard hasFullAccess, let text = UIPasteboard.general.string, !text.isEmpty else { return }
        clipboardHistory.removeAll(where: { $0 == text })
        clipboardHistory.insert(text, at: 0)
        clipboardHistory = Array(clipboardHistory.prefix(10))
    }

    // MARK: Actions

    private func feedback() {
        if HarfSettings.sound { UIDevice.current.playInputClick() }
        if HarfSettings.haptics {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    @objc private func keyTapped(_ sender: UIButton) {
        guard let title = sender.currentTitle else { return }
        feedback()
        if title == "=" {
            insertEquals()
        } else {
            textDocumentProxy.insertText(title)
        }
        if shifted && !capsLock {
            shifted = false
            rebuild()
            return
        }
        updateSuggestions()
    }

    private func insertEquals() {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let pattern = "[0-9٠-٩+\\-×÷*/(). ]+$"
        if let range = before.range(of: pattern, options: .regularExpression) {
            var expr = String(before[range])
            let arabicDigits: [Character: Character] = ["٠":"0","١":"1","٢":"2","٣":"3","٤":"4","٥":"5","٦":"6","٧":"7","٨":"8","٩":"9"]
            expr = String(expr.map { arabicDigits[$0] ?? $0 })
            if let result = HarfCalculator.evaluate(expr) {
                textDocumentProxy.insertText("=\(result)")
                updateSuggestions()
                return
            }
        }
        textDocumentProxy.insertText("=")
        updateSuggestions()
    }

    @objc private func deleteTapped() {
        feedback()
        textDocumentProxy.deleteBackward()
        updateSuggestions()
    }

    @objc private func deleteLongPressed(_ gesture: UILongPressGestureRecognizer) {
        switch gesture.state {
        case .began:
            deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                self?.textDocumentProxy.deleteBackward()
            }
        case .ended, .cancelled, .failed:
            deleteTimer?.invalidate()
            deleteTimer = nil
            updateSuggestions()
        default:
            break
        }
    }

    @objc private func shiftTapped() {
        feedback()
        if capsLock {
            capsLock = false
            shifted = false
        } else {
            shifted.toggle()
        }
        rebuild()
    }

    @objc private func shiftDoubleTapped() {
        capsLock = true
        shifted = false
        rebuild()
    }

    @objc private func spaceTapped() {
        feedback()
        finishCurrentWord()
        textDocumentProxy.insertText(" ")
        updateSuggestions()
    }

    @objc private func returnTapped() {
        feedback()
        finishCurrentWord()
        textDocumentProxy.insertText("\n")
        updateSuggestions()
    }

    private func currentWord() -> String {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let separators = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ".,!?؟،؛:()\"'"))
        let parts = before.components(separatedBy: separators)
        return parts.last ?? ""
    }

    private func finishCurrentWord() {
        let word = currentWord()
        guard !word.isEmpty else { return }
        // Shortcut expansion
        if let shortcut = HarfSettings.shortcuts.first(where: { $0.code == word }) {
            for _ in word { textDocumentProxy.deleteBackward() }
            textDocumentProxy.insertText(shortcut.text)
            return
        }
        // Franco conversion
        if HarfSettings.franco && mode == .english {
            let converted = FrancoConverter.convert(word)
            if converted != word {
                for _ in word { textDocumentProxy.deleteBackward() }
                textDocumentProxy.insertText(converted)
                HarfSettings.learn(word: converted)
                return
            }
        }
        HarfSettings.learn(word: word)
    }

    @objc private func languageTapped() {
        feedback()
        if mode == .arabic {
            mode = .english
        } else {
            mode = .arabic
        }
        lastTextMode = mode
        shifted = false
        capsLock = false
        rebuild()
    }

    @objc private func symbolsTapped() {
        feedback()
        if mode == .symbols {
            mode = lastTextMode
        } else {
            if mode == .arabic || mode == .english { lastTextMode = mode }
            mode = .symbols
        }
        rebuild()
    }

    @objc private func emojiTapped() {
        feedback()
        if mode == .emoji {
            mode = lastTextMode
        } else {
            if mode == .arabic || mode == .english { lastTextMode = mode }
            mode = .emoji
        }
        rebuild()
    }

    @objc private func clipboardTapped() {
        feedback()
        if mode == .clipboard {
            mode = lastTextMode
        } else {
            if mode == .arabic || mode == .english { lastTextMode = mode }
            mode = .clipboard
        }
        rebuild()
    }

    @objc private func shortcutsTapped() {
        feedback()
        if mode == .shortcuts {
            mode = lastTextMode
        } else {
            if mode == .arabic || mode == .english { lastTextMode = mode }
            mode = .shortcuts
        }
        rebuild()
    }

    @objc private func clipboardItemTapped(_ sender: UIButton) {
        feedback()
        if let text = sender.accessibilityValue {
            textDocumentProxy.insertText(text)
        }
        mode = lastTextMode
        rebuild()
    }

    @objc private func suggestionTapped(_ sender: UIButton) {
        guard let title = sender.currentTitle, !title.isEmpty else { return }
        feedback()
        let word = currentWord()
        for _ in word { textDocumentProxy.deleteBackward() }
        textDocumentProxy.insertText(title + " ")
        HarfSettings.learn(word: title)
        updateSuggestions()
    }

    private func updateSuggestions() {
        let word = currentWord()
        let arabic = mode == .arabic
        let list = HarfDictionary.suggestions(for: word, arabic: arabic)
        for (i, button) in suggestionButtons.enumerated() {
            button.setTitle(i < list.count ? list[i] : nil, for: .normal)
        }
    }

    // MARK: Voice typing

    @objc private func micTapped() {
        feedback()
        if isRecording {
            stopRecording(insert: true)
            return
        }
        guard hasFullAccess else {
            showBarMessage("فعّل الوصول الكامل للصوت")
            return
        }
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if status == .authorized {
                    AVAudioSession.sharedInstance().requestRecordPermission { granted in
                        DispatchQueue.main.async {
                            if granted {
                                self.startRecording()
                            } else {
                                self.showBarMessage("اسمح بالميكروفون من الإعدادات")
                            }
                        }
                    }
                } else {
                    self.showBarMessage("اسمح بالتعرف على الصوت من الإعدادات")
                }
            }
        }
    }

    private func showBarMessage(_ message: String) {
        if let first = suggestionButtons.first {
            first.setTitle(message, for: .normal)
        }
    }

    private func startRecording() {
        let localeId = mode == .english ? "en-US" : "ar-SA"
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId)),
              recognizer.isAvailable else {
            showBarMessage("الصوت غير متاح حاليًا")
            return
        }
        recognitionTask?.cancel()
        recognitionTask = nil
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            showBarMessage("تعذر تشغيل الميكروفون")
            return
        }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        recognitionRequest = request
        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            inputNode.removeTap(onBus: 0)
            showBarMessage("تعذر تشغيل الميكروفون")
            return
        }
        isRecording = true
        voiceTranscript = ""
        micButton?.setTitle("⏹", for: .normal)
        showBarMessage("🎙 بتكلم… اضغط إيقاف")
        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let result = result {
                    self.voiceTranscript = result.bestTranscription.formattedString
                    self.showBarMessage(String(self.voiceTranscript.suffix(28)))
                    if result.isFinal {
                        self.stopRecording(insert: true)
                    }
                }
                if error != nil && self.isRecording {
                    self.stopRecording(insert: true)
                }
            }
        }
    }

    private func stopRecording(insert: Bool) {
        guard isRecording else { return }
        isRecording = false
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
        micButton?.setTitle("🎙", for: .normal)
        if insert && !voiceTranscript.isEmpty {
            textDocumentProxy.insertText(voiceTranscript + " ")
        }
        voiceTranscript = ""
        updateSuggestions()
    }
}
