import SwiftUI

struct NativePairView: View {
    @EnvironmentObject private var pairing: PairingStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var host = PairOnDeviceService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    card {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("连接这台 iPhone")
                                .font(.title2.bold())
                            Text("这是 iOS 27 的本机配对方式，不需要电脑。请先安装并连接 LocalDevVPN。")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("操作步骤").font(.headline)
                            step("1", "点下方「开始配对」，允许本地网络和通知权限")
                            step("2", "打开 iPhone 设置 → 隐私与安全性 → 开发者模式")
                            step("3", "点「Pair with 定位模拟」→ 输入锁屏密码")
                            step("4", "输入本页显示的 6 位码")
                        }
                    }

                    card {
                        VStack(spacing: 12) {
                            switch host.phase {
                            case .idle:
                                Text("准备就绪").font(.headline)
                            case .advertising:
                                Text("正在广播，等待 iPhone 连接…")
                                    .foregroundStyle(.secondary)
                            case .deviceConnected:
                                Text("设备已连接，正在生成配对码…")
                                    .foregroundStyle(.secondary)
                            case .awaitingPIN(let value):
                                Text("配对码").font(.headline)
                                Text(value)
                                    .font(.system(size: 42, weight: .bold, design: .monospaced))
                                    .foregroundStyle(LocusTheme.accent)
                            case .succeeded:
                                Label("配对成功", systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                    .font(.headline)
                            case .failed(let message):
                                Text("配对失败：\(message)")
                                    .foregroundStyle(.red)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }

                    if let pin = host.pin {
                        Text("请在 iPhone 上输入：\(pin)")
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity)
                    }

                    Button {
                        if host.isBusy {
                            host.resetToIdle()
                        } else {
                            host.start(pairingStore: pairing)
                        }
                    } label: {
                        Text(host.isBusy ? "停止配对" : "开始配对")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(LocusTheme.accent)
                }
                .padding(20)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("配对这台 iPhone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        host.resetToIdle()
                        dismiss()
                    }
                }
            }
            .onChange(of: host.phase) { _, phase in
                if case .succeeded = phase {
                    pairing.refresh()
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .nativeGlass()
    }

    private func step(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.caption.bold())
                .foregroundStyle(.black)
                .frame(width: 22, height: 22)
                .background(LocusTheme.accent, in: Circle())
            Text(text).font(.subheadline)
        }
    }
}
