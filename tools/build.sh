#!/usr/bin/env bash
# GHStore 构建脚本：只编译，不含任何签名配置。
# 安装到真机前请在 DevEco Studio 中配置自动签名，或用 hap-sign-tool 自行签名。
#   ./tools/build.sh            # 补丁号 +1
#   ./tools/build.sh --set 2.2.0
set -euo pipefail
cd "$(dirname "$0")/.."

python3 tools/bump_version.py "$@"
hvigorw --no-daemon assembleHap

echo "产物：entry/build/default/outputs/default/entry-default-unsigned.hap"
