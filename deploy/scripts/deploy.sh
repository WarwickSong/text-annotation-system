#!/usr/bin/env bash
# ============================================
# 文本语义洞察系统 — Docker 在线部署脚本
# ============================================
set -euo pipefail

cd "$(dirname "$0")/.."

echo ">>> 文本语义洞察系统 — Docker 在线部署"

# 检查 Docker
if ! command -v docker &>/dev/null; then
    echo "错误: 未安装 Docker，请先安装 Docker"
    exit 1
fi

if ! docker compose version &>/dev/null 2>&1; then
    echo "错误: 需要 Docker Compose v2，请升级 Docker"
    exit 1
fi

# 创建 .env（如果不存在）
if [ ! -f .env ]; then
    cp .env.example .env
    echo ">>> 已创建 .env 文件，请编辑 .env 配置端口等信息后重新运行此脚本"
    exit 0
fi

# 加载环境变量
set -a; source .env; set +a

# 创建数据目录
mkdir -p "${APP_DATA_DIR:-./data}"

# 检查端口是否占用
if command -v ss &>/dev/null; then
    if ss -tlnp | grep -q ":${APP_HTTP_PORT:-8765} "; then
        echo "错误: 端口 ${APP_HTTP_PORT:-8765} 已被占用，请修改 .env 中的 APP_HTTP_PORT"
        exit 1
    fi
elif command -v netstat &>/dev/null; then
    if netstat -tlnp 2>/dev/null | grep -q ":${APP_HTTP_PORT:-8765} "; then
        echo "错误: 端口 ${APP_HTTP_PORT:-8765} 已被占用，请修改 .env 中的 APP_HTTP_PORT"
        exit 1
    fi
fi

# 构建并启动
echo ">>> 构建镜像并启动服务..."
docker compose -f deploy/docker-compose.yml build
docker compose -f deploy/docker-compose.yml up -d

echo ""
echo "============================================"
echo "  部署完成！"
echo "  访问地址: http://$(hostname -I 2>/dev/null || echo '服务器IP'):${APP_HTTP_PORT:-8765}"
echo "============================================"
echo ""
echo "常用命令:"
echo "  查看日志:  docker compose -f deploy/docker-compose.yml logs -f"
echo "  重启服务:  docker compose -f deploy/docker-compose.yml restart"
echo "  停止服务:  docker compose -f deploy/docker-compose.yml stop"
echo "  卸载服务:  docker compose -f deploy/docker-compose.yml down"
echo "  查看状态:  docker compose -f deploy/docker-compose.yml ps"
