import SwiftUI
import AccountCore

extension Font {
    static func menuText(_ size: CGFloat, bold: Bool = false, chinese: String = "PingFangSC-Regular") -> Font {
        let fallback = NSFontDescriptor(name: chinese, size: size)
        let descriptor = NSFontDescriptor(name: bold ? "Menlo-Bold" : "Menlo-Regular", size: size)
            .addingAttributes([.cascadeList: [fallback]])
        return Font(NSFont(descriptor: descriptor, size: size) ?? .monospacedSystemFont(ofSize: size, weight: bold ? .bold : .regular))
    }
}

private enum MenuShape {
    static let tag = RoundedRectangle(cornerRadius: 4, style: .continuous)
    static let button = RoundedRectangle(cornerRadius: 6, style: .continuous)
    static let card = RoundedRectangle(cornerRadius: 10, style: .continuous)
}

private struct ActiveMark: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "checkmark")
            .font(.system(size: size * 0.52, weight: .bold))
            .foregroundStyle(Color(white: 0.17))
            .frame(width: size, height: size)
            .background(Color(red: 1, green: 0.81, blue: 0.29), in: Circle())
            .overlay(Circle().stroke(Color.black.opacity(0.12), lineWidth: 0.5))
    }
}

struct CompactButton: ButtonStyle {
    var auxiliary = false

    func makeBody(configuration: Configuration) -> some View {
        TextAction(configuration: configuration, auxiliary: auxiliary)
    }

    private struct TextAction: View {
        let configuration: ButtonStyle.Configuration
        let auxiliary: Bool
        @Environment(\.isEnabled) private var enabled
        @Environment(\.colorScheme) private var scheme
        @State private var hovering = false

        var body: some View {
            let highlighted = hovering && enabled
            let destructive = configuration.role == .destructive
            let mutedRed = scheme == .dark ? Color(red: 0.96, green: 0.62, blue: 0.61) : Color(red: 0.69, green: 0.23, blue: 0.22)
            let ink: Color = destructive ? (highlighted ? .red : mutedRed) : .primary
            configuration.label
                .font(.menuText(auxiliary ? 11 : 12, chinese: auxiliary ? "PingFangSC-Regular" : "PingFangSC-Medium"))
                .foregroundStyle(ink)
                .padding(.horizontal, 8)
                .frame(minWidth: auxiliary ? nil : 72, minHeight: auxiliary ? 22 : 30)
                .background(Color.primary.opacity(configuration.isPressed ? 0.16 : (highlighted ? 0.12 : (auxiliary ? 0.055 : 0.085))), in: MenuShape.button)
                .frame(minHeight: 30)
                .contentShape(Rectangle())
                .opacity(enabled ? 1 : 0.5)
                .onHover { hovering = $0 }
                .buttonFeedback(pressed: configuration.isPressed, highlighted: highlighted)
        }
    }
}

private extension View {
    func buttonFeedback(pressed: Bool, highlighted: Bool) -> some View {
        scaleEffect(pressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.15), value: highlighted)
            .animation(.easeOut(duration: 0.1), value: pressed)
    }
}

