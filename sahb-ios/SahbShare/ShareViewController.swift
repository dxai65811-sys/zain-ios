import UIKit
import UniformTypeIdentifiers

class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        let label = UILabel()
        label.text = "جارٍ الحفظ في سحب…"
        label.textColor = .white
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
        extract()
    }
    func finish() {
        extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
    }
    func save(_ s: String) {
        guard let defaults = UserDefaults(suiteName: "group.com.dx.sahb") else { return }
        var arr = defaults.stringArray(forKey: "sharedURLs") ?? []
        arr.append(s)
        defaults.set(arr, forKey: "sharedURLs")
    }
    func extract() {
        guard let item = extensionContext?.inputItems.first as? NSExtensionItem,
              let providers = item.attachments, !providers.isEmpty else { finish(); return }
        var remaining = providers.count
        func done() { remaining -= 1; if remaining <= 0 { DispatchQueue.main.async { self.finish() } } }
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { [weak self] value, _ in
                    if let url = value as? URL { self?.save(url.absoluteString) }
                    done()
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { [weak self] value, _ in
                    if let text = value as? String,
                       let range = text.range(of: #"https?://[^\s]+"#, options: .regularExpression) {
                        self?.save(String(text[range]))
                    }
                    done()
                }
            } else { done() }
        }
    }
}
