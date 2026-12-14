import MapKit
import SwiftUI

struct NativeRootView: View {
    @EnvironmentObject private var session: SpoofSession
    @EnvironmentObject private var pairing: PairingStore

    @State private var position: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 34.4336, longitude: 113.7074),
            span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
        )
    )
    @State private var tab = 0
    @State private var latText = "34.4336"
    @State private var lonText = "113.7074"
    @State private var routePoints: [CLLocationCoordinate2D] = []
    @State private var routes: [NativeRoute] = []
    @State private var jitterOn = true
    @State private var loopOn = true
    @State private var showSettings = false
    @State private var showSaveRoute = false
    @State private var saveName = ""

    private var mapStyle: MapStyle {
        switch session.mapStyleIndex {
        case 1: return .hybrid(elevation: .realistic)
        case 2: return .imagery(elevation: .realistic)
        default: return .standard(elevation: .realistic)
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            MapReader { proxy in
                Map(position: $position) {
                    if let pin = session.simulated ?? session.pin {
                        Annotation("模拟位置", coordinate: pin) {
                            ZStack {
                                Circle().fill(LocusTheme.accent.opacity(0.25))
                                    .frame(width: 42, height: 42)
                                Circle().fill(LocusTheme.accent)
                                    .frame(width: 16, height: 16)
                                    .overlay(Circle().stroke(.white, lineWidth: 2))
                            }
                        }
                    }
                    if routePoints.count > 1 {
                        MapPolyline(coordinates: routePoints)
                            .stroke(LocusTheme.accent, lineWidth: 5)
                    }
                    ForEach(Array(routePoints.enumerated()), id: \.offset) { index, point in
                        Annotation("", coordinate: point) {
                            Circle()
                                .fill(LocusTheme.accent)
                                .frame(width: 16, height: 16)
                                .overlay(Circle().stroke(.white, lineWidth: 2))
                                .onTapGesture { removeRoutePoint(index) }
                        }
                    }
                }
                .mapStyle(mapStyle)
                .mapControlVisibility(.hidden)
                .onTapGesture { point in
                    guard let coordinate = proxy.convert(point, from: .local) else { return }
                    handleMapTap(coordinate)
                }
            }
            .background(Color.black.ignoresSafeArea())

            topBar
                .padding(.horizontal, 16)
                .padding(.top, 8)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomPanel
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
        }
        .sheet(isPresented: $showSettings) {
            NativeSettingsView()
        }
        .alert("保存轨迹", isPresented: $showSaveRoute) {
            TextField("轨迹名称", text: $saveName)
            Button("保存") { saveRoute() }
            Button("取消", role: .cancel) {}
        }
        .alert("提示", isPresented: Binding(
            get: { session.lastError != nil },
            set: { if !$0 { session.lastError = nil } }
        )) {
            Button("好", role: .cancel) { session.lastError = nil }
        } message: {
            Text(session.lastError ?? "")
        }
        .onAppear {
            routes = NativeRoute.load()
            if routes.isEmpty {
                routes = [.defaultXiaoqu]
                NativeRoute.save(routes)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(statusColor)
                .frame(width: 9, height: 9)
            Text(statusTitle)
                .font(.subheadline.weight(.semibold))
            Spacer()
            if !pairing.hasPairingFile {
                Button("配对") { showSettings = true }
                    .buttonStyle(.borderedProminent)
                    .tint(LocusTheme.accent)
                    .controlSize(.small)
            }
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.body.weight(.semibold))
                    .frame(width: 38, height: 38)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .nativeGlass(22)
    }

    private var statusTitle: String {
        if !pairing.hasPairingFile { return "未配对" }
        if session.isSpoofing { return session.routeActive ? "轨迹运行中" : "模拟中" }
        return "已配对 · 待机"
    }

    private var statusColor: Color {
        if !pairing.hasPairingFile { return .orange }
        return session.isSpoofing ? .green : .gray
    }

    private var bottomPanel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                tabButton("单点定位", index: 0)
                tabButton("轨迹模拟", index: 1)
            }
            if tab == 0 {
                singlePanel
            } else {
                routePanel
            }
        }
        .padding(14)
        .nativeGlass(28)
    }

    private func tabButton(_ title: String, index: Int) -> some View {
        Button {
            tab = index
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tab == index ? .black : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(tab == index ? LocusTheme.accent : Color.white.opacity(0.08))
                )
        }
        .buttonStyle(.plain)
    }

    private var singlePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("在地图上点击选点，或手动输入经纬度")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                TextField("纬度", text: $latText)
                    .keyboardType(.numbersAndPunctuation)
                    .textFieldStyle(.roundedBorder)
                TextField("经度", text: $lonText)
                    .keyboardType(.numbersAndPunctuation)
                    .textFieldStyle(.roundedBorder)
            }
            HStack(spacing: 10) {
                Button("应用定位") { applySingle() }
                    .buttonStyle(.borderedProminent)
                    .tint(LocusTheme.accent)
                    .frame(maxWidth: .infinity)
                Button("重置") { session.stop(pairing: pairing) }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var routePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("在地图上依次点击添加轨迹点（至少 2 个），点蓝点可删除")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Text("已选 \(routePoints.count) 个点")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if session.routeActive {
                    Text("运行中")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(TravelMode.allCases) { mode in
                        Button(mode.title) {
                            session.travelMode = mode
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(session.travelMode == mode ? .black : .primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(session.travelMode == mode ? LocusTheme.accent : Color.white.opacity(0.08))
                        )
                        .buttonStyle(.plain)
                    }
                }
            }
            Toggle("速度浮动 ±20%", isOn: $jitterOn)
                .font(.subheadline)
            Toggle("循环跑圈", isOn: $loopOn)
                .font(.subheadline)
            HStack(spacing: 10) {
                Button(session.routeActive ? "停止轨迹" : "开始轨迹") {
                    if session.routeActive {
                        session.stop(pairing: pairing)
                    } else {
                        startRoute()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(session.routeActive ? .orange : LocusTheme.accent)
                .frame(maxWidth: .infinity)
                Button("保存轨迹") {
                    saveName = "轨迹 " + Self.dateLabel()
                    showSaveRoute = true
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)
                Menu("载入轨迹") {
                    ForEach(routes) { route in
                        Button(route.name) { loadRoute(route) }
                    }
                    if !routes.isEmpty {
                        Divider()
                        ForEach(routes) { route in
                            Button("删除 \(route.name)", role: .destructive) { deleteRoute(route) }
                        }
                    }
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func handleMapTap(_ coordinate: CLLocationCoordinate2D) {
        if tab == 0 {
            session.pin = coordinate
            latText = String(format: "%.6f", coordinate.latitude)
            lonText = String(format: "%.6f", coordinate.longitude)
        } else {
            routePoints.append(coordinate)
        }
    }

    private func removeRoutePoint(_ index: Int) {
        guard routePoints.indices.contains(index) else { return }
        routePoints.remove(at: index)
    }

    private func applySingle() {
        guard let lat = Double(latText), let lon = Double(lonText) else {
            session.lastError = "经纬度格式不对"
            return
        }
        let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
        session.teleport(to: coordinate, pairing: pairing)
    }

    private func startRoute() {
        guard routePoints.count >= 2 else {
            session.lastError = "至少需要两个轨迹点"
            return
        }
        session.followRoute(routePoints, pairing: pairing, loop: loopOn, jitter: jitterOn ? 0.2 : 0.0)
    }

    private func saveRoute() {
        guard routePoints.count >= 2 else {
            session.lastError = "至少需要两个轨迹点"
            return
        }
        let name = saveName.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = name.isEmpty ? "轨迹 " + Self.dateLabel() : name
        let modeIndex = TravelMode.allCases.firstIndex(of: session.travelMode) ?? 2
        routes.append(NativeRoute(
            name: title,
            points: routePoints.map { [$0.latitude, $0.longitude] },
            speedIndex: modeIndex,
            loop: loopOn,
            jitter: jitterOn
        ))
        NativeRoute.save(routes)
    }

    private func loadRoute(_ route: NativeRoute) {
        let coords = route.coordinates
        guard coords.count >= 2 else { return }
        routePoints = coords
        if TravelMode.allCases.indices.contains(route.speedIndex) {
            session.travelMode = TravelMode.allCases[route.speedIndex]
        }
        loopOn = route.loop
        jitterOn = route.jitter
        position = .region(MKCoordinateRegion(
            center: coords[0],
            span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
        ))
    }

    private func deleteRoute(_ route: NativeRoute) {
        routes.removeAll { $0.id == route.id }
        NativeRoute.save(routes)
    }

    private static func dateLabel() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: Date())
    }
}

extension View {
    @ViewBuilder
    func nativeGlass(_ radius: CGFloat = 24) -> some View {
        self
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.55), .white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
            .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
    }
}