struct Panel: View {
    @ObservedObject var model: MenuModel
    @Environment(\.colorScheme) private var scheme
    var snapshot = false
    var previewSettingsOpen = false
    var dismissPanel: () -> Void = {}
    @State private var settingsOpen = false
    @State private var showRefreshHint = false
    @State private var removing: Profile?
    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in content(now: context.date) }
            .fixedSize(horizontal: false, vertical: true)
    }
    private func content(now: Date) -> some View {
        VStack(spacing: 8) {
            if model.screen != .accounts {
                ZStack {
                    Text(model.screen == .manage ? "管理账号" : "添加账号")
                        .font(.menuText(13, chinese: "PingFangSC-Medium"))
                    HStack {
                        Button { model.screen = .accounts } label: { Image(systemName: "chevron.left") }
                            .buttonStyle(AccountActionStyle(compact: true))
                            .accessibilityLabel("返回主界面").help("返回主界面")
                        Spacer()
                    }
                }
            }
            Group {
                switch model.screen {
                case .accounts: accounts(now: now)
                case .add: addAccount
                case .manage:
                    compactList {
                        VStack(spacing: 8) {
                            ForEach(model.rows) { row in managementCard(row) }
                            if model.rows.isEmpty {
                                Text("暂无已保存账号").foregroundStyle(.secondary).padding(16)
                            }
                        }
                    }.disabled(model.busy)
                }
            }
            .id(model.screen)
            .transition(.opacity.animation(.easeInOut(duration: 0.15)))
            if model.screen != .accounts, !model.loginWaiting, let message = model.message {
                Text(message).help(message).font(.menuText(11)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 10).textSelection(.enabled)
            }
            if model.loginWaiting && model.screen != .add {
                loginControl
            }
            if model.canReopen { Button("重新打开 Codex") { model.reopen() }.buttonStyle(CompactButton()).disabled(model.busy) }
            if model.screen == .accounts {
                toolbar
            }
        }
        .font(.menuText(12))
        .padding([.horizontal, .top], 10)
        .padding(.bottom, model.screen == .accounts ? 4 : 10)
        .frame(width: 360).background(.background)
        .overlay(alignment: .bottomLeading) {
            if model.screen == .accounts && (settingsOpen || (snapshot && previewSettingsOpen)) {
                ZStack(alignment: .bottomLeading) {
                    Button { settingsOpen = false } label: {
                        Color.clear.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).keyboardShortcut(.cancelAction)
                    .accessibilityLabel("关闭设置菜单")
                    SettingsPopup { destination in
                        settingsOpen = false
                        model.screen = destination
                    }
                    .padding(.leading, 14).padding(.bottom, 46)
                    .transition(.opacity.animation(.easeOut(duration: 0.12)))
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("AccountMenuPopoverClosed"))) { _ in settingsOpen = false }
        .onExitCommand {
            if settingsOpen { settingsOpen = false }
            else { dismissPanel() }
        }
        .onDisappear { settingsOpen = false }
        .onChange(of: model.screen) { _, _ in settingsOpen = false }
        .onChange(of: model.busy) { _, busy in if busy { settingsOpen = false } }
        .onAppear { model.refresh() }
        .alert("移除这个账号？", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button("取消", role: .cancel) { removing = nil }
            Button("移除", role: .destructive) { if let p = removing { model.remove(p) }; removing = nil }
        } message: { Text("只移除本工具保存的资料，不注销 Codex，不删除项目或聊天。") }
    }
    private var addAccount: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("使用 ChatGPT 账号登录")
                .font(.menuText(13, chinese: "PingFangSC-Medium"))
            VStack(alignment: .leading, spacing: 4) {
                Text("添加后不会切换当前账号")
                Text("登录资料仅保存在本机受限目录")
            }
            .font(.menuText(11)).foregroundStyle(.secondary)
            loginControl
        }
        .padding(12)
        .background(Color.primary.opacity(0.04), in: MenuShape.card)
    }

    @ViewBuilder private var loginControl: some View {
        if model.loginWaiting {
            HStack {
                Text("等待浏览器登录").font(.menuText(11)).foregroundStyle(.secondary)
                Spacer()
                Button("取消") { model.cancelLogin() }
                    .buttonStyle(CompactButton(auxiliary: true))
                    .accessibilityLabel("取消登录")
            }
            .padding(.horizontal, 8)
            .background(Color.primary.opacity(0.055), in: MenuShape.button)
        } else {
            Button { model.login() } label: {
                HStack(spacing: 6) {
                    Text("登录账号")
                    Image(systemName: "arrow.right")
                }.frame(maxWidth: .infinity)
            }
            .buttonStyle(CompactButton())
            .disabled(model.busy)
        }
    }

    private var toolbar: some View {
        HStack(spacing: 6) {
            settingsControl
            Group {
                if let message = model.message, !model.loginWaiting {
                    Text(message).textSelection(.enabled)
                } else if !model.rows.isEmpty && !model.loginWaiting {
                    Text("切换将重启 Codex，请先结束任务")
                        .help("切换将关闭并重开 Codex，退出超时会强制关闭。请先完成或停止任务。")
                } else {
                    Color.clear.frame(height: 1)
                }
            }
            .font(.menuText(11))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            Button { NSApplication.shared.terminate(nil) } label: {
                Image(systemName: "power").frame(width: 36, height: 36).contentShape(Rectangle())
            }
            .help("退出账号工具，不退出 Codex")
            .disabled(model.busy)
        }
        .buttonStyle(ToolbarActionStyle())
        .foregroundStyle(.secondary)
        .padding(.horizontal, 4)
    }
    private var settingsControl: some View {
        Button { settingsOpen.toggle() } label: {
            Image(systemName: "gearshape")
                .frame(width: 36, height: 36)
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(Color.secondary.opacity(0.55))
                        .frame(width: 4, height: 4)
                        .padding(6)
                        .opacity(showRefreshHint && model.refreshing ? 1 : 0)
                        .animation(.easeInOut(duration: 0.2), value: showRefreshHint && model.refreshing)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
        }
        .task(id: model.refreshing) {
            showRefreshHint = false
            guard model.refreshing else { return }
            do { try await Task.sleep(for: .milliseconds(800)) }
            catch { return }
            showRefreshHint = true
        }
        .help(model.refreshing ? "正在更新额度，点击打开设置" : "设置").accessibilityLabel("设置")
        .accessibilityValue(settingsOpen ? "已展开" : "已收起")
        .disabled(model.busy)
    }
    private func identity(_ row: AccountRow) -> some View {
        Text(verbatim: row.profile.identity.email).font(.menuText(13)).lineLimit(1).minimumScaleFactor(0.8).allowsTightening(false).truncationMode(.middle)
            .help(row.profile.identity.email)

    }
    private func managementCard(_ row: AccountRow) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            identity(row)
            HStack(spacing: 6) {
                tag(row.planLabel)
                if row.id == model.activeKey {
                    HStack(spacing: 4) {
                        ActiveMark(size: 12)
                        Text("当前").font(.menuText(10)).foregroundStyle(.secondary)
                    }.fixedSize()
                }
                Spacer(minLength: 0)
                HStack(spacing: 4) {
                    Button("重新登录") { model.login(row.profile) }
                        .accessibilityLabel("重新登录 \(row.profile.identity.email)")
                    Button("移除", role: .destructive) { removing = row.profile }
                        .accessibilityLabel("移除账号 \(row.profile.identity.email)")
                }
                .buttonStyle(CompactButton(auxiliary: true))
                .fixedSize()
            }
            workspaceLabel(row)
        }
        .padding(.horizontal, 10).padding(.top, 10).padding(.bottom, 6)
        .background(Color.primary.opacity(0.04), in: MenuShape.card)
    }

    @ViewBuilder private func workspaceLabel(_ row: AccountRow) -> some View {
        if model.rows.filter({ $0.profile.identity.email == row.profile.identity.email }).count > 1 {
            Text("工作区 · \(row.profile.identity.workspace.suffix(8))").font(.menuText(10)).foregroundStyle(.secondary)
        }
    }

    private func accounts(now: Date) -> some View {
        VStack(spacing: 8) {
            if model.demo { Text("界面预览 · 模拟数据").font(.menuText(10)).foregroundStyle(.secondary) }
            if model.rows.isEmpty {
                VStack(spacing: 12) {
                    Text("添加账号，随时切换。 ").font(.menuText(13))
                    if model.externalAccount { Button("收录当前账号") { model.importCurrent() }.buttonStyle(CompactButton()) }
                    Button("添加账号") { model.screen = .add }.buttonStyle(CompactButton())
                }.padding(20).disabled(model.busy)
            } else {
                compactList {
                    VStack(spacing: 8) { ForEach(model.rows) { row in account(row, now: now) } }
                }
                if model.externalAccount { Button("当前账号未收录 · 加入列表") { model.importCurrent() }.buttonStyle(.plain).font(.menuText(11)).foregroundStyle(.secondary).disabled(model.busy) }
            }
        }
    }
    private func tag(_ label: String) -> some View {
        Text(verbatim: label)
            .font(.menuText(10))
            .foregroundStyle(Color.primary.opacity(0.74))
            .lineLimit(1).minimumScaleFactor(0.88)
            .padding(.horizontal, 5).padding(.vertical, 2)
            .background(Color.primary.opacity(0.05), in: MenuShape.tag)
    }

    private func cardsLabel(_ cards: CardSummary?, now: Date) -> String {
        guard let cards else { return "Cards —" }
        guard cards.availableCount > 0 else { return "Cards 0" }
        return "Cards \(cards.availableCount) · \(cards.expiryLabel(now: now))"
    }

    private func quotaColors(_ window: QuotaWindow?) -> (fill: Color, ink: Color) {
        guard let window else { return (.clear, .secondary) }
        let dark = scheme == .dark
        switch window.remaining {
        case 0.8...:
            return (.green, dark ? Color(red: 0.54, green: 0.9, blue: 0.67) : Color(red: 0.05, green: 0.4, blue: 0.23))
        case 0.6...:
            return (.teal, dark ? Color(red: 0.39, green: 0.86, blue: 0.89) : Color(red: 0.02, green: 0.38, blue: 0.42))
        case 0.4...:
            return (Color(red: 0.88, green: 0.73, blue: 0.39), dark ? Color(red: 0.93, green: 0.83, blue: 0.59) : Color(red: 0.48, green: 0.36, blue: 0.02))
        case 0.2...:
            return (.orange, dark ? Color(red: 1, green: 0.71, blue: 0.39) : Color(red: 0.58, green: 0.3, blue: 0.03))
        default:
            return (.red, dark ? Color(red: 1, green: 0.59, blue: 0.57) : Color(red: 0.7, green: 0.16, blue: 0.16))
        }
    }

    private func account(_ row: AccountRow, now: Date) -> some View {
        let window = row.usage?.bucket?.selected
        let remaining = window.map { $0.remaining.formatted(.percent.precision(.fractionLength(0))) }
        let colors = quotaColors(window)
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                identity(row)
                let cards = cardsLabel(row.usage?.rateLimitResetCredits, now: now)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) {
                        tag(row.planLabel)
                        tag(cards)
                    }.fixedSize()
                    VStack(alignment: .leading, spacing: 4) {
                        tag(row.planLabel)
                        tag(cards)
                    }
                }
                HStack(spacing: 6) {
                    Text(remaining ?? "—")
                        .font(.menuText(13, bold: true))
                        .lineLimit(1).minimumScaleFactor(0.85)
                        .frame(width: 34, alignment: .leading)
                        .foregroundStyle(colors.ink)
                        .animation(.easeInOut(duration: 0.25), value: window?.remaining)
                        .accessibilityLabel("剩余额度")
                        .accessibilityValue(remaining ?? "待更新")
                        .help(row.updated.map { "上次更新 " + DateText.absolute($0.timeIntervalSince1970) } ?? "当前额度窗口的剩余百分比")
                    tag(window.map { "\($0.label) \($0.resetsAt.map { DateText.remaining($0, now: now) } ?? "待确认")" } ?? "额度待更新")
                }
                workspaceLabel(row)
                if let note = row.error ?? row.usage?.note { Text(note).font(.menuText(10)).foregroundStyle(.secondary).lineLimit(1) }
            }.padding(10).frame(maxWidth: .infinity, alignment: .leading)
            if row.id == model.activeKey {
                ActiveMark(size: 24)
                    .frame(width: 36, height: 36)
                    .padding(.trailing, 4)
                    .accessibilityLabel("当前账号").help("当前账号")
            } else {
                Button { model.switchTo(row.profile) } label: {
                    Image(systemName: "arrow.right")
                }
                .buttonStyle(AccountActionStyle())
                .padding(.trailing, 4)
                .disabled(model.busy)
                .accessibilityLabel("切换到 \(row.profile.identity.email)")
                .help("切换到 \(row.profile.identity.email)")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Color.primary.opacity(0.04)
                    colors.fill.opacity(0.12).frame(width: geo.size.width * (window?.remaining ?? 0))
                        .animation(.easeInOut(duration: 0.25), value: window?.remaining)
                }
            }
        }.clipShape(MenuShape.card)
        .accessibilityElement(children: .contain)
    }
    @ViewBuilder private func compactList<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if model.rows.count > 3 { ScrollView { content() }.frame(height: 350) }
        else { content() }
    }
}

