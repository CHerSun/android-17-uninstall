#!/usr/bin/env bash
# Builds uninstall-for-user.dex from src/ and stubs/. Needs a JDK (javac and java) and bash.
# The R8 jar with the D8 compiler is downloaded once to ~/.cache and checked against its checksum.
#   R8_JAR=/path/to/r8-9.6.1.jar ./build.sh   use a copy of that jar you already have
set -euo pipefail
cd "$(dirname "$0")"
export LC_ALL=C

R8_VERSION=9.6.1
R8_SHA256=1067d4bb884a065f7a73119e8adbfecfe260d5c53018a4cb4f2592061cbf62a2
R8_URL="https://dl.google.com/dl/android/maven2/com/android/tools/r8/$R8_VERSION/r8-$R8_VERSION.jar"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/android-17-uninstall"

sha256() {
  if command -v sha256sum >/dev/null; then sha256sum "$1"
  else shasum -a 256 "$1"
  fi
}

R8_JAR="${R8_JAR:-$CACHE_DIR/r8-$R8_VERSION.jar}"
if [ ! -f "$R8_JAR" ]; then
  mkdir -p "$CACHE_DIR"
  echo "downloading R8 $R8_VERSION to $R8_JAR"
  curl -fsSL --retry 3 -o "$R8_JAR.download" "$R8_URL"
  if [ "$(sha256 "$R8_JAR.download" | cut -d' ' -f1)" != "$R8_SHA256" ]; then
    echo "checksum mismatch, not using $R8_JAR.download" >&2
    exit 1
  fi
  mv "$R8_JAR.download" "$R8_JAR"
fi

JH="${JAVA_HOME:-$(java -XshowSettings:properties -version 2>&1 | sed -n 's/^ *java.home = //p')}"

# only the three directories this script fills are removed, nothing else under build/
rm -rf build/stubs build/classes build/dex
mkdir -p build/stubs build/classes build/dex
# 1. compile-only stubs of the hidden Android classes: signatures only, the real ones are loaded from the device at run time
# shellcheck disable=SC2046  # one argument per file is what javac needs
javac --release 8 -nowarn -d build/stubs $(find stubs -name '*.java' | sort)
# 2. the tool, compiled against those stubs
# shellcheck disable=SC2046
javac --release 8 -nowarn -cp build/stubs -d build/classes $(find src -name '*.java' | sort)
# 3. class files -> one dex
# shellcheck disable=SC2046
java -cp "$R8_JAR" com.android.tools.r8.D8 --min-api 30 --lib "$JH" --output build/dex $(find build/classes -name '*.class' | sort)
cp build/dex/classes.dex build/uninstall-for-user.dex

echo "built build/uninstall-for-user.dex ($(wc -c < build/uninstall-for-user.dex | tr -d ' ') bytes)"
