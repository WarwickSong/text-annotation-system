# 文本语义洞察系统

基于大模型的文本批量语义标注系统。上传表格数据，定义标注方案，即可调用大模型对指定文本列进行高并发批量标注，并导出结构化结果。

后端 **FastAPI**，前端 **Vue 3 + Element Plus**，单服务部署，无数据库依赖。

---

## 功能特性

- **标注方案管理**：自定义标注字段（自由文本 / 选项枚举），配置提示词头部，多方案复用。
- **批量标注执行**：上传 Excel / CSV，选择目标文本列与标注方案，发起高并发批量推理。
- **任务实时监控**：通过 WebSocket 实时推送标注进度，支持中途终止。
- **文件管理**：独立页面统一清理历史上传文件、标注结果、任务记录（多选批量删除）。
- **系统配置**：配置 OpenAI 兼容网关的 API Key / Base URL / 模型列表，密钥本地加密存储。
- **JSON 模式自适应**：任务开始前自动探测网关是否支持 `response_format` JSON 模式，支持则强制结构化输出，不支持则自动回退。
- **容错解析**：对模型输出做三级 JSON 提取 + 选项模糊匹配兜底，最大限度保证结果可用。

---

## 目录结构

```
文本语义洞察系统/
├── async_batch_inference/        # OpenAI 兼容的异步批量推理引擎（本地包）
│   ├── config.py                 # 配置（api_key/base_url/model/并发等）
│   ├── inference.py              # AsyncBatchInference 核心引擎
│   └── handle.py                 # 批量任务句柄（进度/结果）
├── text_annotation_system/       # 主应用
│   ├── main.py                   # FastAPI 入口
│   ├── api/                      # 路由：schemes / tasks / files / config / system
│   ├── core/                     # 业务逻辑：任务管理、提示词构造、答案解析、加密等
│   ├── models/                   # 数据模型：scheme / task
│   ├── frontend/                 # Vue 前端源码
│   ├── static/                   # 前端构建产物（由 frontend 构建生成）
│   └── data/                     # 运行时数据（schemes/tasks/uploads/outputs/secret.dat）
├── deploy/                       # Docker 一键部署方案
└── docker-compose.yml            # 交付用 Compose 文件
```

---

## 快速开始（开发环境）

### 1. 安装依赖

```bash
# 安装本地推理包
pip install ./async_batch_inference

# 安装主应用依赖
pip install -r text_annotation_system/requirements.txt
```

### 2. 启动服务

```bash
cd text_annotation_system
python main.py
```

浏览器访问 `http://127.0.0.1:8765`。

### 3. 重新构建前端（修改前端源码后）

```bash
cd text_annotation_system/frontend
npm install
npm run build      # 产物输出到 ../static/
```

---

## 使用流程

1. **系统配置**：填入 API Key、Base URL（OpenAI 兼容网关）、模型名称，点击测试连通性。
2. **标注方案**：新建方案，添加标注字段（自由文本或选项枚举），编写提示词头部。
3. **执行标注**：上传 Excel/CSV，选择目标文本列与标注方案，设置并发数与批次大小，发起任务。
4. **任务监控**：实时查看进度，完成后下载结构化结果文件。
5. **文件管理**：按需清理历史上传、结果与任务记录。

---

## 配置项

### 环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `TAS_HOST` | `127.0.0.1` | 监听地址（Docker 内需设为 `0.0.0.0`） |
| `TAS_PORT` | `8765` | 服务端口 |
| `TAS_DATA_DIR` | `./data` | 数据持久化目录 |
| `TAS_FERNET_KEY` | 自动生成 | API 密钥加密用 Fernet Key |

### 默认推理参数

- 默认并发数 `max_concurrency`：**200**
- 默认批次大小 `batch_size`：**200**

---

## API 概览

| 模块 | 路由 | 说明 |
|------|------|------|
| 方案 | `GET/POST /api/schemes`，`GET/PUT/DELETE /api/schemes/{id}` | 标注方案增删改查 |
| 任务 | `GET/POST /api/tasks`，`POST /api/tasks/{id}/terminate`，`POST /api/tasks/batch-delete` | 任务管理 |
| 任务 | `GET /api/tasks/{id}/results`，`GET /api/tasks/{id}/download` | 结果获取 / 下载 |
| 任务 | `WS /api/tasks/ws/{id}/progress` | 进度实时推送 |
| 文件 | `POST /api/files/upload`，`GET /api/files/{id}/preview`，`GET /api/files/{id}/columns` | 上传与预览 |
| 文件 | `GET /api/files/history`，`POST /api/files/clear` | 上传文件管理 |
| 文件 | `GET /api/files/outputs`，`POST /api/files/outputs/clear` | 结果文件管理 |
| 配置 | `GET /api/config/status`，`POST /api/config/set`，`POST /api/config/test` | 网关配置 |
| 系统 | `POST /api/system/shutdown` | 关闭服务 |

---

## Docker 部署

详见 [`deploy/部署须知.md`](deploy/部署须知.md)。

### 在线部署

```bash
cp .env.example .env          # 编辑端口、项目名等
bash deploy/scripts/deploy.sh
```

### 离线部署

```bash
# 开发机构建镜像并打包
bash deploy/scripts/build-offline-bundle.sh

# 上传 .tar.gz 到目标服务器后
tar -xzf text-semantic-insight-system_offline_bundle_*.tar.gz
cd text-semantic-insight-system_offline_bundle_*
bash install.sh
```

数据通过 `APP_DATA_DIR`（默认 `./data`）持久化到宿主机，容器内路径 `/app/data`，升级或重启不会丢失。

---

## 数据持久化说明

| 内容 | 路径 | 备份建议 |
|------|------|---------|
| 标注方案 | `data/schemes/` | 必须 |
| API 密钥 | `data/secret.dat` | 必须 |
| 上传文件 | `data/uploads/` | 按需 |
| 标注结果 | `data/outputs/` | 按需 |
| 任务记录 | `data/tasks/` | 按需 |

---

## 技术栈

- **后端**：FastAPI、Uvicorn、Pandas、OpenPyXL、Cryptography
- **推理**：OpenAI Python SDK（异步）、自研 `async_batch_inference` 批量引擎
- **前端**：Vue 3、Element Plus、Vite
- **部署**：Docker、Docker Compose

## 许可证

本项目采用 [MIT + NO CLAUDE License（MITNC-1.0）](LICENSE)。第三方材料遵循各自的许可条款。
