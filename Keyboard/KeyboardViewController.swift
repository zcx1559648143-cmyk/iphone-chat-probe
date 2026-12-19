import UIKit

final class KeyboardViewController: UIInputViewController {
    private let statusLabel = UILabel()
    private let preview = UITextView()
    private let testButton = UIButton(type: .system)
    private var timer: Timer?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .secondarySystemBackground
        statusLabel.font = .preferredFont(forTextStyle: .caption1)
        statusLabel.numberOfLines = 2
        preview.isEditable = false
        preview.isSelectable = false
        preview.font = .preferredFont(forTextStyle: .caption1)
        preview.accessibilityLabel = "最近识别的画面文字"
        testButton.setTitle("测试填入：收到，我看一下，稍后回复你。", for: .normal)
        testButton.titleLabel?.numberOfLines = 2
        testButton.addTarget(self, action: #selector(insertTest), for: .touchUpInside)
        let next = UIButton(type: .system)
        next.setTitle("切换输入法 🌐", for: .normal)
        next.addTarget(self, action: #selector(nextKeyboard), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [statusLabel, preview, testButton, next])
        stack.axis = .vertical
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        let height = view.heightAnchor.constraint(equalToConstant: 260)
        height.priority = .defaultHigh
        height.isActive = true
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
            preview.heightAnchor.constraint(greaterThanOrEqualToConstant: 100)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.refresh() }
    }

    override func viewWillDisappear(_ animated: Bool) {
        timer?.invalidate()
        timer = nil
        super.viewWillDisappear(animated)
    }

    private func refresh() {
        guard let snapshot = ProbeStore.read() else {
            statusLabel.text = "未读到共享数据：请先打开验证 App 开始共享。"
            preview.text = "共享权限和签名尚待验证。"
            testButton.isEnabled = false
            return
        }
        testButton.isEnabled = snapshot.usable
        statusLabel.text = snapshot.usable
            ? "实时预览 · \(snapshot.frameCount) 次识别 · 不是 AI 建议"
            : "共享已停、画面暂无文字或数据已过期"
        preview.text = snapshot.usable ? snapshot.text : ""
    }

    @objc private func insertTest() {
        guard ProbeStore.read()?.usable == true else { refresh(); return }
        // Plain text only. No newline, return key, send endpoint, clipboard or keystroke recording.
        textDocumentProxy.insertText("收到，我看一下，稍后回复你。")
    }

    @objc private func nextKeyboard() { advanceToNextInputMode() }
}
