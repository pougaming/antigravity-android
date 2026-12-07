#!/usr/bin/env bash
# build_apk.sh - Master orchestrator for building, dexing, packaging, and signing Antigravity APK.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
export BUILD_DIR="$PROJECT_ROOT/build"
export DIST_DIR="$PROJECT_ROOT/dist"
export APP_DIR="$PROJECT_ROOT/app"
export TOOLS_DIR="$PROJECT_ROOT/tools"

if [ -d "/data/user/0/com.agy.dev/files" ] && [ -w "/data/user/0/com.agy.dev/files" ]; then
    export HOME="/data/user/0/com.agy.dev/files"
    export PATH="/data/user/0/com.agy.dev/files/usr/bin:$PATH"
elif [ -d "/data/user/0/com.agy/files" ] && [ -w "/data/user/0/com.agy/files" ]; then
    export HOME="/data/user/0/com.agy/files"
    export PATH="/data/user/0/com.agy/files/usr/bin:$PATH"
fi
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
if [ -z "${AGY_BASH:-}" ]; then
    if command -v cygpath >/dev/null 2>&1 && [ -x "${BASH:-}" ]; then
        export AGY_BASH="$(cygpath -m "$BASH")"
    else
        export AGY_BASH="${BASH:-bash}"
    fi
fi

# On Windows (Git Bash / MSYS), auto-add Android SDK build-tools to PATH if needed.
if [[ "${OSTYPE:-}" == msys* || "${OSTYPE:-}" == cygwin* ]] || command -v cygpath >/dev/null 2>&1; then
    if ! command -v aapt >/dev/null 2>&1; then
        for sdk_root in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "${LOCALAPPDATA:-}/Android/Sdk"; do
            [ -n "$sdk_root" ] || continue
            sdk_posix="$(cygpath -u "$sdk_root" 2>/dev/null || printf '%s' "$sdk_root")"
            if [ -d "$sdk_posix/build-tools" ]; then
                latest_bt="$(ls -1d "$sdk_posix/build-tools"/* 2>/dev/null | sort -V | tail -n 1 || true)"
                if [ -n "$latest_bt" ] && [ -d "$latest_bt" ]; then
                    export PATH="$latest_bt:$PATH"
                    break
                fi
            fi
        done
    fi
fi

# Resolve apksigner command (supports native apksigner or build-tools/lib/apksigner.jar on Windows).
if [ -z "${APKSIGNER_JAR:-}" ] && command -v aapt >/dev/null 2>&1; then
    _aapt_dir="$(dirname "$(command -v aapt)")"
    if [ -f "$_aapt_dir/lib/apksigner.jar" ]; then
        export APKSIGNER_JAR="$_aapt_dir/lib/apksigner.jar"
    fi
fi

export FAST_BUILD=0
export DEV_MODE=0
export NO_BYPASS="${NO_BYPASS:-1}"
if [ "${REGION_BYPASS:-0}" = "1" ] || [ "${BYPASS:-0}" = "1" ]; then export NO_BYPASS=0; fi
if [ "${SKIP_GATES:-0}" = "1" ]; then export NO_BYPASS=1; fi
export CUSTOM_PREFIX=""
export CUSTOM_OUT=""

while [ $# -gt 0 ]; do
    case "$1" in
        --fast)
            export FAST_BUILD=1
            shift
            ;;
        --dev|-d)
            export DEV_MODE=1
            shift
            ;;
        --bypass|--region-bypass)
            export NO_BYPASS=0
            shift
            ;;
        --no-bypass|--nobypass|--no-region-bypass|--skip-gates|--no-gates|--standard)
            export NO_BYPASS=1
            shift
            ;;
        --prefix)
            export CUSTOM_PREFIX="$2"
            shift 2
            ;;
        --out|-o)
            export CUSTOM_OUT="$2"
            shift 2
            ;;
        *)
            echo "[WARNING] Unknown argument: $1" >&2
            shift
            ;;
    esac
done

BASE_PREFIX="${CUSTOM_PREFIX:-antigravity}"

if [ -n "$CUSTOM_OUT" ]; then
    OUT_APK="$CUSTOM_OUT"
    EDITION_LABEL="CUSTOM OUTPUT ($OUT_APK)"
elif [ "$DEV_MODE" = "1" ]; then
    if [ "$NO_BYPASS" = "0" ]; then
        OUT_APK="$DIST_DIR/${BASE_PREFIX}-dev-region-bypass.apk"
        EDITION_LABEL="DEV EDITION WITH REGION BYPASS (com.agy.dev, port 45158, debuggable)"
    else
        OUT_APK="$DIST_DIR/${BASE_PREFIX}-dev.apk"
        EDITION_LABEL="DEV EDITION STANDARD (com.agy.dev, port 45158, debuggable, standard gates)"
    fi
else
    if [ "$NO_BYPASS" = "0" ]; then
        OUT_APK="$DIST_DIR/${BASE_PREFIX}-region-bypass.apk"
        EDITION_LABEL="RELEASE EDITION WITH REGION BYPASS (com.agy, port 45157, with account eligibility bypass)"
    else
        OUT_APK="$DIST_DIR/${BASE_PREFIX}.apk"
        EDITION_LABEL="RELEASE EDITION STANDARD (com.agy, port 45157, original gates)"
    fi
