#!/bin/sh
# 平台部署构建脚本（FunctionWeb / nodejs20）
#
# 用法：部署打包时把本文件复制到部署包根目录（与 package.json 同级），
# 构建产物输出到 dist/，其中包含 run.sh、node_modules 与 web/dist。
set -eu

cd "$(dirname "$0")"

export CI=true
export NPM_CONFIG_REGISTRY='https://registry.npmjs.org/'

# 1) 根依赖（运行时需要：bcrypt / pg / openai / uuid / dotenv / coze-coding-dev-sdk）
npm install --omit=dev --no-audit --no-fund --registry='https://registry.npmjs.org/'

# 2) 前端依赖与构建：vite 产物输出到 web/dist
cd web
npm install --no-audit --no-fund --registry='https://registry.npmjs.org/'
npm run build
npm prune --omit=dev
cd ..

# 3) 组装运行时产物（output_dir=dist，run.sh 必须位于其中）
mkdir -p dist/web
cp run.sh package.json tsconfig.json dist/
cp -R src dist/src
cp web/package.json dist/web/
cp -R web/server dist/web/server
cp -R web/dist dist/web/dist
cp -R node_modules dist/node_modules
cp -R web/node_modules dist/web/node_modules
chmod 755 dist/run.sh
