#!/usr/bin/env bash
# Builds, tests and signs the Android APK locally, the same steps CI runs (.github/workflows/godot.yml).
# Usage: scripts/build.sh [OUTPUT.apk]            (default: build/victor-zombies.apk)
# Needs: godot 4.7.2 (GODOT or on PATH) with matching export templates, a JDK 17+, the Android SDK
#        (ANDROID_HOME with platform-tools, platforms;android-35, build-tools;35.0.0), unzip, openssl.
# Signing: set VOZ_KEYSTORE_PATH, VOZ_KEYSTORE_PASSWORD, VOZ_KEY_ALIAS, VOZ_KEY_PASSWORD to update an installed
#          copy in place. Without them a throwaway key is made and the APK must be installed fresh.
# Options (env): SKIP_TESTS=1 skips the unit tests and the scene check; SKIP_EXPORT=1 stops after the tests.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd); cd "$REPO"
OUT=$(realpath -m "${1:-build/victor-zombies.apk}")
GODOT=${GODOT:-godot}
VERSION=4.7.2; RELEASE=stable

command -v "$GODOT" >/dev/null || { echo "godot not found: set GODOT=/path/to/godot" >&2; exit 1; }
"$GODOT" --version | grep -q "^$VERSION\." || { echo "need Godot $VERSION, found $("$GODOT" --version)" >&2; exit 1; }

echo "== import"; "$GODOT" --headless --import >/dev/null 2>&1 || true
if [ -z "${SKIP_TESTS:-}" ]; then
  echo "== unit tests (GUT)"
  "$GODOT" --headless -s addons/gut/gut_cmdln.gd -gexit 2>&1 | tee build.gut.txt | tail -8
  grep -q "All tests passed" build.gut.txt || { echo "unit tests failed (see build.gut.txt)" >&2; exit 1; }
  rm -f build.gut.txt
  echo "== scene self-check"
  "$GODOT" --headless --fixed-fps 60 -- --check > build.check.txt 2>&1 && ok=1 || ok=0
  grep -a "\[check\] .* passed,\|FAIL" build.check.txt || true
  rm -f build.check.txt
  [ "$ok" = 1 ] || { echo "scene self-check failed" >&2; exit 1; }
fi
[ -n "${SKIP_EXPORT:-}" ] && { echo "stopped before export (SKIP_EXPORT)"; exit 0; }

: "${ANDROID_HOME:?set ANDROID_HOME to the Android SDK}"
TPL="$HOME/.local/share/godot/export_templates/$VERSION.$RELEASE"
[ -d "$TPL" ] || { echo "export templates missing: $TPL" >&2; exit 1; }
JAVA_DIR=${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}

echo "== android export settings"
mkdir -p "$HOME/.config/godot"
cat > "$HOME/.config/godot/editor_settings-4.7.tres" <<EOT
[gd_resource type="EditorSettings" format=3]
[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_DIR"
EOT
if [ ! -d android/build ]; then   # gradle build template, git-ignored
  mkdir -p android/build; unzip -q "$TPL/android_source.zip" -d android/build
  printf '%s' "$VERSION.$RELEASE" > android/.build_version; touch android/build/.gdignore
fi

echo "== keystore"
if [ -z "${VOZ_KEYSTORE_PATH:-}" ]; then
  KS=$(mktemp -d)/throwaway.jks; trap 'rm -rf "$(dirname "$KS")"' EXIT
  P=$(openssl rand -hex 12)
  keytool -genkeypair -keystore "$KS" -alias dev -keyalg RSA -keysize 2048 -validity 30 -storepass "$P" -keypass "$P" -dname "CN=Victor Zombies dev" >/dev/null 2>&1
  export VOZ_KEYSTORE_PATH=$KS VOZ_KEYSTORE_PASSWORD=$P VOZ_KEY_ALIAS=dev VOZ_KEY_PASSWORD=$P
  echo "warning: signed with a throwaway key; this cannot update an installed copy" >&2
fi

echo "== export release APK"
mkdir -p "$(dirname "$OUT")"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$VOZ_KEYSTORE_PATH" GODOT_ANDROID_KEYSTORE_RELEASE_USER="$VOZ_KEY_ALIAS" GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$VOZ_KEYSTORE_PASSWORD"
"$GODOT" --headless --export-release Android "$OUT"
test -s "$OUT"
echo "== sign (v2+v3) and verify"
tools/sign_apk.sh "$OUT"
echo "built $OUT"
