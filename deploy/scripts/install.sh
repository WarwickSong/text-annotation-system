#!/usr/bin/env bash
# ============================================
# 文本语义洞察系统 — 离线安装脚本
# ============================================
set -euo pipefail

cd "$(dirname "$0")"

echo ">>> 文本语义洞察系统 — 离线安装"

# 检查 Docker
if ! command -v docker &>/dev/null; then
    echo "错误: 未安装 Docker，请先安装 Docker"
    exit 1
fi

if ! docker compose version &>/dev/null 2>&1; then
    echo "错误: 需要 Docker Compose v2，请升级 Docker"
    exit 1
fi

# 配置 .env
if [ ! -f .env ]; then
    cp .env.example .env
    echo ">>> 已从模板创建 .env，请编辑 .env 配置端口等信息后重新运行此脚本"
    exit 0
fi

# 加载环境变量
set -a; source .env; set +a

# 创建数据目录
mkdir -p "${APP_DATA_DIR:-./data}"

# 检查端口
if command -v ss &>/dev/null; then
    if ss -tlnp | grep -q ":${APP_HTTP_PORT:-8765} "; then
        echo "错误: 端口 ${APP_HTTP_PORT:-8765} 已被占用，请修改 .env 中的 APP_HTTP_PORT"
        exit 1
    fi
fi

# 加载镜像
echo ">>> 加载 Docker 镜像..."
docker load -i text-semantic-insight-system.tar

# 更新 compose 中的构建策略（离线模式下使用预构建镜像）
export OFFLINE_SKIP_BUILD=true

# 启动服务
echo ">>> 启动服务..."
docker compose -f docker-compose.yml --env-file .env up -d

echo ""
echo "============================================"
echo "  安装完成！"
echo "  访问地址: http://$(hostname -I 2>/dev/null || echo '服务器IP'):${APP_HTTP_PORT:-8765}"
echo "============================================"
echo ""
echo "常用命令:"
echo "  查看日志:  docker compose -f docker-compose.yml logs -f"
echo "  重启服务:  docker compose -f docker-compose.yml restart"
echo "  停止服务:  docker compose -f docker-compose.yml stop"
echo "  卸载服务:  docker compose -f docker-compose.yml down"
