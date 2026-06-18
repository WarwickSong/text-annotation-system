# ============================================
# 文本语义洞察系统 — 离线安装(Windows / PowerShell)
# ============================================
param(
    [switch]$SkipPortCheck
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

Write-Host ">>> 文本语义洞察系统 — 离线安装" -ForegroundColor Cyan

# 检查 Docker
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "错误: 未安装 Docker，请先安装 Docker Desktop" -ForegroundColor Red
    exit 1
}

docker compose version 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "错误: 需要 Docker Compose v2" -ForegroundColor Red
    exit 1
}

# 配置 .env
if (-not (Test-Path project/.env)) {
    Copy-Item project/.env.example project/.env
    Write-Host ">>> 已从模板创建 .env，请编辑 project/.env 后在运行此脚本" -ForegroundColor Yellow
    exit 0
}

# 读取 .env
$envContent = Get-Content project/.env
foreach ($line in $envContent) {
    if ($line -match '^\s*([^#=]+)=(.+)$') {
        $key = $Matches[1].Trim()
        $val = $Matches[2].Trim()
        if ($val -match '\$\{?(\w+)(:?-([^}]*))?\}?') {
            $refKey = $Matches[1]
            $default = if ($Matches[2]) { $Matches[3] } else { "" }
            $refVal = [Environment]::GetEnvironmentVariable($refKey)
            if ($refVal) { $val = $val -replace '\$\{?' + $refKey + '(:?-([^}]*))?\}?', $refVal }
            else { $val = $val -replace '\$\{?' + $refKey + '(:?-([^}]*))?\}?', $default }
        }
        [Environment]::SetEnvironmentVariable($key, $val)
    }
}

$port = [Environment]::GetEnvironmentVariable("APP_HTTP_PORT") -as [int]
if (-not $port) { $port = 8765 }
$dataDir = [Environment]::GetEnvironmentVariable("APP_DATA_DIR")
if (-not $dataDir) { $dataDir = "./data" }

# 创建数据目录
New-Item -ItemType Directory -Force -Path $dataDir | Out-Null

# 端口检查
if (-not $SkipPortCheck) {
    $portCheck = netstat -ano 2>$null | Select-String ":$port "
    if ($portCheck) {
        Write-Host "错误: 端口 $port 已被占用，请修改 project/.env 中的 APP_HTTP_PORT" -ForegroundColor Red
        exit 1
    }
}

# 加载镜像
Write-Host ">>> 加载 Docker 镜像..."
docker load -i images.tar

# 启动
Write-Host ">>> 启动服务..."
docker compose -f project/docker-compose.yml up -d

Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "  安装完成！" -ForegroundColor Green
Write-Host "  访问地址: http://localhost:$port" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "常用命令:"
Write-Host "  查看日志:  docker compose -f project/docker-compose.yml logs -f"
Write-Host "  重启服务:  docker compose -f project/docker-compose.yml restart"
Write-Host "  停止服务:  docker compose -f project/docker-compose.yml stop"
