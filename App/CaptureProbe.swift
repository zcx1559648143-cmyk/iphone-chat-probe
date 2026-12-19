import Combine
import CoreMedia
import CoreGraphics
import CoreVideo
import ScreenCaptureKit
import Vision

@MainActor
final class CaptureProbe: NSObject, ObservableObject, SCContentSharingPickerObserver,
                          SCStreamOutput, SCStreamDelegate {
    @Published var running = false
    @Published var busy = false
    @Published var status = "尚未开始。此版本只验证识别与输入法，不生成 AI 建议。"
    @Published var preview = ""
    @Published var frames = 0
    @Published var changes = 0

    private let picker = SCContentSharingPicker.shared
    private var stream: SCStream?
    private var session = UUID()
    private var lastFrame: TimeInterval = 0
    private var previousText = ""

    override init() {
        super.init()
        picker.add(self)
    }

    func presentPicker() {
        guard !running && !busy else { return }
        guard ProbeStore.fileURL != nil else {
            status = "共享容器不可用：免费签名是否保留 App Groups 尚需确认。"
            return
        }
        busy = true
        picker.isActive = true
        picker.present()
    }

    private func start(filter: SCContentFilter) async {
        await stop()
        busy = true
        session = UUID()
        frames = 0
        changes = 0
        previousText = ""
        lastFrame = 0
        let activeSession = session
        let config = SCStreamConfiguration()
        config.width = 1170
        config.height = 2532
        config.preservesAspectRatio = true
        config.scalesToFit = true
        config.minimumFrameInterval = CMTime(seconds: 1, preferredTimescale: 600)
        config.queueDepth = 3
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.capturesAudio = false
        config.captureMicrophone = false
        let next = SCStream(filter: filter, configuration: config, delegate: self)
        do {
            try next.addStreamOutput(self, type: .screen, sampleHandlerQueue: .main)
            stream = next
            try await next.startCapture()
            guard session == activeSession, stream === next else {
                try? await next.stopCapture()
                return
            }
            running = true
            busy = false
            picker.isActive = true
            status = "共享已开始：回微信文件传输助手检查，再切换聊天验证键盘。"
            try publish(text: "")
        } catch {
            if session == activeSession {
                await stop()
                status = "无法开始采集：\(error.localizedDescription)"
            }
        }
    }

    func stop() async {
        session = UUID() // Invalidates any start operation suspended in startCapture.
        let old = stream
        stream = nil
        running = false
        busy = false
        preview = ""
        previousText = ""
        picker.isActive = false
        do { try publish(text: "") }
        catch { status = "共享已停，但共享容器不可写。" }
        try? await old?.stopCapture()
        status = "已停止，当前文字已清空。"
    }

    private func publish(text: String) throws {
        try ProbeStore.write(ProbeSnapshot(session: session, updated: Date(), running: running,
                                           frameCount: frames, changeCount: changes, text: text))
    }

    private func consume(_ buffer: CMSampleBuffer, from source: SCStream) {
        guard running, stream === source, CMSampleBufferIsValid(buffer),
              let image = CMSampleBufferGetImageBuffer(buffer) else { return }
        let now = Date.timeIntervalSinceReferenceDate
        guard now - lastFrame >= 0.9 else { return }
        lastFrame = now
        // This probe supports portrait only; never rotate an unverified crop.
        guard CVPixelBufferGetHeight(image) > CVPixelBufferGetWidth(image) else {
            preview = ""
            try? publish(text: "")
            status = "请保持竖屏"
            return
        }
        autoreleasepool {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["zh-Hans", "en-US"]
            request.usesLanguageCorrection = false
            // Vision coordinates start at bottom-left. Exclude status bar and lower keyboard.
            request.regionOfInterest = CGRect(x: 0.02, y: 0.38, width: 0.96, height: 0.49)
            do {
                try VNImageRequestHandler(cvPixelBuffer: image, orientation: .up).perform([request])
                let lines = (request.results ?? []).filter { $0.confidence >= 0.4 }
                    .sorted {
                        if abs($0.boundingBox.midY - $1.boundingBox.midY) > 0.012 {
                            return $0.boundingBox.midY > $1.boundingBox.midY
                        }
                        return $0.boundingBox.minX < $1.boundingBox.minX
                    }
                    .prefix(40).compactMap { $0.topCandidates(1).first?.string }
                let text = ProbeStore.redact(lines.joined(separator: "\n"))
                frames += 1
                if text != previousText {
                    changes += 1
                    previousText = text
                }
                preview = text
                try publish(text: text)
                status = "本地识别中；未调用 AI、未上传画面。"
            } catch {
                preview = ""
                try? publish(text: "")
                status = "识别或共享写入失败：\(error.localizedDescription)"
            }
        }
    }

    nonisolated func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
                            of type: SCStreamOutputType) {
        guard type == .screen else { return }
        // addStreamOutput explicitly uses .main, so this callback has a main-queue contract.
        MainActor.assumeIsolated { self.consume(sampleBuffer, from: stream) }
    }

    nonisolated func stream(_ stream: SCStream, didStopWithError error: Error) {
        Task { @MainActor in
            guard self.stream === stream else { return }
            await self.stop()
            self.status = "系统已结束共享：\(error.localizedDescription)"
        }
    }

    nonisolated func contentSharingPicker(_ picker: SCContentSharingPicker,
                                         didUpdateWith filter: SCContentFilter, for stream: SCStream?) {
        Task { @MainActor in await self.start(filter: filter) }
    }

    nonisolated func contentSharingPicker(_ picker: SCContentSharingPicker, didCancelFor stream: SCStream?) {
        Task { @MainActor in
            self.busy = false
            if !self.running { self.status = "已取消共享" }
        }
    }

    nonisolated func contentSharingPickerStartDidFailWithError(_ error: Error) {
        Task { @MainActor in
            self.busy = false
            self.status = "共享选择器失败：\(error.localizedDescription)"
        }
    }
}
