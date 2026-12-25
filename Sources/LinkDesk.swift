import AppKit
import SwiftUI
import Foundation

enum DeviceKind: String, Equatable { case phone, watch, unknown }
struct Device: Identifiable, Equatable {
    let id: String
    let state: String
    let model: String
    var kind: DeviceKind = .unknown
    var isWatch: Bool { kind == .watch }
    var ready: Bool { state == "device" }
    var wireless: Bool { id.contains(":") || id.contains("_adb-tls-connect") }
    var name: String {
        let label = model.replacingOccurrences(of: "_", with: " ")
        return isWatch ? (label.isEmpty ? "Wear OS watch" : "Galaxy Watch / Wear OS · " + label) : (label.isEmpty ? (wireless ? "Wireless Android" : "Android device") : label)
    }
}

enum LinkRules {
    static func deviceKind(_ output: String) -> DeviceKind {
        switch output.trimmingCharacters(in: .whitespacesAndNewlines) {
        case "true": return .watch
        case "false": return .phone
        default: return .unknown
        }
    }
    static func connectedTarget(_ devices: [Device], _ address: String) -> Device? {
        devices.first { $0.ready && $0.id == address }
    }
    static func devices(_ output: String) -> [Device] {
        output.split(separator: "\n").compactMap { line in
            let fields = line.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            guard fields.count >= 2, ["device", "unauthorized", "offline", "recovery", "sideload", "bootloader", "no"].contains(fields[1]), !fields[0].hasPrefix("*"), fields[0] != "List" else { return nil }
            let model = fields.first(where: { $0.hasPrefix("model:") }).map { String($0.dropFirst(6)) } ?? ""
            return Device(id: fields[0], state: fields[1], model: model)
        }
    }
    static func endpoint(_ ip: String, _ port: String) -> String? {
        let octets = ip.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ".", omittingEmptySubsequences: false)
        guard octets.count == 4, octets.allSatisfy({ !$0.isEmpty && $0.count <= 3 && $0.allSatisfy({ $0.isASCII && $0.isNumber }) }),
              let p = Int(port), (1024...65535).contains(p), p != 5555 else { return nil }
        let a = octets.compactMap { Int($0) }
        guard a.count == 4, a.allSatisfy({ (0...255).contains($0) }),
              a[0] == 10 || (a[0] == 172 && (16...31).contains(a[1])) || (a[0] == 192 && a[1] == 168) || (a[0] == 169 && a[1] == 254) else { return nil }
        return a.map(String.init).joined(separator: ".") + ":" + String(p)
    }
    static func pairCode(_ s: String) -> Bool {
        s.count == 6 && s.allSatisfy { $0.isASCII && $0.isNumber }
    }
    static func safeFilename(_ s: String) -> Bool {
        !s.isEmpty && s.count <= 150 && s != "." && s != ".." && !s.hasPrefix(".") &&
        s.unicodeScalars.allSatisfy { CharacterSet.alphanumerics.contains($0) || " ._-()".unicodeScalars.contains($0) }
    }
    static func mirrorArgs(_ serial: String, control: Bool, audio: Bool, clipboard: Bool, resolution: Int, fps: Int, watch: Bool = false) -> [String] {
        var a = ["--serial=\(serial)", watch ? "--window-title=LinkDesk • Watch screen" : "--window-title=LinkDesk • Phone screen", "--max-size=\(watch ? 512 : resolution)", "--max-fps=\(watch ? 30 : fps)", watch ? "--video-bit-rate=2M" : "--video-bit-rate=8M", "--no-power-on"]
        if watch { a.append("--window-width=720") }
        if !control { a.append("--no-control") }
        if !audio || watch { a.append("--no-audio") }
        if !clipboard || !control || watch { a.append("--no-clipboard-autosync") }
        return a
    }
}

