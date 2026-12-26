#!/bin/bash
# Builds build/MicStatusFix.dylib and tests it against a mock engine (no game needed).
set -euo pipefail
cd "$(dirname "$0")"
E="build/UnityFramework.framework"; mkdir -p "$E"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
F=(-target arm64-apple-ios14.0-macabi -isysroot "$SDK" -iframework "$SDK/System/iOSSupport/System/Library/Frameworks" -Wall -Wextra -Wno-unused-parameter)
xcrun clang "${F[@]}" -fobjc-arc -dynamiclib src/MicStatusFix.m -framework Foundation -framework UIKit -framework AVFoundation -install_name @rpath/MicStatusFix.dylib -o build/MicStatusFix.dylib
xcrun clang++ "${F[@]}" -std=c++17 -dynamiclib test/mock_engine.mm -install_name @rpath/UnityFramework -o "$E/UnityFramework"
xcrun clang "${F[@]}" -fobjc-arc test/host.m -framework Foundation -framework AVFoundation -o build/host
codesign -fs- build/MicStatusFix.dylib "$E/UnityFramework" build/host
./build/host "$PWD/build/MicStatusFix.dylib" "$PWD/$E/UnityFramework"
