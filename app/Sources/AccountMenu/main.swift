import AppKit
import SwiftUI
import CoreText

extension Bundle {
    static var accountMenuResources: Bundle {
        if let url = Bundle.main.resourceURL?.appendingPathComponent("CodexAccounts_AccountMenu.bundle"),
           let bundle = Bundle(url: url) {
            return bundle
        }
        return .module
    }
}

private final class MenuPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private var item: NSStatusItem!
    private let menu = MenuPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    private var outsideClickMonitor: Any?
    private var menuHost: NSHostingController<AnyView>!
    private var model: MenuModel!
    private var window: NSWindow?
    func applicationDidFinishLaunching(_ notification: Notification) {
        for name in ["ChakraPetch-BoldItalic", "ChakraPetch-Bold"] { if let font = Bundle.accountMenuResources.url(forResource: name, withExtension: "ttf") { CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil) } }
        let demo = (CommandLine.arguments.contains("--demo") || CommandLine.arguments.contains("--demo-menu"))
        model = MenuModel(demo: demo)
        let panel = Panel(model: model)
        if demo && !CommandLine.arguments.contains("--demo-menu") {
            let host = NSHostingController(rootView: panel)
            let w = NSWindow(contentViewController: host)
            w.title = "Codex Accounts · 界面预览"
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.setContentSize(NSSize(width: 360, height: 320)); w.center(); w.makeKeyAndOrderFront(nil)
            window = w; NSApp.setActivationPolicy(.regular); NSApp.activate(ignoringOtherApps: true)
        }
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = AccountBoxIcon.image()
        item.button?.target = self; item.button?.action = #selector(toggle)
        menu.isOpaque = false
        menu.backgroundColor = .clear
        menu.hasShadow = true
        menu.hidesOnDeactivate = false
        menu.level = .popUpMenu
        menu.collectionBehavior = [.transient, .moveToActiveSpace, .fullScreenAuxiliary]
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let content = Panel(model: model, dismissPanel: { [weak self] in self?.dismissMenu() })
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
            .onGeometryChange(for: CGSize.self) { $0.size } action: { [weak self] size in
                guard let self, self.menu.isVisible else { return }
                self.positionMenu(size: size)
            }
        menuHost = NSHostingController(rootView: AnyView(content))
        menuHost.sizingOptions = []
        menu.contentViewController = menuHost
        if let bar = item.button?.window {
            NotificationCenter.default.addObserver(self, selector: #selector(barMoved),
                name: NSWindow.didMoveNotification, object: bar)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(dismissMenu),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    @objc private func barMoved() {
        if menu.isVisible { positionMenu(size: menu.frame.size) }
    }

    private func positionMenu(size: CGSize) {
        guard let button = item.button, let bar = button.window, let screen = bar.screen else { return }
        let anchor = bar.convertToScreen(button.convert(button.bounds, to: nil))
        let bounds = screen.frame.insetBy(dx: 6, dy: 6)
        let x = max(bounds.minX, min(anchor.midX - size.width / 2, bounds.maxX - size.width))
        let menuBarBottom = min(anchor.minY, bar.frame.minY, screen.frame.maxY - screen.safeAreaInsets.top)
        let gap: CGFloat = 10
        let y = max(bounds.minY, menuBarBottom - gap - size.height)
        let frame = NSRect(origin: NSPoint(x: x.rounded(), y: y.rounded()), size: size)
        if menu.frame != frame {
            menu.setFrame(frame, display: true)
            menu.invalidateShadow()
        }
    }

    @objc private func dismissMenu() {
        guard menu.isVisible, menu.attachedSheet == nil else { return }
        menu.orderOut(nil)
        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
            self.outsideClickMonitor = nil
        }
        NotificationCenter.default.post(name: Notification.Name("AccountMenuPopoverClosed"), object: nil)
    }

    @objc private func toggle() {
        if menu.isVisible {
            dismissMenu()
            return
        }
        let size = menuHost.sizeThatFits(in: NSSize(width: 360, height: CGFloat.greatestFiniteMagnitude))
        positionMenu(size: size)
        menu.makeKeyAndOrderFront(nil)
        // The status item can finish moving after AppKit presents the panel.
        DispatchQueue.main.async { [weak self] in self?.barMoved() }
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in self?.dismissMenu() }
        model.refresh()
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        model?.busy == true ? .terminateCancel : .terminateNow
    }
}
if CommandLine.arguments.contains("--undo-shared-repair") { exit(SharedRepairCommand.undo()) }
if CommandLine.arguments.contains("--check-processes-readonly") {
    do { try Desktop(ClientLocation.discover()).reportReadOnly(); exit(0) }
    catch { print(error.localizedDescription); exit(1) }
}
for flag in ["--prepare-shared-repair", "--apply-shared-repair"] {
    if let index = CommandLine.arguments.firstIndex(of: flag), CommandLine.arguments.count > index + 1 {
        exit(SharedRepairCommand.run(apply: flag == "--apply-shared-repair", file: CommandLine.arguments[index + 1]))
    }
}
if CommandLine.arguments.contains("--check-shared-state-readonly") { exit(Probe.sharedStateReadOnly()) }
if CommandLine.arguments.contains("--check-project-sync-readonly") { exit(Probe.projectSyncReadOnly()) }
if CommandLine.arguments.contains("--check-current-readonly") { exit(Probe.run()) }
if CommandLine.arguments.contains("--check-project-view-readonly") { exit(Probe.projectViewReadOnly()) }
MainActor.assumeIsolated {
    let app = NSApplication.shared
    if CommandLine.arguments.contains("--check-ui-readonly") {
        for name in ["ChakraPetch-BoldItalic", "ChakraPetch-Bold"] {
            guard let font = Bundle.accountMenuResources.url(forResource: name, withExtension: "ttf") else { print("missing_font_resource"); exit(1) }
            CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        }
        let model = MenuModel(demo: true)
        for screen in [MenuModel.Screen.accounts, .add, .manage] {
            model.screen = screen
            let view = NSHostingView(rootView: Panel(model: model, snapshot: true))
            guard view.fittingSize.width > 0, view.fittingSize.height > 0 else { print("invalid_layout"); exit(1) }
        }
        guard NSFont(name: "ChakraPetch-Bold", size: 14) != nil, AccountBoxIcon.image().size.width > 0 else { print("invalid_resources"); exit(1) }
        print("mock_ui_layout=passed resources=passed account_access=none network=none")
        exit(0)
    }
    if let i = CommandLine.arguments.firstIndex(of: "--render-previews"), CommandLine.arguments.indices.contains(i + 1) {
        for name in ["ChakraPetch-BoldItalic", "ChakraPetch-Bold"] { if let font = Bundle.accountMenuResources.url(forResource: name, withExtension: "ttf") { CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil) } }
        let folder = URL(fileURLWithPath: CommandLine.arguments[i + 1])
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let model = MenuModel(demo: true)
        for (name, screen) in [("accounts", MenuModel.Screen.accounts), ("manage", .manage), ("add", .add), ("settings", .accounts)] {
            model.screen = screen
            let renderer = ImageRenderer(content: Panel(model: model, snapshot: true, previewSettingsOpen: name == "settings").environment(\.colorScheme, .dark))
            renderer.scale = 2
            if let image = renderer.cgImage {
                let bitmap = NSBitmapImageRep(cgImage: image)
                try! bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("\(name).png"))
            }
        }
        model.screen = .accounts
        let lightRenderer = ImageRenderer(content: Panel(model: model, snapshot: true).environment(\.colorScheme, .light))
        lightRenderer.scale = 2
        if let image = lightRenderer.cgImage {
            try! NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("accounts-light.png"))
        }
        for name in ["DINAlternate-Bold", "Menlo-Bold", "ChakraPetch-Bold"] { print("font_available[\(name)]=\(NSFont(name:name,size:17) != nil)") }
        let fontRenderer = ImageRenderer(content: FontComparison().environment(\.colorScheme, .dark))
        fontRenderer.scale = 2
        if let image = fontRenderer.cgImage {
            try! NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])!.write(to:folder.appendingPathComponent("fonts.png"))
        }
        for option in 0..<3 {
            let renderer = ImageRenderer(content: ManagementOption(option: option).environment(\.colorScheme, .dark))
            renderer.scale = 2
            if let image = renderer.cgImage {
                try! NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("manage-option-\(option + 1).png"))
            }
        }
        let icon = AccountBoxIcon.image()
        try! NSBitmapImageRep(data: icon.tiffRepresentation!)!.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("account-box.png"))
        exit(0)
    }
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
}