struct CommandResult: Sendable { let code: Int32; let output: String }
enum Tools {
    static let adb = "/opt/homebrew/bin/adb"
    static var scrcpy: String { Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/mirror/scrcpy").path }
    static func environment() -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        for key in ["ADB_SERVER_SOCKET", "ANDROID_ADB_SERVER_ADDRESS", "ANDROID_ADB_SERVER_PORT", "ANDROID_SERIAL", "SCRCPY_SERVER_PATH"] { env.removeValue(forKey: key) }
        env["PATH"] = "/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        env["ADB"] = adb
        return env
    }
    static func run(_ tool: String, _ args: [String], input: String? = nil, timeout: Double = 18) async -> CommandResult {
        await Task.detached(priority: .userInitiated) {
            let p = Process(), pipe = Pipe()
            p.executableURL = URL(fileURLWithPath: tool); p.arguments = args; p.environment = environment()
            p.standardOutput = pipe; p.standardError = pipe
            let stdin = Pipe()
            p.standardInput = stdin
            do { try p.run() } catch { return CommandResult(code: -1, output: "Could not launch required tool.") }
            if let input { try? stdin.fileHandleForWriting.write(contentsOf: Data((input + "\n").utf8)) }
            try? stdin.fileHandleForWriting.close()
            let timer = DispatchWorkItem { if p.isRunning { p.terminate() } }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: timer)
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit(); timer.cancel()
            return CommandResult(code: p.terminationStatus, output: String(decoding: data, as: UTF8.self))
        }.value
    }
}

@MainActor final class LinkModel: ObservableObject {
    @Published var devices: [Device] = []
    @Published var selected: String?
    @Published var message = "Connect your Android using USB or Wireless debugging."
    @Published var busy = false
    @Published var mirroring = false
    @Published var control = false
    @Published var audio = false
    @Published var clipboard = false
    @Published var smoothScroll = true
    @Published var resolution = 1920
    @Published var fps = 60
    @Published var ip = ""
    @Published var pairingPort = ""
    @Published var code = ""
    @Published var connectPort = ""
    @Published var receiveName = ""
    @Published var showHelp = false
    private var mirror: Process?
    private var mirrorDeviceID: String?
    var active: Device? { devices.first { $0.id == selected && $0.ready } }
    var installed: Bool { FileManager.default.isExecutableFile(atPath: Tools.adb) && FileManager.default.isExecutableFile(atPath: Tools.scrcpy) }