private struct ToolbarActionStyle: ButtonStyle {
    @State private var hovering = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle().fill(Color.primary.opacity(hovering && enabled ? 0.08 : 0))
                    .frame(width: 26, height: 26)
            }
            .onHover { hovering = $0 }
            .buttonFeedback(pressed: configuration.isPressed, highlighted: hovering)
    }
}

private struct AccountActionStyle: ButtonStyle {
    var compact = false
    @State private var hovering = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let highlighted = hovering && enabled
        configuration.label
            .font(.system(size: compact ? 10 : 12, weight: .medium))
            .frame(width: compact ? 20 : 24, height: compact ? 20 : 24)
            .background(Color.primary.opacity(highlighted ? 0.16 : 0.08), in: Circle())
            .buttonFeedback(pressed: configuration.isPressed, highlighted: highlighted)
            .frame(width: compact ? 30 : 36, height: compact ? 30 : 36)
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
    }
}


struct SettingsPopup: View {
    let select: (MenuModel.Screen) -> Void
    var body: some View {
        VStack(spacing: 2) {
            Button { select(.add) } label: { Label("添加账号", systemImage: "person.badge.plus") }
            Button { select(.manage) } label: { Label("管理账号", systemImage: "person.2") }
        }
        .buttonStyle(SettingsOptionStyle())
        .labelStyle(MenuOptionLabel())
        .padding(5).frame(width: 124)
        .background(.regularMaterial, in: MenuShape.card)
        .overlay(MenuShape.card.stroke(Color.primary.opacity(0.12), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.13), radius: 6, y: 2)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("设置选项")
    }
}
private struct MenuOptionLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon.frame(width: 18)
            configuration.title
        }
    }
}
struct SettingsOptionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SettingsOptionLabel(configuration: configuration)
    }
    private struct SettingsOptionLabel: View {
        let configuration: ButtonStyle.Configuration
        @State private var hovering = false
        var body: some View {
            configuration.label.font(.menuText(12, chinese: "PingFangSC-Medium"))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 9).frame(height: 28)
                .background(Color.primary.opacity(configuration.isPressed ? 0.16 : (hovering ? 0.09 : 0)), in: MenuShape.button)
                .contentShape(Rectangle()).onHover { hovering = $0 }
                .buttonFeedback(pressed: configuration.isPressed, highlighted: hovering)
        }
    }
}
