import SwiftUI
import AVFoundation

// 对应 Android MainActivity / HomeScreen（Jetpack Compose）。
struct HomeView: View {
    @StateObject private var toast = ToastCenter()

    @State private var videos: [VideoItem] = []
    @State private var goRecord = false
    @State private var pendingDelete: VideoItem?
    @State private var showDeleteConfirm = false

    var body: some View {
        VStack(spacing: 0) {

            // 「开始」按钮：水平居中，上下外边距 20（对应 activity_main 的 Button）
            Button("开始") {
                requestPermissionsThenRecord()
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)

            // 「录制列表」标题：仅在有录像时显示（对应 visibility=gone -> 有数据才显示）
            if !videos.isEmpty {
                HStack {
                    Text("录制列表")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                    Spacer()
                }

                List {
                    ForEach(videos) { item in
                        NavigationLink(value: item) {
                            HStack {
                                Image(systemName: "play.circle.fill")
                                    .foregroundColor(.accentColor)
                                Text(item.duration)
                                    .foregroundColor(.primary)
                                Spacer()
                            }
                        }
                        // 左滑出现「删除」（红色），点后二次确认，防误删
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                pendingDelete = item
                                showDeleteConfirm = true
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
            } else {
                Spacer()
            }
        }
        .padding(.horizontal, 15)
        .background(Color.white.ignoresSafeArea())
        .toast(toast)
        // 进入页面时刷新列表（对应 Lifecycle.ON_RESUME 刷新 videoList）
        .onAppear { videos = VideoStore.listVideos() }
        .navigationDestination(isPresented: $goRecord) {
            RecordView()
        }
        .navigationDestination(for: VideoItem.self) { item in
            PlayerView(url: item.url)
        }
        // Android 原应用没有顶部标题栏，这里也隐藏，保持一致并避免遮挡
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog("删除这个录像?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                if let item = pendingDelete { performDelete(item) }
            }
            Button("取消", role: .cancel) { pendingDelete = nil }
        }
    }

    private func performDelete(_ item: VideoItem) {
        VideoStore.delete(item)
        videos = VideoStore.listVideos()
        pendingDelete = nil
        toast.show("已删除")
    }

    // 对应 hasPermissions + permissionsLauncher：相机 + 麦克风权限。
    private func requestPermissionsThenRecord() {
        requestAccess(.video) { camOK in
            requestAccess(.audio) { micOK in
                DispatchQueue.main.async {
                    if camOK && micOK {
                        goRecord = true
                    } else {
                        toast.show("请打开相机和录音权限")
                    }
                }
            }
        }
    }

    private func requestAccess(_ type: AVMediaType, completion: @escaping (Bool) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: type) {
        case .authorized:
            completion(true)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: type) { completion($0) }
        default:
            completion(false)
        }
    }
}
