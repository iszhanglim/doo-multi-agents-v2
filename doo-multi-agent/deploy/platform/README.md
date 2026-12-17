# 平台部署（FunctionWeb / nodejs20）

本目录是给「单端口 Node 服务」类平台（如 Trae 部署、volcengine veFaaS）准备的部署适配物。
服务形态：一个 Node 20 进程，用 `tsx` 直接运行 `web/server/index.ts`，同时托管
`web/dist` 前端产物与 `/api/*` 接口，端口读取 `PORT`。

> 与仓库原有的 `scripts/build.sh`、`scripts/run.sh` 不冲突：那两个是扣子编程平台用的
> （pnpm + `.preview` 端口），本目录这组是 npm + `PORT` 的通用形态。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| `build.sh` | 安装根与 `web/` 依赖、vite 构建前端、组装运行时目录 `dist/` |
| `run.sh` | 在 `dist/web` 下启动 `tsx server/index.ts`，端口取 `PORT`（默认 8000） |
| `.npmrc` | 固定使用官方 npm registry |
| `execution-config.example.json` | 平台部署配置样例（占位符，**不要提交真实密钥**） |

## 打包步骤

平台要求 `build.sh`、`run.sh` 位于**部署包根目录**（与 `package.json` 同级），
所以打包时把本目录文件复制到根目录，而不是把 `deploy/platform` 整个上传：

```bash
# 在 doo-multi-agent/ 下执行，源目录放在系统临时目录，避免污染工作区
SRC="$(mktemp -d)/doo-multi-agent-deploy"
mkdir -p "$SRC/web"
cp package.json tsconfig.json "$SRC/"
cp -R src "$SRC/src"
cp web/package.json web/tsconfig*.json web/index.html web/vite.config.ts "$SRC/web/"
cp -R web/server web/src web/public "$SRC/web/"
cp deploy/platform/build.sh deploy/platform/run.sh deploy/platform/.npmrc "$SRC/"
chmod 755 "$SRC/build.sh" "$SRC/run.sh"
```

然后用 `execution-config.json`（参照 `execution-config.example.json` 填好环境变量）提交部署。

## 运行时环境变量

| 变量 | 必填 | 说明 |
| --- | --- | --- |
| `PORT` | 平台注入 | 代码读取该值；必须与部署配置的 `runtime.port` 一致（样例为 8000） |
| `DATABASE_URL` | 生产必填 | PostgreSQL 连接串，带 `?sslmode=require`；写入后启动时自动建表 |
| `LLM_PROVIDER` | ⬜ | `openai` / `anthropic` / `custom` / `coze`（默认 `coze`） |
| `LLM_API_KEY` | openai/anthropic 必填 | 模型密钥 |
| `LLM_BASE_URL` | openai/custom 必填 | 完整 endpoint，如 `https://api.deepseek.com/chat/completions` |
| `LLM_MODEL` | ⬜ | 默认 `doubao-seed-2-0-pro-260215`；接 DeepSeek 时务必显式设为 `deepseek-chat` |
| `ACCESS_CODE` | 公网站点必填 | 站点级共享口令（HTTP Basic），不设置则站点完全公开 |

`AUTH_SECRET`、`LLM_MAX_TOKENS`、`LLM_TIMEOUT_MS` 等变量在本平台**无法写入**
（提交时报 `SERVICE_993511 invalid deploy site configuration`，已实测：与密钥内容、
变量数量、连接串均无关）。因此运行期使用代码默认值：
`max_tokens=2000`、`LLM_TIMEOUT_MS=30000`、令牌签名密钥回落到内置开发密钥。
需要调大输出长度时，只能改代码默认值后重新部署。

## 部署后核对

启动日志应出现：

```
📦 使用 PostgreSQL 持久化存储
✅ PostgreSQL 数据表初始化完成
🚀 DOO多智能体API服务运行在 http://localhost:8000
```

同时**不应**出现 `未提供 LLM_API_KEY`（出现说明 LLM 未启用，全部走规则引擎）。

接口自检（站点非「所有人可见」时外部访问会被网关拦截，属正常）：

```bash
curl -s "$PUBLIC_URL/api/health"
# {"status":"ok","agents":["expert","teacher","peer"]}
```

## 初始化数据

`web/server/index.ts` 启动后会播种默认班级、场景与账号；但跨境数据库（如 Neon 美东）
首次连接容易超时，播种可能整段被跳过且**不报错**（`getPostgres()` 判定为空的旧实现
会静默 return）。部署后请核对：

```sql
select count(*) from classes;    -- 期望 4
select count(*) from scenarios;  -- 期望 7
select count(*) from users;      -- 期望 5
```

为空时手工插入即可（`classes` 4 条：`class_001`~`class_004`；`scenarios` 7 条：
`smart_story_corner` / `narrative_train` / `journey_podcast` / `morning_check_in` /
`area_activity` / `outdoor_sport` / `daily_life`；`users` 初始管理员 `admin`，
密码哈希用 `bcrypt.hash('admin', 10)` 生成）。

默认账号：`admin` / `admin`，`teacher1`~`teacher4` / `123456`（登录后应立即改密）。
