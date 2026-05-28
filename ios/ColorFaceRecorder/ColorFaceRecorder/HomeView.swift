import SwiftUI
import AVFoundation

struct HomeView: View {
    @StateObject private var toast = ToastCenter()

    @State private var videos: [VideoItem] = []
    @State private var goRecord = false
    @State private var pendingDelete: VideoItem?
    @State private var showDeleteConfirm = false

    var body: some View {
        VStack(spacing: 0) {

            // 隐藏的 NavigationLink 负责跳录制页（iOS 15 兼容写法）
            NavigationLink(isActive: $goRecord) { RecordView() } label: { EmptyView() }
                .hidden()

            Button("开始") {
                requestPermissionsThenRecord()
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)

            if !videos.isEmpty {
                HStack {
                    Text("录制列表")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.black)
                    Spacer()
                }

                List {
                    ForEach(videos) { item in
                        // 直接在行内嵌 NavigationLink（iOS 15 兼容，不用 navigationDestination）
                        NavigationLink(destination: PlayerView(url: item.url)) {
                            HStack {
                                Image(systemName: "play.circle.fill")
                                    .foregroundColor(.accentColor)
                                Text(item.duration)
                                    .foregroundColor(.primary)
                                Spacer()
                            }
                        }
                        // 左滑删除（iOS 15+）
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
        .onAppear { videos = VideoStore.listVideos() }
        .navigationBarHidden(true)   // iOS 15 兼容；替代 .toolbar(.hidden, for: .navigationBar)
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
