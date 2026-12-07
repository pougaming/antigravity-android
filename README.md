<div align="center">

  <img src="docs/assets/logo.png" alt="Antigravity" width="88" height="88" style="border-radius: 20px;" />

  # Antigravity for Android

**Autonomous AI development environment running natively on Android & ARM64 — updated to Antigravity v2.38.0 with Orchestrator mode.**

  [![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?style=flat-square&logo=android&logoColor=white)](https://android.com)
  [![Arch](https://img.shields.io/badge/ARM64-v8.0--A%2B-blue?style=flat-square)](https://arm.com)
  [![Version](https://img.shields.io/badge/Version-2.5.0-blueviolet?style=flat-square)](https://github.com/pougaming/antigravity-android/releases)
  [![Core](https://img.shields.io/badge/Core-v2.38.0-0ea5e9?style=flat-square)](https://antigravity.google)
  [![License](https://img.shields.io/badge/License-Apache_2.0-orange?style=flat-square)](LICENSE)

  <br/>

  <p align="center">
    <img src="docs/assets/screenshot_model_selector.jpg" alt="Model Selector with Orchestrator" width="250" style="border-radius: 12px; border: 1px solid rgba(128,128,128,0.2);" />
    &nbsp;&nbsp;
    <img src="docs/assets/screenshot_orchestrator_menu.png" alt="Orchestrator Mode Menu" width="250" style="border-radius: 12px; border: 1px solid rgba(128,128,128,0.2);" />
    &nbsp;&nbsp;
    <img src="docs/assets/screenshot_orchestrator_settings.jpg" alt="Orchestrator Settings" width="250" style="border-radius: 12px; border: 1px solid rgba(128,128,128,0.2);" />
  </p>

</div>

---

### Overview

**Antigravity for Android** brings Google Antigravity's autonomous agentic coding environment directly to mobile hardware.

No PRoot, chroot, or virtualization overhead. Antigravity runs **bare-metal inside native Android userspace (Bionic + Glibc loader)**, unleashing the full read/write speed of UFS storage and physical CPU cores. Driven by Gemini models and **Orchestrator mode**, the agent inspects repositories, plans multi-step changes, authors code across files, compiles binaries, and runs tests completely on-device.

---

### Highlights in v2.5.0

* **Antigravity v2.38.0 Core & Web UI:** Updated native ARM64 `language_server` (Go 1.26) and React web frontend to official Antigravity `v2.38.0`.
* **Orchestrator Mode Support:** Full support for Antigravity's Orchestrator model routing, with touch-friendly Orchestrator and model-effort menus in both native mobile sheet and Desktop Mode.
* **Reliable Android Sign-In (OAuth):**
  * Dedicated `OAuthCallbackActivity` deep-link trampoline (`antigravity://oauth-success` & `antigravity://auth-success`) returning cleanly from Chrome/external browsers without creating duplicate WebView tasks.
  * Preserves WebView timers and inflight ConnectRPC login streams while authenticating in an external browser, with automatic session recovery on resume.
  * Fixed multi-argument URL detection in `xdg-open` shell shims and `OpenUrlWatcher`.
* **Universal ARMv8.0-A Support:** Position-independent CPU feature check & preinit `ldaddal` atomic patches plus `liblse_compat.so` for older ARM64 CPUs (e.g., Snapdragon 660/680/685).
* **Desktop Mode & Native Splash:** Canvas-based dot splash (~40 MB RAM saved) and instant Desktop Mode toggle in Appearance settings for tablets, external keyboards, and Samsung DeX.
* **Background Micro-Daemon (`agy-daemon`):** Lightweight background task runner (<10 MB RAM) with cron scheduler, file watcher, and native notifications.

---

### Key Features

* **Autonomous Agent & Orchestrator:** Plans tasks, delegates implementation, edits code across project trees, executes shell tools, and fixes build errors.
* **Elevated Control (Shizuku):** Direct ADB-level operations (`uid=2000`) without root for package installs and system diagnostics.
* **Built-in `pkg` Manager:** Fast package manager installing development runtimes (`git`, `python`, `nodejs`, `clang`) from Termux repos.
* **Adaptive Viewports:** Touch-first mobile UI with optional Desktop Mode layout.
* **In-Place Upgrades:** Consistent project keystore (`tools/debug.keystore` & `keystore-backup/`) lets you install APK updates over existing installations without uninstalling or losing workspace/session data.

---

### Quick Start

1. **Download APK** from [Releases](https://github.com/pougaming/antigravity-android/releases):
   * `antigravity.apk` — standard release (`com.agy`, port `45157`).
   * `SHA256SUMS.txt` — checksum for integrity verification.
2. **Grant Storage Permission** (`All Files Access`). *(Optional: enable Shizuku for ADB-level shell access)*.
3. **Sign In** with your Google account when prompted (opens in your default browser and returns automatically to the app).
4. **Install Runtimes** via terminal or agent:
   ```bash
   pkg update && pkg install git python nodejs
   ```

---

### Building & Testing

Supports building on **Linux**, **Android ARM64 userspace**, and **Windows (Git Bash + Android SDK build-tools)**:

```bash
# Build standard release APK (dist/antigravity.apk):
bash build.sh

# Run all module test suites:
bash test_all_modules.sh
```

#### In-Place Upgrades & Signing Keystore

The embedded keystore at `tools/debug.keystore` (backed up in `keystore-backup/antigravity-signing.keystore` with credentials in `keystore-backup/KEYSTORE_INFO.txt`) is preserved across builds so updated APKs can be installed directly over existing versions (`pm install -r` or standard APK install) without losing `~/.gemini` sessions or local projects.

---

### Repository Structure

```text
antigravity-android/
├── config/             # App constants (app.env), paths, and AI rules
├── modules/            # Decoupled core modules
│   ├── core/           # Pristine v2.38.0 binary unpacking, glibc loader, shims, manifest
│   ├── patches/        # Binary patch engine (syscalls, resolv, sigill, ARMv8.0-A, PTY)
│   ├── io/             # High-performance I/O Bus: event broker, FIFO pipes, sockets
│   ├── env/            # Path resolver, diagnostics, Flight Recorder logs, CLI
│   ├── builder/        # Cross-platform Gradle-free APK builder (javac, D8, aapt, apksigner)
│   └── runner/         # Standalone runtime preparation, port probe, E2E tests
├── app/                # Android host app (native splash, WebView, OAuth deep-link, bridges)
├── web/                # Local v2.38.0 web frontend, Orchestrator touch menu, Desktop Mode, themes
├── env/                # Bionic userspace, Termux overlay, pkg manager, liblse_compat
├── keystore-backup/    # Consistent signing keystore backup & certificate info
├── docs/assets/        # Screenshots, banners, and diagrams
├── build.sh            # Root APK build script
└── test_all_modules.sh # Test suite for all 6 modules
```

> [!TIP]
> Each module in `modules/`, `app/`, `web/`, and `env/` includes its own dedicated `README.md` with technical documentation.

---

### FAQ & Troubleshooting

<details>
<summary><b>How do I download and install Antigravity for Android?</b></summary>

Download `antigravity.apk` from the [Releases](https://github.com/pougaming/antigravity-android/releases) page, install the APK on an Android 7.0+ ARM64 device, and grant **All Files Access** permission when prompted so the agent can read and edit your local repositories.

</details>

<details>
<summary><b>How do I enable and configure Orchestrator Mode on Android?</b></summary>

Open the **Model** selector in the chat composer and choose **Orchestrator** to pick your planner model, or open **Settings -> Orchestrator Settings** to customize both the **Orchestrator Model** (e.g., Gemini 4 Carbon / Gemini 4 Neon) and **Executor Model** (e.g., Gemini 4 Hydrogen). Works in both mobile view and Desktop Mode.

</details>

<details>
<summary><b>What happens during Google Sign-In on Android?</b></summary>

Google blocks OAuth inside embedded WebViews, so tapping **Sign in** opens your device's default browser. After completing login, the `antigravity://oauth-success` deep link automatically brings you back into the app via `OAuthCallbackActivity` and refreshes your session without losing background state.

</details>

<details>
<summary><b>Which Android devices are supported?</b></summary>

Any **ARM64 (aarch64)** device running **Android 7.0 (API 24) or newer** is supported, including older **ARMv8.0-A** chipsets (such as Snapdragon 660/680/685) thanks to `liblse_compat.so` and position-independent CPU/atomic compatibility patches.

</details>

<details>
<summary><b>Can I update Antigravity for Android without uninstalling?</b></summary>

Yes. All official releases are signed with the same project keystore (`tools/debug.keystore`), so you can install newer APKs directly over older v2.x builds without uninstalling or losing `~/.gemini` sessions, skills, or projects.

</details>

---

### Credits & Acknowledgements

* **Original Project & Architecture:** Created by [@werdio325-png](https://github.com/werdio325-png) — [werdio325-png/antigravity-android](https://github.com/werdio325-png/antigravity-android).
  Full credit goes to the original author for the native Bionic/Glibc userspace runtime, modular patch engine, Android WebView host, System Gateway, Shizuku integration, `pkg` manager, and `agy-daemon`.
* **Upstream Platform:** Google Antigravity ([antigravity.google](https://antigravity.google)).
* **Fork Maintainer (`v2.5.0+`):** [@pougaming](https://github.com/pougaming) — updated core & web UI to Antigravity `v2.38.0` (Orchestrator mode) and Android OAuth sign-in fixes.

---

<div align="center">
  <sub>Forked from <a href="https://github.com/werdio325-png/antigravity-android">werdio325-png/antigravity-android</a> &bull; Licensed under the <a href="LICENSE">Apache 2.0 License</a></sub>
</div>
