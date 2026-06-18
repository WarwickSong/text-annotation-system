FROM python:3.11-slim

LABEL maintainer="insight-system"
LABEL description="Text Semantic Insight System - 文本语义洞察系统"

# 安装系统依赖
RUN apt-get update && apt-get install -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# 配置 pip 国内镜像加速
RUN pip config set global.index-url https://mirrors.aliyun.com/pypi/simple/

# 复制并安装 async_batch_inference 本地包
COPY async_batch_inference/ /app/async_batch_inference/
RUN pip install --no-cache-dir /app/async_batch_inference/

# 复制主应用
COPY text_annotation_system/ /app/text_annotation_system/

# 安装主应用依赖（跳过 pyinstaller，Docker 不需要打包桌面程序）
RUN grep -v "pyinstaller" /app/text_annotation_system/requirements.txt > /tmp/requirements.txt \
    && pip install --no-cache-dir -r /tmp/requirements.txt

# 数据持久化目录
RUN mkdir -p /app/data

EXPOSE 8765

WORKDIR /app/text_annotation_system
CMD ["python", "main.py"]
