#!/usr/bin/env bash
# Build APK bằng công cụ có sẵn trong kho Ubuntu, không cần Android Studio hay SDK của Google.
#   sudo apt install openjdk-21-jdk-headless aapt apksigner zipalign dalvik-exchange libandroid-23-java
# Chạy: GAME_DIR=/mnt/c/Users/ADMIN/Downloads/game/assets ./build.sh
#                             → dist/HocVienChienDau.apk, có sẵn hình ảnh và âm thanh (~860 MB)
#       LITE=1 ./build.sh     → dist/HocVienChienDau-lite.apk ~100 KB, mọi thứ tải từ server
#       DEBUG=1 ./build.sh    → bản cho phép soi WebView bằng chrome://inspect
set -euo pipefail
cd "$(dirname "$0")"
unset _JAVA_OPTIONS
JAR=/usr/lib/android-sdk/platforms/android-23/android.jar
SRC=app/src/main
OUT=build
KEY=signing/release.p12
PASS=signing/password.txt
APK=dist/HocVienChienDau${LITE:+-lite}.apk

rm -rf "$OUT" && mkdir -p "$OUT/gen" "$OUT/stubs" "$OUT/classes" dist

aapt package -f -m -J "$OUT/gen" -M "$SRC/AndroidManifest.xml" -S "$SRC/res" -A "$SRC/assets" -I "$JAR" \
    ${DEBUG:+--debug-mode} -0 arsc -F "$OUT/app.unaligned.apk"

J8=(-source 8 -target 8 -encoding UTF-8 -Xlint:-options)
javac "${J8[@]}" -bootclasspath "$JAR" -d "$OUT/stubs" $(find stubs -name '*.java')
javac "${J8[@]}" -bootclasspath "$JAR" -cp "$OUT/stubs" -d "$OUT/classes" $(find "$SRC/java" "$OUT/gen" -name '*.java')
dalvik-exchange --dex --min-sdk-version=24 --output="$OUT/classes.dex" "$OUT/classes"
(cd "$OUT" && aapt add app.unaligned.apk classes.dex >/dev/null)
if [ -n "${LITE:-}" ]; then
    zipalign -f -p 4 "$OUT/app.unaligned.apk" "$OUT/app.apk"
else
    python3 tools/add_assets.py "$OUT/app.unaligned.apk" "$OUT/app.apk"
    zipalign -c -p 4 "$OUT/app.apk"
fi

# Khóa ký: tạo một lần rồi giữ lại. Mất khóa thì bản mới không cài đè lên bản cũ được.
if [ ! -f "$KEY" ]; then
    mkdir -p signing
    (umask 077; head -c 24 /dev/urandom | base64 | tr -d '/+=\n' > "$PASS")
    keytool -genkeypair -storetype PKCS12 -keystore "$KEY" -storepass:file "$PASS" -alias arena \
        -keyalg RSA -keysize 2048 -validity 10950 -dname "CN=Academy Arena"
fi
apksigner sign --ks "$KEY" --ks-pass "file:$PASS" --out "$APK" "$OUT/app.apk"
apksigner verify --min-sdk-version 24 "$APK"
echo "Xong: $APK"
