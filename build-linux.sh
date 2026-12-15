#!/usr/bin/env bash
# 无 Gradle 的 Linux 构建脚本。需要 JDK 17+、Android SDK 工具与 python3。
# 可通过环境变量指定工具：
#   ANDROID_JAR  AAPT2  D8  ZIPALIGN  APKSIGNER
#   KEYSTORE  KEYSTORE_PASS  KEY_PASS
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/aikey-build.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
SKIP_TESTS=0
[ "${1:-}" = "--skip-tests" ] && SKIP_TESTS=1

VERSION="$(sed -n 's/.*android:versionName="\([^"]*\)".*/\1/p' "$ROOT/AndroidManifest.xml" | head -n 1)"
VERSION_CODE="$(sed -n 's/.*android:versionCode="\([0-9]*\)".*/\1/p' "$ROOT/AndroidManifest.xml" | head -n 1)"
[ -n "$VERSION" ] && [ -n "$VERSION_CODE" ] || { echo "读取版本号失败"; exit 1; }

if [ -z "${ANDROID_JAR:-}" ] && [ -n "${ANDROID_HOME:-}" ]; then
    ANDROID_JAR="$(ls -d "$ANDROID_HOME"/platforms/android-*/android.jar 2>/dev/null | sort -V | tail -n 1 || true)"
fi
if [ -z "${ANDROID_JAR:-}" ] || [ ! -f "$ANDROID_JAR" ]; then
    echo "缺少 ANDROID_JAR，请设置环境变量"
    exit 1
fi

BT_DIR=""
if [ -n "${ANDROID_HOME:-}" ] && [ -d "$ANDROID_HOME/build-tools" ]; then
    BT_DIR="$(ls -d "$ANDROID_HOME"/build-tools/* 2>/dev/null | sort -V | tail -n 1 || true)"
fi
AAPT2="${AAPT2:-${BT_DIR:+$BT_DIR/aapt2}}"
D8="${D8:-${BT_DIR:+$BT_DIR/d8}}"
ZIPALIGN="${ZIPALIGN:-${BT_DIR:+$BT_DIR/zipalign}}"
APKSIGNER="${APKSIGNER:-${BT_DIR:+$BT_DIR/apksigner}}"
AAPT2="${AAPT2:-$(command -v aapt2 || true)}"
D8="${D8:-$(command -v d8 || true)}"
ZIPALIGN="${ZIPALIGN:-$(command -v zipalign || true)}"
APKSIGNER="${APKSIGNER:-$(command -v apksigner || true)}"
for tool in "$AAPT2" "$D8" "$ZIPALIGN" "$APKSIGNER"; do
    [ -n "$tool" ] && [ -x "$tool" ] || { echo "构建工具缺失: $tool"; exit 1; }
done
for tool in javac java jar keytool python3; do
    command -v "$tool" >/dev/null 2>&1 || { echo "缺少命令: $tool"; exit 1; }
done

cp -r "$ROOT/src" "$ROOT/res" "$ROOT/assets" "$ROOT/stubs" "$ROOT/test" "$ROOT/libs" "$STAGE/"
cp "$ROOT/AndroidManifest.xml" "$STAGE/"
cd "$STAGE"
mkdir -p build/stub-classes build/classes build/dex build/gen

echo "== Xposed API stubs"
find stubs -name '*.java' > stubs.list
javac -encoding UTF-8 -source 8 -target 8 -bootclasspath "$ANDROID_JAR" -d build/stub-classes @stubs.list
jar cf build/xposed-api-stubs.jar -C build/stub-classes .

echo "== Resources"
"$AAPT2" compile --dir res -o build/res.zip
"$AAPT2" link -o build/unsigned.apk -I "$ANDROID_JAR" --manifest AndroidManifest.xml \
    -R build/res.zip -A assets --auto-add-overlay --java build/gen \
    --min-sdk-version 30 --target-sdk-version 34 \
    --version-code "$VERSION_CODE" --version-name "$VERSION"

if [ "$SKIP_TESTS" -eq 0 ]; then
    echo "== Tests"
    mkdir -p build/test-classes build/act-test
    javac -encoding UTF-8 -d build/test-classes \
        src/io/github/jumaoli/aikey/hook/GestureEngine.java test/GestureEngineTest.java
    java -Dfile.encoding=UTF-8 -cp build/test-classes io.github.jumaoli.aikey.hook.GestureEngineTest
    javac -encoding UTF-8 -source 8 -target 8 -bootclasspath "$ANDROID_JAR" \
        -classpath "$ANDROID_JAR" -d build/act-test \
        src/io/github/jumaoli/aikey/ActionCatalog.java test/ActionCatalogTest.java
    java -Dfile.encoding=UTF-8 -cp "build/act-test:$ANDROID_JAR" io.github.jumaoli.aikey.ActionCatalogTest
fi

echo "== App classes"
find src build/gen -name '*.java' > sources.list
CP="$ANDROID_JAR:build/xposed-api-stubs.jar:libs/shizuku-api.jar:libs/shizuku-provider.jar"
javac -encoding UTF-8 -source 8 -target 8 -bootclasspath "$ANDROID_JAR" \
    -classpath "$CP" -d build/classes @sources.list

echo "== DEX"
jar cf build/classes.jar -C build/classes .
"$D8" --debug --lib "$ANDROID_JAR" --min-api 30 --output build/dex \
    build/classes.jar libs/shizuku-api.jar libs/shizuku-provider.jar

python3 - <<'PY'
import shutil, zipfile
shutil.copyfile('build/unsigned.apk', 'build/withdex.apk')
with zipfile.ZipFile('build/withdex.apk', 'a', zipfile.ZIP_DEFLATED) as z:
    z.write('build/dex/classes.dex', 'classes.dex')
PY

echo "== Align and sign"
"$ZIPALIGN" -f 4 build/withdex.apk build/aligned.apk
KEYSTORE="${KEYSTORE:-$HOME/.aikey-lsp-noback/aikey-debug.jks}"
KEYSTORE_PASS="${KEYSTORE_PASS:-android}"
KEY_PASS="${KEY_PASS:-$KEYSTORE_PASS}"
if [ ! -f "$KEYSTORE" ]; then
    mkdir -p "$(dirname "$KEYSTORE")"
    keytool -genkeypair -keystore "$KEYSTORE" -alias aikey-noback \
        -storepass "$KEYSTORE_PASS" -keypass "$KEY_PASS" -keyalg RSA -keysize 2048 \
        -validity 10000 -noprompt -dname "CN=AIKeyPlus NoBack, O=Local, C=CN"
fi
OUT="$ROOT/dist/aikey-plus-lsp-v${VERSION}.apk"
mkdir -p "$ROOT/dist"
"$APKSIGNER" sign --ks "$KEYSTORE" --ks-pass "pass:$KEYSTORE_PASS" \
    --key-pass "pass:$KEY_PASS" --out "$OUT" build/aligned.apk
"$APKSIGNER" verify --print-certs "$OUT" | head -n 3
echo "Built: $OUT"
