#!/usr/bin/env bash
# 09_verify.sh - Verifies APK signature scheme and integrity using apksigner.
set -euo pipefail

APK="${1:-$DIST_DIR/antigravity.apk}"

echo "[*] [09_verify] Verifying APK signature..."
[ -f "$APK" ] || { echo "Error: APK not found: $APK" >&2; exit 1; }

if [ -n "${APKSIGNER_JAR:-}" ] && [ -f "$APKSIGNER_JAR" ]; then
    if command -v cygpath >/dev/null 2>&1; then
        java -jar "$(cygpath -m "$APKSIGNER_JAR")" verify --verbose "$(cygpath -m "$APK")"
    else
        java -jar "$APKSIGNER_JAR" verify --verbose "$APK"
    fi
else
    apksigner verify --verbose "$APK"
fi
echo "[SUCCESS] [09_verify] APK verification PASSED: $APK"
