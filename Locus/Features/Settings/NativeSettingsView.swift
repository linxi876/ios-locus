import SwiftUI
import UniformTypeIdentifiers

struct NativeSettingsView: View {
    @EnvironmentObject private var session: SpoofSession
    @EnvironmentObject private var pairing: PairingStore
    @Environment(\.dismiss) private var dismiss

    @State private var showPair = false
    @State private var showImporter = false
    @State private var vpnConnected = LocalDevVPN.isConnected

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    card("地图源") {
                        Picker("地图源", selection: $session.mapStyleIndex) {
                            Text("矢量").tag(0)
                            Text("卫星").tag(1)
                            Text("卫星 + 地名").tag(2)
                        }
                        .pickerStyle(.segmented)
                    }

                    card("设备配对") {
                        HStack {
                            Circle()
                                .fill(pairing.hasPairingFile ? Color.green : Color.orange)
                                .frame(width: 8, height: 8)
                            Text(pairing.hasPairingFile ? "已配对" : "未配对")
                            Spacer()
                        }
                        Button("配对这台 iPhone（6 位码）") {
                            showPair = true
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(LocusTheme.accent)

                        Button("导入 RPPairing 文件（iOS 18–26）") {
                            showImporter = true
                        }
                        .buttonStyle(.bordered)

                        if pairing.hasPairingFile {
                            Button("删除配对文件", role: .destructive) {
                                try? pairing.removePairing()
                            }
                            .buttonStyle(.bordered)
                        }
                    }

                    card("本机回环隧道") {
                        HStack {
                            Text("LocalDevVPN")
                            Spacer()
                            Text(vpnConnected ? "已连接" : "未连接")
                                .foregroundStyle(vpnConnected ? .green : .orange)
                        }
                        Text("iOS 上需要 LocalDevVPN 提供本机回环隧道（默认 10.7.0.1）。没有它无法连接定位服务。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button("打开 / 安装 LocalDevVPN") {
                            LocalDevVPN.openOrInstall()
                        }
                        .buttonStyle(.bordered)
                    }

                    card("关于") {
                        Text("定位模拟")
                            .font(.headline)
                        Text("版本 1.0.0")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("本机独立模拟位置，不依赖电脑。首次使用需要在设置里完成本机配对，并连接 LocalDevVPN。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(20)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(isPresented: $showPair) {
                NativePairView()
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: PairingStore.supportedTypes,
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    try? pairing.importPairing(from: url)
                }
            }
            .onAppear { vpnConnected = LocalDevVPN.isConnected }
        }
        .preferredColorScheme(.dark)
    }

    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .nativeGlass()
    }
}
