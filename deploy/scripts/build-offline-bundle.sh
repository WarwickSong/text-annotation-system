#!/usr/bin/env bash
# ============================================
# 文本语义洞察系统 — 离线打包脚本
# ============================================
set -euo pipefail

cd "$(dirname "$0")/../.."

PROJECT_NAME="text-semantic-insight-system"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BUNDLE_DIR="offline-bundles/${PROJECT_NAME}_offline_bundle_${TIMESTAMP}"
BUNDLE_TAR="${BUNDLE_DIR}.tar.gz"

echo ">>> 构建离线部署包: $BUNDLE_DIR"

# 1. 构建应用镜像
echo ">>> [1/5] 构建应用镜像..."
docker build -t "${PROJECT_NAME}:latest" -f deploy/docker/Dockerfile .

# 2. 保存镜像 (使用固定文件名，install.sh 引用)
echo ">>> [2/5] 导出镜像..."
mkdir -p "${BUNDLE_DIR}"
docker save "${PROJECT_NAME}:latest" -o "${BUNDLE_DIR}/text-semantic-insight-system.tar"

# 3. 复制部署文件（平铺结构）
echo ">>> [3/5] 复制部署文件..."
cp docker-compose.yml "${BUNDLE_DIR}/"
cp .env.example "${BUNDLE_DIR}/"
cp deploy/scripts/install.sh "${BUNDLE_DIR}/"
cp deploy/部署须知.md "${BUNDLE_DIR}/" 2>/dev/null || true

# 4. 生成校验和
echo ">>> [4/5] 生成校验和..."
cd "${BUNDLE_DIR}"
sha256sum text-semantic-insight-system.tar docker-compose.yml .env.example install.sh > SHA256SUMS
cd - > /dev/null

# 5. 打包
echo ">>> [5/5] 打包..."
tar -czf "${BUNDLE_TAR}" -C offline-bundles "$(basename "${BUNDLE_DIR}")"
sha256sum "${BUNDLE_TAR}" > "${BUNDLE_TAR}.sha256"

echo ""
echo "============================================"
echo "  离线部署包构建完成！"
echo "  文件: ${BUNDLE_TAR} ( $(du -h "${BUNDLE_TAR}" | cut -f1) )"
echo "  校验: ${BUNDLE_TAR}.sha256"
echo "============================================"
echo ""
echo "上传到目标服务器后执行:"
echo "  1. tar -xzf ${PROJECT_NAME}_offline_bundle_${TIMESTAMP}.tar.gz"
echo "  2. cd ${PROJECT_NAME}_offline_bundle_${TIMESTAMP}"
echo "  3. bash install.sh"
