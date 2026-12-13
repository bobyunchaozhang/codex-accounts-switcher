## 中文

Codex Accounts 0.1.18（构建 19）支持 macOS 14 及以上，需安装 Codex 桌面应用。

- 修复 Codex 26.1209.41427 的换号预检误报。SQLite 中缺失「无项目聊天」清单时，切换器按 Codex 的规则在内存中将其视为空列表。
- 共享项目、聊天归属与聊天记录继续由 Codex 管理。切换器只读访问 SQLite。
- 87 项核心测试和 2 项隔离桌面测试通过，并在 Apple Silicon 上通过了真实账号的只读预检。
- Apple Silicon 下载 arm64 ZIP，Intel 下载 x86_64 ZIP。解压后替换「应用程序」中的旧版本。两个安装包各附 SHA-256 校验文件，采用 ad-hoc 签名，未经过 Apple 公证。

## English

Codex Accounts 0.1.18 (build 19) requires macOS 14 or later and the Codex desktop app.

- Fixes a false switch-preflight error with Codex 26.1209.41427. When SQLite omits the projectless chat list, the switcher follows Codex and treats it as empty in memory.
- Codex continues to manage shared projects, chat assignments, and chat history. The switcher accesses SQLite in read-only mode.
- All 87 core tests and 2 isolated desktop tests passed, along with a read-only preflight using real account state on Apple Silicon.
- Download the arm64 ZIP for Apple Silicon or the x86_64 ZIP for Intel. Extract it and replace the old app in Applications. Each package includes a SHA-256 checksum and uses ad-hoc signing without Apple notarization.

[Icon attribution and license](https://github.com/bobyunchaozhang/codex-accounts-switcher/blob/v0.1.18/THIRD_PARTY_NOTICES.md)
