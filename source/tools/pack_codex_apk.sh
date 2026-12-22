#!/usr/bin/env bash
# 将安卓原生（Bionic / ET_DYN / arm64-v8a）Codex CLI 打包进《新宿决战》APK，
# 使游戏可以直接启动 lib/arm64-v8a/libcodex.so，无需 Termux 和 Python 脚本。
set -euo pipefail

usage() {
  cat <<'EOF'
用法：
  tools/pack_codex_apk.sh --apk <基础APK> --codex <安卓arm64版codex> --out <输出APK> [签名选项] [其他选项]

签名选项（三选一）：
  --key <pk8私钥> --cert <x509证书>            使用独立私钥与证书签名（例如 private_v14.key）
  --ks <keystore> --ks-alias <别名> [--ks-pass <pass:xxx>]  使用 JKS / PKCS12 密钥库签名
  --debug                                     使用调试密钥（仅用于独立包名测试，无法覆盖正式包）

其他选项：
  --patch-scripts <scripts目录>               将内置 Codex 与画质改动脚本直接打入基础 APK 的 assets/scripts/
  --patch-baked <baked目录>                   将重新烘焙的 *.res 网格打入基础 APK 的 assets/baked/（Stored）
  --extra-lib <path.so>                       附带额外依赖库到 lib/arm64-v8a/（可重复）
  --cacert <cacert.pem>                       额外写入 assets/addons/codex/cacert.pem（若 APK 中尚未包含）
  --allow-non-bionic                          跳过对 musl/ET_EXEC 的强制拦截（仅排障用）

示例：
  tools/pack_codex_apk.sh \
    --apk ../shinjuku_showdown_v20_0.apk \
    --codex ./codex.bin \
    --patch-scripts ./scripts \
    --patch-baked ./baked \
    --cacert ./addons/codex/cacert.pem \
    --out ../shinjuku_showdown_v20_1.apk \
    --debug
EOF
}

APK=""
CODEX=""
OUT=""
KEY=""
CERT=""
KS=""
KS_ALIAS=""
KS_PASS=""
DEBUG_SIGN=0
CACERT=""
PATCH_SCRIPTS=""
PATCH_BAKED=""
ALLOW_NON_BIONIC=0
EXTRA_LIBS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --apk) APK="$2"; shift 2 ;;
    --codex) CODEX="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --key) KEY="$2"; shift 2 ;;
    --cert) CERT="$2"; shift 2 ;;
    --ks) KS="$2"; shift 2 ;;
    --ks-alias) KS_ALIAS="$2"; shift 2 ;;
    --ks-pass) KS_PASS="$2"; shift 2 ;;
    --debug) DEBUG_SIGN=1; shift ;;
    --extra-lib) EXTRA_LIBS+=("$2"); shift 2 ;;
    --cacert) CACERT="$2"; shift 2 ;;
    --patch-scripts) PATCH_SCRIPTS="$2"; shift 2 ;;
    --patch-baked) PATCH_BAKED="$2"; shift 2 ;;
    --allow-non-bionic) ALLOW_NON_BIONIC=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数：$1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -n "$APK" && -n "$CODEX" && -n "$OUT" ]] || { usage >&2; exit 2; }
[[ -f "$APK" ]] || { echo "找不到基础 APK：$APK" >&2; exit 1; }
[[ -f "$CODEX" ]] || { echo "找不到 Codex 二进制：$CODEX" >&2; exit 1; }

