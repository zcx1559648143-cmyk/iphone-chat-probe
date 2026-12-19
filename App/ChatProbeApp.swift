import SwiftUI

@main
struct ChatProbeApp: App {
    @StateObject private var capture = CaptureProbe()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                Form {
                    Section("仅本地识别验证 · 尚未接入 AI") {
                        Text("先用文件传输助手测试。开始共享后回到微信，查看文字是否持续更新；再切换到“聊天验证键盘”测试填入。")
                        Button("开始屏幕共享") { capture.presentPicker() }
                            .disabled(capture.busy || capture.running)
                        Button("停止并清空识别内容", role: .destructive) {
                            Task { await capture.stop() }
                        }
                        Text(capture.status)
                            .font(.footnote)
                    }
                    Section("输入法验证") {
                        Text("设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 聊天验证。回到微信输入框，长按地球图标切换。")
                        Text("这个版本不调用 AI、不联网，不要求输入法的完全访问权限。测试按钮只填入固定测试文字，由你决定是否发送。")
                    }
                    Section("实时结果") {
                        Text("采样 \(capture.frames) 次 · 文字变化 \(capture.changes) 次")
                        Text(capture.preview.isEmpty ? "等待屏幕画面" : capture.preview)
                            .font(.callout)
                            .textSelection(.enabled)
                    }
                    Section("验证边界") {
                        Text("仅适配 iOS 27 及以上、竖屏。预览是画面文字，不代表已正确识别消息发送人或联系人。当前只保留一份最近文字，停止时清空。")
                        Text("未通过实机验证前，不代表支持持续后台运行、免费签名或微信输入法共享。")
                    }
                }
                .navigationTitle("聊天识别验证")
            }
        }
    }
}
