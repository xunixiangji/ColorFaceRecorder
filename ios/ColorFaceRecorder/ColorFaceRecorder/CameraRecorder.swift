import AVFoundation
import Photos
import UIKit

// 对应 Android TakeVideoActivity 的相机部分：
// 前置摄像头、最高画质录像、录完保存到 videos 目录并复制进系统相册。
final class CameraRecorder: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {

    let session = AVCaptureSession()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")

    @Published private(set) var isRecording = false

    /// 用户主动取消（点了"是否要退出?-确定"）时为 true：录像文件将被删除、不入相册。
    var isCancelled = false

    private var finalURL: URL?
    private var tempURL: URL?

    /// onFinish(成功?, 错误信息?) —— 对应 Android VideoRecordEvent.Finalize 回调。
    var onFinish: ((Bool, String?) -> Void)?

    // MARK: - 会话配置

    func configure() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .high   // 对应 Quality.HIGHEST

            // 前置摄像头（对应 DEFAULT_FRONT_CAMERA）
            if let cam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
               let camInput = try? AVCaptureDeviceInput(device: cam),
               self.session.canAddInput(camInput) {
                self.session.addInput(camInput)
            }
            // 麦克风（对应 RECORD_AUDIO）
            if let mic = AVCaptureDevice.default(for: .audio),
               let micInput = try? AVCaptureDeviceInput(device: mic),
               self.session.canAddInput(micInput) {
                self.session.addInput(micInput)
            }
            if self.session.canAddOutput(self.movieOutput) {
                self.session.addOutput(self.movieOutput)
            }
            self.session.commitConfiguration()
            self.session.startRunning()
        }
    }

    func stopSession() {
        sessionQueue.async { [weak self] in
            if self?.session.isRunning == true { self?.session.stopRunning() }
        }
    }

    // MARK: - 录制（对应 startRecording / stopRecording）

    func startRecording() {
        guard !movieOutput.isRecording else { return }
        isCancelled = false
        let mov = FileManager.default.temporaryDirectory
            .appendingPathComponent("rec_\(Int(Date().timeIntervalSince1970 * 1000)).mov")
        tempURL = mov
        finalURL = VideoStore.newVideoURL()
        movieOutput.startRecording(to: mov, recordingDelegate: self)
        DispatchQueue.main.async { self.isRecording = true }
    }

    func stopRecording() {
        guard movieOutput.isRecording else { return }
        movieOutput.stopRecording()
        DispatchQueue.main.async { self.isRecording = false }
    }

    // MARK: - AVCaptureFileOutputRecordingDelegate

    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {

        if let error = error {
            try? FileManager.default.removeItem(at: outputFileURL)
            DispatchQueue.main.async { self.onFinish?(false, "\(error.localizedDescription)") }
            return
        }

        // 用户取消：删除临时文件，不保存（对应 Android isCancelled 分支）。
        if isCancelled {
            try? FileManager.default.removeItem(at: outputFileURL)
            DispatchQueue.main.async { self.onFinish?(true, nil) }
            return
        }

        guard let dest = finalURL else {
            DispatchQueue.main.async { self.onFinish?(false, "目标路径无效") }
            return
        }

        // .mov 转封装为 .mp4（Android 端保存的是 .mp4）。
        exportToMP4(source: outputFileURL, dest: dest) { [weak self] ok, msg in
            try? FileManager.default.removeItem(at: outputFileURL)
            guard let self = self else { return }
            if ok {
                self.saveToPhotos(dest)   // 对应 Android saveVideoToGallery
                DispatchQueue.main.async { self.onFinish?(true, nil) }
            } else {
                DispatchQueue.main.async { self.onFinish?(false, msg) }
            }
        }
    }

    private func exportToMP4(source: URL, dest: URL, completion: @escaping (Bool, String?) -> Void) {
        try? FileManager.default.removeItem(at: dest)
        let asset = AVURLAsset(url: source)
        guard let export = AVAssetExportSession(asset: asset,
                                                presetName: AVAssetExportPresetHighestQuality) else {
            completion(false, "无法创建导出会话")
            return
        }
        export.outputURL = dest
        export.outputFileType = .mp4
        export.shouldOptimizeForNetworkUse = true
        export.exportAsynchronously {
            switch export.status {
            case .completed: completion(true, nil)
            default:         completion(false, export.error?.localizedDescription ?? "导出失败")
            }
        }
    }

    /// 复制进系统相册（iOS 等价于 Android 的 MediaStore Movies/）。
    private func saveToPhotos(_ url: URL) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return }
            PHPhotoLibrary.shared().performChanges {
                PHAssetCreationRequest.creationRequestForAssetFromVideo(atFileURL: url)
            } completionHandler: { _, _ in }
        }
    }
}