    func refresh() async {
        guard !busy else { return }
        busy = true; defer { busy = false }
        await refreshInternal()
    }
    private func refreshInternal() async {
        guard installed else { message = "ADB or scrcpy is missing. Install both before connecting."; return }
        let r = await Tools.run(Tools.adb, ["devices", "-l"])
        guard r.code == 0 else { message = "Could not query local Android devices."; devices = []; selected = nil; return }
        var found = LinkRules.devices(r.output)
        // Read only the system feature flag, not installed apps or personal files.
        for i in found.indices where found[i].ready {
            let feature = await Tools.run(Tools.adb, ["-s", found[i].id, "shell", "pm", "has-feature", "android.hardware.type.watch"], timeout: 5)
            if feature.code == 0 || feature.code == 1 { found[i].kind = LinkRules.deviceKind(feature.output) }
        }
        devices = found
        if mirroring, let mirrorDeviceID, !devices.contains(where: { $0.ready && $0.id == mirrorDeviceID }) { stopMirror() }
        if !devices.contains(where: { $0.ready && $0.id == selected }) { selected = devices.filter(\.ready).count == 1 ? devices.first(where: \.ready)?.id : nil }
        if devices.isEmpty { message = "No device detected. Connect a phone over USB or pair your phone/watch over Wi-Fi." }
        else if devices.contains(where: { $0.state == "unauthorized" }) { message = "Unlock your Android and approve its USB debugging prompt, then refresh." }
        else if active != nil { message = "Selected device is authorized. Start mirroring when you're ready." }
        else { message = "Select an authorized device to continue." }
    }
    func pair() async {
        guard !busy, !mirroring, let address = LinkRules.endpoint(ip, pairingPort), LinkRules.pairCode(code) else { message = "Enter the private IPv4 address, pairing port and six-digit code shown by Android."; return }
        let pin = code; code = ""
        busy = true; defer { busy = false }
        let r = await Tools.run(Tools.adb, ["pair", address], input: pin, timeout: 25)
        if r.code == 0 && r.output.localizedCaseInsensitiveContains("successfully paired") {
            await refreshInternal()
            message = "Pairing succeeded. If your device is not listed, enter the separate connection port on the Wireless debugging main screen."
        } else { message = "Pairing failed. Keep Android's pairing dialog open and check the current code and port." }
    }
    func connect() async {
        guard !busy, !mirroring, let address = LinkRules.endpoint(ip, connectPort) else { message = "Enter the IP and connection port shown on Android's Wireless debugging main screen (not the pairing port)."; return }
        busy = true; defer { busy = false }
        _ = await Tools.run(Tools.adb, ["connect", address], timeout: 25)
        await refreshInternal()
        if let target = LinkRules.connectedTarget(devices, address) {
            selected = target.id
            message = "\(target.name) is authorized. Start mirroring when you're ready."
        } else {
            message = "Could not verify the specified wireless endpoint. Check your watch/phone connection port, keep Wireless debugging enabled, and refresh. If the device appeared via automatic discovery, select it manually."
        }
    }
    func disconnect() async {
        guard !busy, let d = active, d.wireless else { return }
        stopMirror()
        busy = true; defer { busy = false }
        _ = await Tools.run(Tools.adb, ["disconnect", d.id])
        await refreshInternal()
    }
    func startMirror() {
        guard !busy, !mirroring, let d = active, installed else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: Tools.scrcpy)
        p.arguments = LinkRules.mirrorArgs(d.id, control: control, audio: audio, clipboard: clipboard, resolution: resolution, fps: fps, watch: d.isWatch)
        var env = Tools.environment()
        env["LINKDESK_NAV"] = control ? "1" : "0"
        env["LINKDESK_SMOOTH_SCROLL"] = control && smoothScroll && !d.isWatch ? "1" : "0"
        p.environment = env
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice; p.standardInput = FileHandle.nullDevice
        p.terminationHandler = { [weak self] proc in
            let status = proc.terminationStatus
            Task { @MainActor in
                guard let self, self.mirror === proc else { return }
                self.mirror = nil; self.mirrorDeviceID = nil; self.mirroring = false
                self.message = status == 0 || status == 15 ? "Mirroring ended." : "Mirroring ended or failed. Check the phone connection and retry."
            }
        }
        do { try p.run(); mirror = p; mirrorDeviceID = d.id; mirroring = true; message = "Mirror window started; navigation is integrated into the window when control is enabled." }
        catch { message = "Could not launch screen mirroring." }
    }
    func stopMirror() {
        guard let p = mirror else { return }
        if p.isRunning { p.terminate() }
        message = "Stopping mirroring…"
    }
    func sendFile() async {
        guard !busy, let d = active, !d.isWatch else { return }
        let picker = NSOpenPanel(); picker.canChooseFiles = true; picker.canChooseDirectories = false; picker.allowsMultipleSelection = false
        picker.message = "Select a file to copy to your phone's Downloads. No existing file will be replaced."
        guard picker.runModal() == .OK, let url = picker.url else { return }
        let filename = url.lastPathComponent
        guard LinkRules.safeFilename(filename) else { message = "Rename this file to use letters, numbers, spaces, dots, dashes or underscores."; return }
        let remote = "/sdcard/Download/LinkDesk-" + UUID().uuidString + "-" + filename
        busy = true; defer { busy = false }
        let r = await Tools.run(Tools.adb, ["-s", d.id, "push", url.path, remote], timeout: 180)
        message = r.code == 0 ? "File copied to phone Downloads as \((remote as NSString).lastPathComponent)." : "File transfer failed. Check the connection and storage access."
    }
    func receiveFile() async {
        guard !busy, let d = active, !d.isWatch, LinkRules.safeFilename(receiveName) else { message = "Enter an exact filename in your Android Downloads folder."; return }
        let name = receiveName
        let picker = NSSavePanel(); picker.nameFieldStringValue = name
        picker.message = "Choose where to save this file on your Mac."
        guard picker.runModal() == .OK, let url = picker.url else { return }
        // Download to a unique local temporary path, then replace only the explicitly chosen destination.
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("LinkDesk-" + UUID().uuidString)
        busy = true; defer { busy = false; try? FileManager.default.removeItem(at: tmp) }
        let source = "/sdcard/Download/\(name)"
        let check = await Tools.run(Tools.adb, ["-s", d.id, "shell", "test -f '\(source)' && test ! -L '\(source)'"])
        guard check.code == 0 else { message = "Enter an existing regular file in Downloads, not a folder or link."; return }
        let r = await Tools.run(Tools.adb, ["-s", d.id, "pull", source, tmp.path], timeout: 180)
        guard r.code == 0 else { message = "Could not retrieve that Downloads file."; return }
        do {
            let info = try tmp.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            guard info.isRegularFile == true, info.isSymbolicLink != true else { message = "Only regular files are supported."; return }
            if FileManager.default.fileExists(atPath: url.path) { _ = try FileManager.default.replaceItemAt(url, withItemAt: tmp) }
            else { try FileManager.default.moveItem(at: tmp, to: url) }
            message = "File saved to the location you selected."
        } catch { message = "Could not save the retrieved file." }
    }
}