fi


echo "============================================================"
echo "  ANTIGRAVITY V2 APK BUILD PIPELINE"
echo "  $EDITION_LABEL"
if [ "$FAST_BUILD" = "1" ]; then
    echo "  [MODE: FAST ITERATION (UNCOMPRESSED ASSETS & CACHE)]"
fi
echo "============================================================"

# Check host tools
for tool in python3 aapt javac java; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "[ERROR] Missing required build tool: $tool" >&2
        exit 1
    fi
done
if ! command -v apksigner >/dev/null 2>&1 && [ -z "${APKSIGNER_JAR:-}" ]; then
    echo "[ERROR] Missing required build tool: apksigner (or APKSIGNER_JAR)" >&2
    exit 1
fi

# Clean previous build artifacts
echo "[*] Cleaning build directories..."
rm -rf "$BUILD_DIR/gen" "$BUILD_DIR/res" "$BUILD_DIR/obj" "$BUILD_DIR/dex" "$BUILD_DIR/staging" \
       "$BUILD_DIR/unaligned.apk" "$BUILD_DIR/aligned.apk"
mkdir -p "$BUILD_DIR/gen" "$BUILD_DIR/res" "$BUILD_DIR/obj" "$BUILD_DIR/dex" "$BUILD_DIR/staging" "$DIST_DIR"

# Phase 01: Config Generation (creates BuildConfig.java, gen.xml, and build/AndroidManifest.xml)
echo -e "\n>>> [1/8] Generating Configs..."
python3 "$SCRIPT_DIR/01_gen_config.py" "$BUILD_DIR"

TARGET_MANIFEST="$BUILD_DIR/AndroidManifest.xml"

# Phase 02: Generate R.java
echo -e "\n>>> [2/8] Generating R.java..."
bash "$SCRIPT_DIR/02_r_java.sh" "$BUILD_DIR/gen" "$TARGET_MANIFEST" "$APP_DIR/src/main/res" "$TOOLS_DIR/android.jar" "$BUILD_DIR/res"

# Phase 03: Compile Java Sources
echo -e "\n>>> [3/8] Compiling Java Sources..."
bash "$SCRIPT_DIR/03_compile_java.sh" "$BUILD_DIR/obj" "$BUILD_DIR/gen" "$APP_DIR/src/main/java" "$TOOLS_DIR/android.jar"

# Phase 04: D8 Dexing
echo -e "\n>>> [4/8] Converting Bytecode to classes.dex (D8)..."
bash "$SCRIPT_DIR/04_dex.sh" "$BUILD_DIR/dex" "$BUILD_DIR/obj" "$TOOLS_DIR/r8.jar" "$TOOLS_DIR/android.jar" 24

# Phase 05: Stage Assets
echo -e "\n>>> [5/8] Staging Runtime and Web Assets..."
STAGE_FLAGS=()
if [ "$NO_BYPASS" = "1" ]; then
    STAGE_FLAGS+=(--no-bypass)
else
    STAGE_FLAGS+=(--region-bypass)
fi
python3 "$SCRIPT_DIR/05_stage_assets.py" "$BUILD_DIR/staging" "${STAGE_FLAGS[@]}"

# Phase 06: Package Unaligned APK
echo -e "\n>>> [6/8] Packaging Unaligned APK..."
bash "$SCRIPT_DIR/06_package.sh" "$BUILD_DIR/unaligned.apk" "$TARGET_MANIFEST" "$APP_DIR/src/main/res" "$TOOLS_DIR/android.jar" "$BUILD_DIR/staging/assets" "$BUILD_DIR/dex/classes.dex" "$BUILD_DIR/res"

# Phase 07: ZipAlign
echo -e "\n>>> [7/8] ZipAligning APK..."
python3 "$SCRIPT_DIR/align.py" "$BUILD_DIR/unaligned.apk" "$BUILD_DIR/aligned.apk" 4

# Phase 08: Sign and Verify APK
echo -e "\n>>> [8/8] Signing and Verifying APK..."
bash "$SCRIPT_DIR/08_sign.sh" "$BUILD_DIR/aligned.apk" "$OUT_APK" "$TOOLS_DIR/debug.keystore"
bash "$SCRIPT_DIR/09_verify.sh" "$OUT_APK"

# Preserve a copy of the signing keystore alongside dist artifacts for in-place updates
if [ -f "$TOOLS_DIR/debug.keystore" ]; then
    mkdir -p "$DIST_DIR"
    cp -f "$TOOLS_DIR/debug.keystore" "$DIST_DIR/antigravity-signing.keystore"
    if [ -f "$PROJECT_ROOT/keystore-backup/KEYSTORE_INFO.txt" ]; then
        cp -f "$PROJECT_ROOT/keystore-backup/KEYSTORE_INFO.txt" "$DIST_DIR/KEYSTORE_INFO.txt"
    fi
fi

echo "============================================================"
echo "  BUILD SUCCESSFUL! APK CREATED:"
echo "  $OUT_APK ($(wc -c < "$OUT_APK" | tr -d ' ') bytes)"
echo "============================================================"
