#!/bin/sh
# 平台部署启动脚本（FunctionWeb / nodejs20）
#
# 平台把 dist/ 作为运行根目录，并在其中执行本脚本。
# 服务端口读取 PORT（平台注入，默认 8000），必须与部署配置里的 runtime.port 一致。
set -eu

cd "$(dirname "$0")/web"

PORT="${PORT:-8000}"
export PORT

exec ./node_modules/.bin/tsx server/index.ts
