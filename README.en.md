# Codex Accounts Switcher

[中文（默认）](README.md) · **English**

A compact native macOS menu bar app for manually switching Codex accounts, checking usage and reset credits, and continuing with local projects and chat history.

<p>
  <img src="https://cdn.jsdelivr.net/gh/bobyunchaozhang/codex-accounts-switcher@14bbc3796fc6faf744cf2c97be72dd351a20cd15/docs/screenshots/accounts-dark.png" width="350" alt="Dark mode">
  <img src="https://cdn.jsdelivr.net/gh/bobyunchaozhang/codex-accounts-switcher@14bbc3796fc6faf744cf2c97be72dd351a20cd15/docs/screenshots/accounts-light.png" width="350" alt="Light mode">
</p>

<details>
<summary>More screenshots with sample accounts</summary>
<p>
  <img src="https://cdn.jsdelivr.net/gh/bobyunchaozhang/codex-accounts-switcher@14bbc3796fc6faf744cf2c97be72dd351a20cd15/docs/screenshots/manage.png" width="350" alt="Manage accounts">
  <img src="https://cdn.jsdelivr.net/gh/bobyunchaozhang/codex-accounts-switcher@14bbc3796fc6faf744cf2c97be72dd351a20cd15/docs/screenshots/add.png" width="350" alt="Add account">
</p>
<p>
  <img src="https://cdn.jsdelivr.net/gh/bobyunchaozhang/codex-accounts-switcher@14bbc3796fc6faf744cf2c97be72dd351a20cd15/docs/screenshots/settings.png" width="350" alt="Settings menu">
</p>
</details>

## Download

Current version: **0.1.19 (build 20)**. Requires **macOS 14 or later** and the Codex desktop app.

