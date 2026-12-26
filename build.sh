#!/bin/bash
set -e

echo "[1/6] 强制清理旧构建..."
rm -rf build build_out output third_party
mkdir -p third_party

echo "[2/6] 使用环境 NDK 27 ..."
NDK_HOME="/usr/local/lib/android/sdk/ndk/27.3.1"
if [ ! -d "$NDK_HOME" ]; then
  NDK_HOME=$(ls -d /usr/local/lib/android/sdk/ndk/27* 2>/dev/null | head -1)
fi
echo "最终使用 NDK = $NDK_HOME"
export ANDROID_NDK_HOME=$NDK_HOME

echo "[3/6] 克隆 Dobby (xiaofenshou2/main) ..."
DOBBY_DIR="third_party/Dobby"
git clone --depth=1 -b main https://github.com/xiaofenshou2/dobby.git $DOBBY_DIR
SRC_DIR=$PWD/$DOBBY_DIR

echo "[4/6] Patch Dobby CMake binary dir ..."
# Dobby root CMakeLists me add_subdirectory ka binary dir 'dobby_build' hai
# use 'dobby_bin' kar do taaki conflict na ho
if [ -f "$SRC_DIR/CMakeLists.txt" ]; then
  sed -i 's/dobby_build/dobby_bin/g' "$SRC_DIR/CMakeLists.txt"
fi

echo "[5/6] CMake 配置 (arm64-v8a) ..."
mkdir -p build_out && cd build_out
cmake -S "$SRC_DIR" -B ./cmake_native \
  -DCMAKE_TOOLCHAIN_FILE=$NDK_HOME/build/cmake/android.toolchain.cmake \
  -DANDROID_ABI=arm64-v8a \
  -DANDROID_PLATFORM=android-21 \
  -DDOBBY_GENERATE_SHARED=OFF \
  -DDOBBY_DISABLE_NOOP=true \
  -DCMAKE_BUILD_TYPE=Release \
  -G "Unix Makefiles"

echo "[6/6] 编译 ..."
cmake --build ./cmake_native -- -j$(nproc)

echo "[7/7] 提取产物 ..."
mkdir -p ../output
find ./cmake_native -name "libdobby.a" -exec cp {} ../output/ \;
if [ -f ../output/libdobby.a ]; then
  echo "✅ 完成！产物在 output/libdobby.a"
else
  echo "❌ libdobby.a 未找到!"
  exit 1
fi
