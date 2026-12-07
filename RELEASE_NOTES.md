# Antigravity for Android v2.5.0 (Core v2.38.0)

## Release Package Specification

| Package File | Application ID | Runtime Port | Description |
| :--- | :--- | :--- | :--- |
| **`antigravity.apk`** | `com.agy` | 45157 | Standard production release updated to Antigravity v2.38.0 (Orchestrator mode, official Google sign-in & deep-link fixes). |
| **`SHA256SUMS.txt`** | — | — | Cryptographic SHA-256 checksum for package integrity verification. |

---

## Changelog (v2.5.0)

### 1. Upstream Update to Antigravity v2.38.0
* **Core Engine (`language_server`):** Updated native Linux ARM64 `language_server` binary (Go 1.26, `227,562,472` bytes) to official Antigravity `v2.38.0`.
* **Web UI Frontend:** Updated local React web bundle (`web/main.js`, Tailwind CSS, Prism components, `page_agent_bundle.js`, `page_facade_bundle.js`, `voices/`, `workers/shiki_worker.js`) to `v2.38.0` while preserving `Desktop Mode` injection in Appearance settings and `interactive-widget=resizes-content` viewport sizing.
* **Core Launch & Config Alignment:** Added v2.38.0 CLI flags (`--api_server_url`, `--cloud_code_endpoint`) in `RuntimeManager`, exported `ANTIGRAVITY_SERVER_CSRF_TOKEN` in `CoreEnvironment`, aligned `appVersion` to `2.38.0` in `EngineConfigJson`, and synced `agy_session_csrf_token` across restarts.

### 2. Orchestrator Mode Support
* **Model & Orchestrator Routing:** Full support for Antigravity v2.38.0 **Orchestrator** mode and model-effort selection.
* **Touch-Friendly Selector (`touch_model_menu`):** Added support for `[data-testid="model-selector-orchestrator"]` and `[data-testid="model-selector-orchestrator-model"]` in Desktop Mode while preserving native mobile bottom-sheet drill-down (`.agy-overlay-item`).

### 3. Android OAuth Sign-In & Session Reliability Fixes
* **Dedicated OAuth Deep-Link Trampoline (`OAuthCallbackActivity`):** Registered `antigravity://oauth-success` and `antigravity://auth-success` in `AndroidManifest.xml` to cleanly return from Chrome/external browsers to the active launcher task without spawning duplicate WebView instances.
* **Preserve Login Streams While Authenticating:** Removed `webView.pauseTimers()` in `WebViewLifecycle.pause()` so inflight ConnectRPC login streams and JS promises do not freeze while the user signs in via an external browser.
* **Automatic Token Recovery on Resume:** Added `handleAuthReturnIntent` and `onResume` token polling (`OAuthTokenStore.hasToken`) in `MainActivity` to dispatch `focus`/`visibilitychange`/`agy:host-resume` and reload out of Sign-In automatically once a persisted OAuth token is detected.
* **URL Opener & Matcher Fixes:** Updated `ShellBridgeInstaller.writeOpenUrlShim` (`BRIDGE_FORMAT = 3`) to scan all `"$@"` arguments for `http://`/`https://` URLs instead of only `$1`, and updated `OpenUrlWatcher` / `AuthUrlMatcher` for `/o/oauth2`, `antigravity.google/auth`, and `/oauth`.

### 4. ARMv8.0-A Compatibility, Warm-Start Caching & Builder Improvements
* **Position-Independent Binary Patches:** Updated `crash_suppressor.py` to match ARM64 `go/sigill-fail-fast` CPU feature checks and preinit `ldaddal` atomic instructions position-independently for `v2.38.0`, and adjusted `sigill_handler.py` / `resolv_redirect.py` for single-ELF counts (`1..2`).
* **Warm-Start Web Asset Cache Fix:** Fixed `CoreInstaller.isWebExtracted()` to verify `generated/main.js` instead of raw `main.js`, avoiding re-extracting 539 web assets on every warm launch.
* **Cross-Platform APK Builder & Keystore Preservation:** Added Windows Git Bash + Android SDK build-tools support alongside Linux/Android userspace, normalized forward-slash zip entries, and backed up the consistent signing keystore (`tools/debug.keystore` -> `keystore-backup/antigravity-signing.keystore`) for seamless in-place upgrades.

