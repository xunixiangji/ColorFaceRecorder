import SwiftUI

// 对应 Android TakeVideoActivity：全屏循环变色 + 圆形前置预览 + 录制/停止/返回。
struct RecordView: View {
    @Environment(\.dismiss) private var dismiss

    @StateObject private var recorder = CameraRecorder()
    @StateObject private var toast = ToastCenter()

    // 4 种颜色，每 1 秒切换一次（与 Android myColors 完全一致）。
    private let colors: [Color] = [
        Color(hex: 0xE7478D),  // 粉
        Color(hex: 0x2EB346),  // 绿
        Color(hex: 0xE9CA21),  // 黄
        Color(hex: 0x3E1CC0)   // 紫
    ]
    @State private var colorIndex = 0
    @State private var showExitConfirm = false
    @State private var previousBrightness: CGFloat = UIScreen.main.brightness

    private let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            // flBg：全屏变色背景
            colors[colorIndex % colors.count]
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer().frame(height: 120)

                Text("变光中，请保持正脸对框")
                    .font(.system(size: 20))
                    .foregroundColor(.white)
                    .padding(.bottom, 20)

                // 250x250 圆形摄像头预览 + 圆环（对应 PreviewView + 圆形 frame 叠层）
                ZStack {
                    CameraPreview(session: recorder.session)
                        .frame(width: 250, height: 250)
                        .clipShape(Circle())
                    Circle()
                        .stroke(Color.white, lineWidth: 3)
                        .frame(width: 250, height: 250)
                }

                HStack(spacing: 24) {
                    Button("开始录制") { startRecording() }
                        .buttonStyle(.borderedProminent)
                    Button("停止录制") { stopRecording() }
                        .buttonStyle(.borderedProminent)
                }
                .padding(.top, 40)

                Spacer()
            }

            // 左上返回按钮（44x44），对应 flBack + 返回箭头
            VStack {
                HStack {
                    Button {
                        showExitConfirm = true
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 56, height: 56)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                Spacer()
            }
            .zIndex(10)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toast(toast)
        .onReceive(timer) { _ in
            colorIndex = (colorIndex + 1) % colors.count
        }
        .onAppear {
            previousBrightness = UIScreen.main.brightness
            UIScreen.main.brightness = 1.0          // 强制最大亮度（对应 setMaxWindowBrightness）
            UIApplication.shared.isIdleTimerDisabled = true
            recorder.onFinish = handleFinish
            recorder.configure()
        }
        .onDisappear {
            UIScreen.main.brightness = previousBrightness
            UIApplication.shared.isIdleTimerDisabled = false
            recorder.stopSession()
        }
        // 对应 AlertDialog "是否要退出?" 确定/取消
        .alert("是否要退出?", isPresented: $showExitConfirm) {
            Button("取消", role: .cancel) {}
            Button("确定", role: .destructive) {
                recorder.isCancelled = true
                recorder.stopRecording()
                dismiss()
            }
        }
    }

    private func startRecording() {
        guard !recorder.isRecording else { return }
        recorder.startRecording()
        toast.show("开始录制")
    }

    private func stopRecording() {
        guard recorder.isRecording else { return }
        recorder.stopRecording()
        toast.show("停止录制")
    }

    private func handleFinish(_ success: Bool, _ message: String?) {
        if success {
            if !recorder.isCancelled { toast.show("录制成功") }
        } else {
            toast.show("录制失败：\(message ?? "")")
        }
    }
}

extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