# 查找 Android build-tools
find_bt() {
  local name="$1"
  if command -v "$name" >/dev/null 2>&1; then
    command -v "$name"
    return
  fi
  local sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/opt/android-sdk}}"
  local found
  found=$(ls -1 "$sdk"/build-tools/*/"$name" 2>/dev/null | sort -V | tail -n 1 || true)
  if [[ -n "$found" && -x "$found" ]]; then
    echo "$found"
    return
  fi
  echo "找不到 Android 工具：$name（请安装 Android SDK build-tools 或加入 PATH）" >&2
  exit 1
}

AAPT2=$(find_bt aapt2)
ZIPALIGN=$(find_bt zipalign)
APKSIGNER=$(find_bt apksigner)
command -v zip >/dev/null 2>&1 || { echo "缺少 zip 命令" >&2; exit 1; }
command -v readelf >/dev/null 2>&1 || { echo "缺少 readelf（binutils）" >&2; exit 1; }

echo "[1/5] 校验 Codex 二进制架构与链接方式..."
HDR=$(readelf -h "$CODEX")
if ! grep -q "AArch64" <<<"$HDR"; then
  echo "错误：$CODEX 不是 ARM64 (AArch64) 可执行文件。" >&2
  exit 1
fi
if grep -qE "Type:\s+EXEC" <<<"$HDR"; then
  echo "警告：$CODEX 是静态/非 PIE 的 ET_EXEC（常见于上游 linux-musl 包），Android 14+ 会被 SELinux 拦截且 DNS 可能异常。" >&2
  if [[ "$ALLOW_NON_BIONIC" -ne 1 ]]; then
    echo "请改用 Android Bionic/PIE 构建（如 codex-termux 或 NDK aarch64-linux-android 编译产物），或加 --allow-non-bionic 强行继续。" >&2
    exit 1
  fi
fi
INTERP=$(readelf -l "$CODEX" 2>/dev/null | grep "Requesting program interpreter" || true)
if [[ -n "$INTERP" && "$INTERP" != *"/system/bin/linker64"* ]]; then
  echo "警告：解释器不是 /system/bin/linker64：$INTERP" >&2
  if [[ "$ALLOW_NON_BIONIC" -ne 1 ]]; then
    exit 1
  fi
fi
NEEDED=$(readelf -d "$CODEX" 2>/dev/null | awk -F'[][]' '/NEEDED/{print $2}' || true)
SYS_LIBS="libc.so libdl.so libm.so liblog.so libz.so libc++_shared.so libandroid.so"
for lib in $NEEDED; do
  if [[ " $SYS_LIBS " != *" $lib "* ]]; then
    echo "注意：检测到非系统依赖库 $lib，如目标机无此库请用 --extra-lib 一并打入 lib/arm64-v8a/。"
  fi
done

echo "[2/5] 检查基础 APK 清单..."
MANIFEST=$("$AAPT2" dump xmltree --file AndroidManifest.xml "$APK")
if ! grep -q "extractNativeLibs.*=true" <<<"$MANIFEST"; then
  echo "错误：基础 APK 未开启 android:extractNativeLibs=true，无法从 nativeLibraryDir 直接执行 libcodex.so。" >&2
  exit 1
fi
if ! grep -q "android.permission.INTERNET" <<<"$MANIFEST"; then
  echo "错误：基础 APK 缺少 android.permission.INTERNET 权限。" >&2
  exit 1
fi

WORK=$(mktemp -d -t shinjuku-pack-XXXXXX)
trap 'rm -rf "$WORK"' EXIT

cp "$APK" "$WORK/work.apk"
mkdir -p "$WORK/stage/lib/arm64-v8a"
cp "$CODEX" "$WORK/stage/lib/arm64-v8a/libcodex.so"
chmod 0755 "$WORK/stage/lib/arm64-v8a/libcodex.so"

for extra in "${EXTRA_LIBS[@]}"; do
  [[ -f "$extra" ]] || { echo "找不到依赖库：$extra" >&2; exit 1; }
  cp "$extra" "$WORK/stage/lib/arm64-v8a/$(basename "$extra")"
  chmod 0755 "$WORK/stage/lib/arm64-v8a/$(basename "$extra")"
done

if [[ -n "$PATCH_SCRIPTS" ]]; then
  mkdir -p "$WORK/stage/assets/scripts"
  # 注意：不要覆盖基础 APK 中的 sfx.gd（原 APK 使用 .wav，源码目录使用 .sample）
  for gd in codex_host.gd settings.gd main.gd king.gd battle.gd match_book.gd meshkit.gd rig.gd viewmodel.gd fx.gd roster.gd gojo.gd sukuna.gd mahoraga.gd; do
    [[ -f "$PATCH_SCRIPTS/$gd" ]] || { echo "缺少脚本：$PATCH_SCRIPTS/$gd" >&2; exit 1; }
    cp "$PATCH_SCRIPTS/$gd" "$WORK/stage/assets/scripts/$gd"
  done
fi

if [[ -n "$PATCH_BAKED" ]]; then
  [[ -d "$PATCH_BAKED" ]] || { echo "找不到 baked 目录：$PATCH_BAKED" >&2; exit 1; }
  mkdir -p "$WORK/stage_stored/assets/baked"
  cp "$PATCH_BAKED"/*.res "$WORK/stage_stored/assets/baked/"
fi

if [[ -n "$CACERT" ]]; then
  [[ -f "$CACERT" ]] || { echo "找不到 CA 证书：$CACERT" >&2; exit 1; }
  mkdir -p "$WORK/stage/assets/addons/codex"
  cp "$CACERT" "$WORK/stage/assets/addons/codex/cacert.pem"
fi

echo "[3/5] 注入 lib/arm64-v8a/libcodex.so 与更新资源并重建 assets.sparsepck..."
zip -q -d "$WORK/work.apk" 'META-INF/*.SF' 'META-INF/*.RSA' 'META-INF/*.DSA' 'META-INF/MANIFEST.MF' 2>/dev/null || true
if [[ -n "$PATCH_BAKED" ]]; then
  zip -q -d "$WORK/work.apk" 'assets/baked/*.res' 2>/dev/null || true
fi
(
  cd "$WORK/stage"
  # 与原 APK 保持一致：extractNativeLibs=true 下压缩 .so 显著缩小包体，安装时自动解压至 nativeLibraryDir
  zip -q -r "$WORK/work.apk" lib
  if [[ -d assets ]]; then
    zip -q -r "$WORK/work.apk" assets
  fi
)
if [[ -d "$WORK/stage_stored/assets" ]]; then
  (
    cd "$WORK/stage_stored"
    # 与原 APK 保持一致：assets/baked/*.res 无压缩存储（Stored）以便 Godot 直接高效加载
    zip -q -0 -r "$WORK/work.apk" assets
  )
fi

# 若 APK 使用 Godot 4 sparse bundle（assets/assets.sparsepck），同步更新索引里的文件列表、大小和 MD5，
# 否则 Godot Android 启动时无法定位新增脚本/网格或因旧大小截断资源导致黑屏！
if unzip -l "$WORK/work.apk" assets/assets.sparsepck >/dev/null 2>&1; then
  python3 - "$WORK/work.apk" "$WORK/assets.sparsepck" <<'PYEOF'
import hashlib, struct, sys, zipfile

apk_path, out_path = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(apk_path, "r") as z:
    raw = z.read("assets/assets.sparsepck")
    if raw[:4] != b"GDPC":
        raise SystemExit("assets.sparsepck 魔数异常")
    fmt, maj, min_, pat, flags = struct.unpack("<IIIII", raw[4:24])
    if fmt not in (3, 4):
        raise SystemExit(f"不支持的 sparsepck 格式版本：{fmt}")
    file_base, dir_off = struct.unpack("<QQ", raw[24:40])
    header = raw[:dir_off]
    pos = dir_off
    count = struct.unpack("<I", raw[pos:pos + 4])[0]
    pos += 4
    entries = {}
    order = []
    for _ in range(count):
        plen = struct.unpack("<I", raw[pos:pos + 4])[0]
        pos += 4
        path = raw[pos:pos + plen].rstrip(b"\x00").decode("utf-8")
        pos += plen
        off, size = struct.unpack("<QQ", raw[pos:pos + 16])
        pos += 16
        md5 = raw[pos:pos + 16]
        pos += 16
        eflags = struct.unpack("<I", raw[pos:pos + 4])[0]
        pos += 4
        entries[path] = [off, size, md5, eflags]
        order.append(path)

    # 扫描 APK 中所有 assets/ 资源（排除 sparsepck 自身、dexopt 与 _cl_）
    skip_prefix = ("dexopt/",)
    skip_exact = {"assets.sparsepck", "_cl_"}
    apk_rels = set()
    updated = 0
    added = 0
    for info in z.infolist():
        if not info.filename.startswith("assets/") or info.is_dir():
            continue
        rel = info.filename[len("assets/"):]
        if rel in skip_exact or rel.startswith(skip_prefix):
            continue
        apk_rels.add(rel)
        if rel in entries:
            data = z.read(info.filename)
            md5 = hashlib.md5(data).digest()
            if entries[rel][1] != len(data) or entries[rel][2] != md5:
                entries[rel][1] = len(data)
                entries[rel][2] = md5
                updated += 1
        elif rel.startswith(("scripts/", "addons/codex/", "baked/")):
            data = z.read(info.filename)
            entries[rel] = [0, len(data), hashlib.md5(data).digest(), 0]
            order.append(rel)
            added += 1

    removed = 0
    for path in list(order):
        if path.startswith("baked/") and path not in apk_rels:
            order.remove(path)
            del entries[path]
            removed += 1

    order.sort()
    buf = bytearray(header)
    buf += struct.pack("<I", len(order))
    for path in order:
        off, size, md5, eflags = entries[path]
        pb = path.encode("utf-8")
        pad = (4 - (len(pb) % 4)) % 4
        padded = pb + b"\x00" * pad
        buf += struct.pack("<I", len(padded))
        buf += padded
        buf += struct.pack("<QQ", off, size)
        buf += md5
        buf += struct.pack("<I", eflags)

    with open(out_path, "wb") as f:
        f.write(buf)
    print(f"已更新 assets.sparsepck：共 {len(order)} 项（更新 {updated} 项，新增 {added} 项，移除 {removed} 项，{len(buf)} 字节）")
PYEOF
  mkdir -p "$WORK/pckstage/assets"
  mv "$WORK/assets.sparsepck" "$WORK/pckstage/assets/assets.sparsepck"
  (
    cd "$WORK/pckstage"
    # sparsepck 必须无压缩存储（Stored），与 Godot 原生导出保持一致
    zip -q -0 "$WORK/work.apk" assets/assets.sparsepck
  )
fi

echo "[4/5] zipalign 页对齐..."
"$ZIPALIGN" -f -p 4 "$WORK/work.apk" "$WORK/aligned.apk"

echo "[5/5] 签名并校验..."
mkdir -p "$(dirname "$(realpath -m "$OUT")")"
if [[ -n "$KEY" && -n "$CERT" ]]; then
  "$APKSIGNER" sign --key "$KEY" --cert "$CERT" --out "$OUT" "$WORK/aligned.apk"
elif [[ -n "$KS" ]]; then
  SIGN_ARGS=(--ks "$KS")
  [[ -n "$KS_ALIAS" ]] && SIGN_ARGS+=(--ks-key-alias "$KS_ALIAS")
  [[ -n "$KS_PASS" ]] && SIGN_ARGS+=(--ks-pass "$KS_PASS")
  "$APKSIGNER" sign "${SIGN_ARGS[@]}" --out "$OUT" "$WORK/aligned.apk"
elif [[ "$DEBUG_SIGN" -eq 1 ]]; then
  DBG_KS="$HOME/.android/debug.keystore"
  if [[ ! -f "$DBG_KS" ]]; then
    mkdir -p "$HOME/.android"
    keytool -genkey -v -keystore "$DBG_KS" -storepass android -alias androiddebugkey -keypass android \
      -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
  fi
  "$APKSIGNER" sign --ks "$DBG_KS" --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android --out "$OUT" "$WORK/aligned.apk"
else
  echo "错误：必须指定签名方式（--key/--cert、--ks 或 --debug）。" >&2
  exit 2
fi

"$APKSIGNER" verify --verbose "$OUT" | grep -E "Verified|v1|v2|v3" || true
echo "打包完成：$OUT ($(du -h "$OUT" | awk '{print $1}'))"