| Mac | Download |
| --- | --- |
| Apple Silicon (M1, M2, M3, M4 and other M-series chips) | [Download arm64](https://github.com/bobyunchaozhang/codex-accounts-switcher/releases/latest/download/Codex-Accounts-0.1.19-arm64.zip) |
| Intel | [Download x86_64](https://github.com/bobyunchaozhang/codex-accounts-switcher/releases/latest/download/Codex-Accounts-0.1.19-x86_64.zip) |

See [Releases](https://github.com/bobyunchaozhang/codex-accounts-switcher/releases) for notes and SHA-256 checksums. Check your chip under Apple menu → About This Mac.

Unzip, move `Codex Accounts.app` to Applications, open it, and click the account icon in the menu bar. Packages are ad-hoc signed and are not Apple Developer ID notarized. If macOS blocks the first launch, use System Settings → Privacy & Security to allow this app after checking its source. You do not need to disable system security checks.

## Usage

1. Sign into your first account in Codex, open the switcher, and choose “收录当前账号” (save current account).
2. Open the gear → “添加账号” (add account) and sign into another account through the official browser flow. Adding an account leaves the current Codex account active.
3. Finish or stop running Codex tasks, then click the arrow beside the target account. The tool closes and reopens Codex and checks the resulting identity. A gold check indicates the confirmed current local identity.
4. Continue using local projects and existing chats. Open the original chat manually when needed.

Settings also provides re-login and removal. Removal deletes only the tool's saved copy. There is no automatic quota-based switching, automatic reset-credit consumption, or automatic model test message. The app interface currently uses Chinese labels; these documentation pages are bilingual.

## Features

- Each card groups the email, plan and reset credits, then remaining quota and its reset countdown. The 5-hour window takes priority over the weekly window.
- The percentage and background fill change color at 20%, 40%, 60% and 80%. Hover over the percentage to see the last update time.
- Usage refreshes quietly when the panel opens, after switching and every five minutes. Failed refreshes retain cached values. Countdowns use d, h and m for days, hours and minutes.
- Subscription labels, reset-credit counts, manual switching, and isolated account login.
- Shared local projects, chats, configuration and Skill files. MCP authorization remains subject to each service.
- Exit verification, atomic credential replacement, and backups before necessary state writes.

## Tested Codex versions

**Latest verified Codex desktop version: 26.1120.50957 (build 30866, November 26, 2026).**

| Scope | Evidence |
| --- | --- |
| Codex 26.1120.50957 | Manual account switching passed on Apple Silicon. A read-only check confirmed the SQLite desktop identity matched the active credential. |
| Codex 26.1106.51428 | Inspected bundled migration code and performed a read-only dry run against real local state; supports its public project/chat catalogs and new identity field |
| Codex 26.1209.41427 | Read-only switch preflight passed with real local state on Apple Silicon, including a missing projectless-chat list in SQLite. |
| Switcher 0.1.19 | 87 core tests, including SQLite migration and missing-list regressions, and 2 isolated desktop lifecycle tests passed |
| Codex 26.1103.41825 | Earlier limited Apple Silicon tests covered project visibility, continuing existing chats across accounts, and project creation/renaming/deletion. Later versions exposed exit and storage compatibility issues; those tests are not a permanent compatibility guarantee |
| Apple Silicon | Build, execution and local checks on an M4 Pro development Mac |
| Intel | Native x86_64 download; release CI builds, tests and checks mock UI initialization, layout and resources on an Intel runner. Intel hosted VMs lack a usable Metal device, so GPU rendering is not accepted there. Real Codex switching has not been accepted on a physical Intel Mac |

The switcher supports legacy JSON snapshots and shared catalogs. After Codex migrates to SQLite, the switcher reads desktop identity and shared catalogs from the database in read-only mode. An unknown or conflicting format stops the switch before credential writes.

## Data and operating limits

- Supports the `~/.codex/auth.json` **file** credential mode and the desktop app with bundle ID `com.openai.codex`; its installation path may be `/Applications/ChatGPT.app`. Custom `CODEX_HOME`, Keychain/auto storage and forced-workspace policies are outside the verified scope.
- Saved account copies live in `~/Library/Application Support/CodexAccounts/`, with `0700` directory and `0600` file permissions. **Credentials are local files, not Keychain-encrypted storage.** Do not share or commit this directory.
- Newer Codex builds already share public project/chat catalogs; legacy builds use a validated current view to align the target. The tool does not copy chat databases or modify configuration, Skills, chat content or SQLite data.
- Without a reliable live task-status endpoint, task status is unknown: the tool tries a normal quit and may then force-quit identified target processes after a timeout. Finish or stop your work first.
- The checkmark confirms local identity. It does not guarantee an online model request or MCP authorization. Automatically restoring the selected chat is not implemented.

## Build from source

Install Xcode or a suitable Swift/macOS SDK, then run from the repository root:

```sh
# Apple Silicon
zsh app/scripts/package-release.sh arm64

# Intel (cross-compilation is supported; running needs matching hardware or Rosetta)
zsh app/scripts/package-release.sh x86_64

# Core tests
cd app
swift test --filter AccountCoreTests

# Full tests, including an isolated GUI app; requires a macOS graphical session
zsh scripts/test-desktop-lifecycle.sh
```

Apps are written to `app/dist/<architecture>/Codex Accounts.app`. ZIPs and checksums are written to `release-assets/`. GitHub Actions builds on separate Apple Silicon and Intel runners and publishes both packages when a `v*` tag is pushed.

## Feedback and license

Open an [issue](https://github.com/bobyunchaozhang/codex-accounts-switcher/issues) with the switcher version, Codex version, Mac chip, steps and exact error. Redact emails, chat content and tokens first.

Source code is under the [MIT License](LICENSE). The application and menu bar Like icon is by [Streamline](https://github.com/webalys-hq/streamline-vectors), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Icon modifications, attribution and font licenses are listed in [Third-party notices](THIRD_PARTY_NOTICES.md). This is an independent project and is not affiliated with OpenAI or Streamline.