### 5. Credits & Acknowledgements
* **Original Project:** Created by [@werdio325-png](https://github.com/werdio325-png) ([werdio325-png/antigravity-android](https://github.com/werdio325-png/antigravity-android)) — native Bionic/Glibc userspace runtime, patch engine, Android host, Shizuku bridge, `pkg` manager, and `agy-daemon`.
* **Fork Updates (`v2.5.0`):** Maintained by [@pougaming](https://github.com/pougaming).

---

# Antigravity for Android v2.4.1

## Спецификация пакетов релиза

| Файл пакета | Идентификатор приложения | Порт рантайма | Описание |
| :--- | :--- | :--- | :--- |
| **`antigravity.apk`** | `com.agy` | 45157 | Стандартная редакция с оригинальными проверками Google (чистая версия без модификаций кода аутентификации). |
| **`antigravity-region-bypass.apk`** | `com.agy` | 45157 | Редакция с обходом проверки учетных записей (позволяет авторизоваться под аккаунтами, блокируемыми со стороны Google; требует наличия сетевого туннеля/VPN). |
| **`SHA256SUMS.txt`** | — | — | Криптографические контрольные суммы бинарных файлов. |

---

## Изменения и исправления (v2.4.1)

### 1. Поддержка встроенного веб-терминала и спавнера PTY (PR #19)
* **Низкоуровневый бинарный патч PTY-шеллы:** Устранено аварийное завершение терминала из-за отсутствия `/bin/bash` на Android. Реализован модульный бинарный патч с сохранением длины строки (`/bin/bash` ➔ `/bin///sh`, ровно 9 байт), безопасно перенаправляющий запросы спавнера ядра в системный шелл Android без сдвига смещений ELF-секций.
* **Приоритетная иерархия `$SHELL` в супервизоре процесса (`CoreEnvironment`):** Вместо жестко заданного `runtime/bin/bash` выстроена отказоустойчивая цепочка разрешения шелла:
  1. `$PREFIX/bin/bash` (полноценный bash окружения пользователя со всей поддержкой `.bashrc`, автодополнения и истории);
  2. `runtime/bin/bash` (встроенный bridge-рантайм);
  3. `/system/bin/sh` (гарантированный системный шелл Android).
* **Эмуляция терминала и база `terminfo`:** В окружение процесса добавлен экспорт `TERM=xterm-256color` и автоматическое подключение каталога `TERMINFO` из `$PREFIX/share/terminfo`, что предотвращает артефакты и искажения цветов и управляющих последовательностей ANSI в интерактивных консольных программах (`nano`, `htop`, mc).

### 2. Повышение стабильности локальной сборки пакетов (AAPT)
* В этапы сборки ресурсов `modules/builder/02_r_java.sh` и `modules/builder/06_package.sh` добавлен экспорт `export ANDROID_DATA="${ANDROID_DATA:-/data}"`. Это устраняет сбои компилятора `aapt` с кодом `SIGABRT (134)` при сборке APK непосредственно внутри ARM64 Android userspace.

---

## Ранее реализованные ключевые возможности (v2.4.0)

### 1. Безопасность и изоляция данных (Issue #6)
* Из релизных сборок полностью удален атрибут `android:debuggable="true"`.
* Устранена уязвимость, позволявшая локальному пользователю или стороннему приложению через `run-as com.agy` считывать OAuth-токены сессий и внутренние файлы конфигурации.
* Флаг отладки изолирован исключительно в dev-сборке (`com.agy.dev`).

### 2. Системный диалог выбора файлов (Issue #8)
* Устаревший ограниченный интерфейс Storage Access Framework (SAF) заменен на нативный системный Intent-селектор Android.
* Обеспечен прямой доступ к файлам, изображениям, видео и архивам из Галереи, Google Фото и любых сторонних файловых менеджеров.
* Реализовано автоматическое сохранение постоянных разрешений на чтение (`Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION`).

### 3. Совместимость с процессорами архитектуры ARMv8.0-A
* Добавлена библиотека динамической эмуляции атомарных инструкций `liblse_compat.so` и низкоуровневый перехватчик `sigill_handler`.
* Устранены аварийные завершения с кодом `SIGILL: illegal instruction` на устройствах с чипсетами Qualcomm Snapdragon 680/685 (Cortex-A53 / Redmi Note 12).

### 4. Оптимизация авторизации OAuth
* Полностью устранен дисковый опрос (polling с интервалом 80 мс) и создание промежуточных файлов при входе в учетную запись.
* Захват URL авторизации переведен на прямой перехват стандартного потока вывода ядра (stdout) с мгновенной отправкой Intent в системный браузер.

### 5. Аппаратный интерфейс фонарика
* Добавлена консольная утилита управления вспышкой камеры: `torch on` / `torch off`.

### 6. Фоновый планировщик задач (`agy-daemon`)
* Реализован системный микро-демон (<10 МБ RAM, 0% CPU в режиме ожидания) для выполнения отложенных и периодических задач по расписанию (cron, интервалы).
* Добавлена поддержка отслеживания изменений файлов и отправка нативных уведомлений в панель Android через `agy-notify`.

### 7. Диагностика запуска ядра
* В интерфейс ошибки инициализации сервера добавлены действия «Copy Logs» и «Save Logs» для быстрого экспорта журнала сбоя в буфер обмена или файл.

### 8. Модульная структура конвейера сборки
* Исходный код разнесен по изолированным модулям: `modules/patches`, `modules/runner`, `modules/builder`.
* Внедрена аргументная передача параметров компиляторам `@java_sources.txt` и `@class_files.txt`, исключающая ошибку переполнения буфера командной строки ядра Linux (`ARG_MAX` / `E2BIG`).

---

## Обновление и совместимость

Все сборки подписаны постоянным ключом проекта. Обновление устанавливается поверх предыдущих версий 2.x без удаления приложения. Пользовательские проекты в каталоге `Documents`, рабочее окружение и сессии полностью сохраняются.