struct Card<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.title3.weight(.semibold))
            Text(subtitle).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            content
        }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
         .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
         .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.08)))
    }
}
struct Dashboard: View {
    @ObservedObject var m: LinkModel
    var body: some View {
        GeometryReader { g in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 14) {
                        Image(systemName: "laptopcomputer.and.iphone").font(.system(size: 36, weight: .medium)).foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("LinkDesk").font(.system(size: 32, weight: .bold, design: .rounded))
                            Text("YOUR ANDROID & WEAR OS, ON YOUR MAC").font(.caption.weight(.semibold)).tracking(2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Label(m.active == nil ? "Disconnected" : "Connected", systemImage: m.active == nil ? "circle.dotted" : "checkmark.circle.fill")
                            .font(.callout.weight(.semibold)).foregroundStyle(m.active == nil ? Color.secondary : Color.green)
                            .padding(10).background(.regularMaterial, in: Capsule())
                    }
                    HStack(spacing: 9) {
                        Image(systemName: "lock.shield.fill").foregroundStyle(.teal)
                        Text("Private by default · Local USB or Wi-Fi · No account or cloud relay").font(.callout)
                    }
                    if g.size.width > 840 {
                        HStack(alignment: .top, spacing: 18) { VStack(spacing: 18) { devicesCard; wirelessCard }; VStack(spacing: 18) { screenCard; fileCard } }
                    } else {
                        devicesCard; screenCard; wirelessCard; fileCard
                    }
                    Button { m.showHelp = true } label: { Label("Setup instructions & privacy", systemImage: "questionmark.circle") }.buttonStyle(.link)
                    HStack { Spacer(); Text("LinkDesk 0.4 · Apple silicon · Powered by ADB + scrcpy").font(.caption).foregroundStyle(.secondary); Spacer() }
                }.padding(24)
            }.background(.background)
        }
        .safeAreaInset(edge: .bottom) {
            HStack(alignment: .center, spacing: 12) {
                if m.busy { ProgressView().controlSize(.small) } else { Image(systemName: "info.circle").foregroundStyle(.blue) }
                Text(m.message).font(.callout).frame(maxWidth: .infinity, alignment: .leading)
                Button("Refresh") { Task { await m.refresh() } }.disabled(m.busy)
            }.padding(14).background(.bar)
        }
        .sheet(isPresented: $m.showHelp) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Connect your phone or watch").font(.largeTitle.weight(.bold))
                Text("USB · Settings → About phone → Software information → tap Build number seven times. In Developer options, enable USB debugging. Plug in a data-capable cable, unlock your phone and approve the Mac's debugging request. Tap Refresh here.")
                Text("Watch · Galaxy Watch4 and newer on Wear OS with Wireless debugging. Settings → About watch → Software information → tap Software version five times; enable ADB and Wireless debugging. Keep the watch on the same trusted Wi-Fi. Pair using its displayed temporary code. Select the watch from Devices. Stop one mirror before switching devices.")
                Text("Wi-Fi · On a trusted private network, enable Wireless debugging in Developer options. Choose Pair device with pairing code. Enter the displayed IP, pairing port and temporary six-digit code here. If not automatically connected, use the separate IP/port on the main Wireless debugging screen.")
                Text("Start mirror opens a separate scrcpy window. View-only and no audio are the defaults. Control and clipboard synchronization are optional; protected screens may be blank.")
                Text("Debugging grants broad access to this Mac. Only authorize computers you trust; switch debugging off and forget the pairing on your phone when finished. No screen or file content is recorded or uploaded by LinkDesk.")
                HStack { Spacer(); Button("Done") { m.showHelp = false }.keyboardShortcut(.defaultAction) }
            }.padding(28).frame(width: 520)
        }
    }
    var devicesCard: some View {
        Card(title: "Devices", subtitle: "Connect with a data cable or pair over a trusted Wi-Fi network.") {
            if m.devices.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "iphone.gen3").font(.system(size: 48, weight: .thin)).foregroundStyle(.secondary)
                    Text("No device detected").font(.headline)
                    Text("Unlock and authorize your phone, then refresh.").font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity).padding(.vertical, 12)
            } else {
                ForEach(m.devices) { d in
                    Button { m.selected = d.ready ? d.id : nil } label: {
                        HStack {
                            Image(systemName: d.isWatch ? "applewatch" : (d.wireless ? "wifi" : "cable.connector"))
                            VStack(alignment: .leading) { Text(d.name).fontWeight(.medium); Text(d.ready ? (d.isWatch ? "Wear OS · Authorized" : "Android · Authorized") : d.state).font(.caption).foregroundStyle(.secondary) }
                            Spacer()
                            if m.selected == d.id { Image(systemName: "checkmark.circle.fill").foregroundStyle(.blue) }
                        }.padding(10).background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
                    }.buttonStyle(.plain).disabled(m.mirroring || m.busy)
                }
            }
            HStack {
                Button { Task { await m.refresh() } } label: { Label("Detect devices", systemImage: "arrow.clockwise") }.buttonStyle(.borderedProminent).disabled(m.busy)
                if m.active?.wireless == true { Button("Disconnect Wi-Fi") { Task { await m.disconnect() } }.disabled(m.busy) }
            }
        }
    }
    var screenCard: some View {
        Card(title: "Screen mirror", subtitle: "See your Android display in a separate resizable window.") {
            HStack(spacing: 14) {
                Image(systemName: "rectangle.inset.filled.and.person.filled").font(.system(size: 40)).foregroundStyle(.blue)
                VStack(alignment: .leading) {
                    Text(m.mirroring ? "Mirror process running" : "Live display").font(.headline)
                    Text(m.control ? "Mouse + keyboard enabled" : "View-only mode").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }.padding(14).background(Color.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            Toggle("Allow mouse and keyboard control", isOn: $m.control).disabled(m.mirroring)
            Toggle("Smooth trackpad scrolling", isOn: $m.smoothScroll).disabled(m.mirroring || !m.control || m.active?.isWatch == true)
            Toggle("Forward phone audio", isOn: $m.audio).disabled(m.mirroring || m.active?.isWatch == true)
            Toggle("Sync clipboard while controlling", isOn: $m.clipboard).disabled(m.mirroring || !m.control || m.active?.isWatch == true)
            if m.active?.isWatch == true { Text("Watch profile: native size up to 512 px · 30 FPS · 2 Mbps · audio and clipboard off").font(.caption).foregroundStyle(.secondary) }
            HStack {
                Picker("Quality", selection: $m.resolution) { Text("720p").tag(1280); Text("1080p").tag(1920); Text("1440p").tag(2560) }
                Picker("FPS", selection: $m.fps) { Text("30").tag(30); Text("60").tag(60) }
            }.disabled(m.mirroring || m.active?.isWatch == true)
            Text("With control enabled, Recents · Home · Back are built into the bottom of the mirror window. No floating panel.").font(.caption).foregroundStyle(.secondary)
            if m.mirroring { Button("Stop mirroring", role: .destructive) { m.stopMirror() }.buttonStyle(.borderedProminent) }
            else { Button { m.startMirror() } label: { Label("Start mirroring", systemImage: "play.rectangle.fill") }.buttonStyle(.borderedProminent).disabled(m.active == nil || m.busy) }
        }
    }
    var wirelessCard: some View {
        Card(title: "Wireless pairing", subtitle: "Phone or Wear OS watch → Developer options → Wireless debugging → Pair new device.") {
            TextField("Phone IP (e.g. 192.168.1.10)", text: $m.ip).textFieldStyle(.roundedBorder)
            HStack { TextField("Pairing port", text: $m.pairingPort); SecureField("6-digit code", text: $m.code) }.textFieldStyle(.roundedBorder)
            Button("Pair securely") { Task { await m.pair() } }
                .disabled(m.busy || m.mirroring || LinkRules.endpoint(m.ip, m.pairingPort) == nil || !LinkRules.pairCode(m.code))
            Divider()
            Text("Already paired? Use the separate connection port shown on the main Wireless debugging screen.").font(.caption).foregroundStyle(.secondary)
            HStack {
                TextField("Connection port", text: $m.connectPort).textFieldStyle(.roundedBorder)
                Button("Connect") { Task { await m.connect() } }.disabled(m.busy || m.mirroring || LinkRules.endpoint(m.ip, m.connectPort) == nil)
            }
        }
    }
    var fileCard: some View {
        Card(title: "Files", subtitle: "Transfer individual files to and from Android Downloads. Nothing is synced automatically.") {
            Button { Task { await m.sendFile() } } label: { Label("Send file to phone", systemImage: "arrow.up.doc") }.disabled(m.active == nil || m.busy || m.active?.isWatch == true)
            HStack {
                TextField("Exact filename in Downloads", text: $m.receiveName).textFieldStyle(.roundedBorder)
                Button("Save to Mac") { Task { await m.receiveFile() } }.disabled(m.active == nil || m.busy || m.active?.isWatch == true || !LinkRules.safeFilename(m.receiveName))
            }
        }
    }
}

func selfTest() -> Bool {
    let lines = "List of devices attached\nABC device product:foo model:SM_S26_Ultra transport_id:1\nXYZ unauthorized usb:2\n192.168.1.10:41212 offline\n"
    let d = LinkRules.devices(lines)
    let args = LinkRules.mirrorArgs("ABC", control: false, audio: false, clipboard: true, resolution: 1920, fps: 60)
    let watchArgs = LinkRules.mirrorArgs("WATCH", control: true, audio: true, clipboard: true, resolution: 1920, fps: 60, watch: true)
    let pass = LinkRules.deviceKind("true\n") == .watch && LinkRules.deviceKind("false\n") == .phone && LinkRules.deviceKind("error") == .unknown && LinkRules.connectedTarget(d, "192.168.1.10:41212") == nil && watchArgs.contains("--max-size=512") && watchArgs.contains("--max-fps=30") && watchArgs.contains("--no-audio") && watchArgs.contains("--no-clipboard-autosync") && d.count == 3 && d[0].ready && !d[1].ready && d[2].wireless &&
    LinkRules.endpoint("192.168.1.10", "41212") == "192.168.1.10:41212" &&
    LinkRules.endpoint("8.8.8.8", "41212") == nil && LinkRules.endpoint("192.168.1.10", "5555") == nil &&
    LinkRules.endpoint("192.168.1.256", "41212") == nil && LinkRules.endpoint("192.168.1.10;echo", "41212") == nil &&
    LinkRules.pairCode("123456") && !LinkRules.pairCode("12345a") && LinkRules.safeFilename("hello world.pdf") &&
    !LinkRules.safeFilename("../secret") && !LinkRules.safeFilename("a/b") &&
    args.contains("--no-control") && args.contains("--no-audio") && args.contains("--no-clipboard-autosync") &&
    !LinkRules.mirrorArgs("ABC", control: true, audio: true, clipboard: true, resolution: 1920, fps: 60).contains("--no-control")
    print(pass ? "PASS: device parsing, local endpoints, PIN validation, file validation, safe defaults, Wear OS profile and endpoint selection." : "FAIL: validation")
    return pass
}
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
@main struct LinkDeskApp: App {
    @StateObject private var model = LinkModel()
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    init() {
        if CommandLine.arguments.contains("--self-test") { exit(selfTest() ? 0 : 1) }
    }
    var body: some Scene {
        Window("LinkDesk", id: "main") {
            Dashboard(m: model).frame(minWidth: 600, minHeight: 620)
                .onDisappear { model.stopMirror() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in model.stopMirror() }
                .task { await model.refresh() }
        }.defaultSize(width: 1000, height: 780)
    }
}
