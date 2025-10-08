<#
build_windows.ps1

在本机（Windows PowerShell）上复现仓库 CI 的构建逻辑：
- 为项目创建并激活虚拟环境（可选）
- 安装构建依赖（pyinstaller）
- 使用与 CI 等效的 pyinstaller 参数打包成单目录 dist\ClassWidgets
- 生成 ZIP 包（位于 packages）
- （可选）若已安装 WiX Toolset（candle.exe / light.exe 在 PATH），则在 dist\ClassWidgets 下生成 MSI

用法（在仓库根目录运行 PowerShell）：
  # 交互式
  .\build_windows.ps1 -Configuration Release

  # 若需要跳过安装依赖或希望使用已有 venv
  .\build_windows.ps1 -Configuration Release -SkipInstall

注意：脚本尝试与 CI 中使用的参数保持一致。Windows 下 PyInstaller 的 --add-data 需要使用分号作为分隔符（"src;dest"）。
#>

[CmdletBinding()]
param(
    [ValidateSet('Release','Debug')]
    [string]$Configuration = 'Release',
    [switch]$SkipInstall,
    [switch]$BuildMsi
)

set-psdebug -strict -errorAction Stop

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Push-Location $root

Write-Host "== Class Widgets 本地构建开始 ==" -ForegroundColor Cyan
Write-Host "配置: $Configuration"

if (-not $SkipInstall) {
    if (-not (Test-Path -Path .venv)) {
        Write-Host "创建虚拟环境 .venv ..."
        python -m venv .venv
    }
    Write-Host "激活虚拟环境并安装依赖（可能需要一些时间）..."
    . .\.venv\Scripts\Activate.ps1
    # 安装运行时依赖建议使用 requirements.txt / pyproject，但这可能较慢
    if (Test-Path requirements.txt) {
        pip install -r requirements.txt
    }
    # 确保 PyInstaller 可用（与 CI 推荐版本兼容）
    pip install "pyinstaller>=6.15.0" pyinstaller-hooks-contrib --quiet
}

# PyInstaller 在 Windows 上的 add-data 分隔符为 ';'
$addSep = ';'

Write-Host "运行 PyInstaller 打包..."

$icon = '.\\img\\favicon.ico'
$name = 'ClassWidgets'

# 构造 --add-data 参数（Windows 使用 src;dest）
$addData = @( 
    "data${addSep}data",
    "audio${addSep}audio",
    "img${addSep}img",
    "ui${addSep}ui",
    "font${addSep}font",
    "view${addSep}view",
    "i18n\\*.qm${addSep}i18n",
    "LICENSE${addSep}."
)

$addDataArgs = $addData | ForEach-Object { "--add-data `"$_`"" } | Out-String

# 使用 -w 隐藏控制台窗口，-i 图标，-n 名称，--contents-directory . 把资源复制进 dist 目录
$pyinstallerCmd = "pyinstaller main.py -w -i $icon -n `"$name`" --contents-directory . $($addData -join ' ') --hidden-import darkdetect --strip --optimize 2"

Write-Host "PyInstaller 命令:"
Write-Host $pyinstallerCmd -ForegroundColor Yellow

Invoke-Expression $pyinstallerCmd

if (-not (Test-Path "dist\\$name")) {
    Write-Host "打包失败：未找到 dist\\$name" -ForegroundColor Red
    Pop-Location
    exit 1
}

# 生成 packages 目录并压缩
if (-not (Test-Path packages)) { New-Item -ItemType Directory -Path packages | Out-Null }

if ($Configuration -eq 'Release') {
    $zipName = "ClassWidgets-Windows-x64"
} else {
    $zipName = "Windows-x64_debug-LOCAL"
}

$zipPath = Join-Path 'packages' ("$zipName.zip")
if (Test-Path $zipPath) { Remove-Item $zipPath }

Write-Host "创建 ZIP: $zipPath"
# 使用 Compress-Archive
Set-Location dist
if (Test-Path $name) {
    Compress-Archive -Path "$name\\*" -DestinationPath "..\\packages\\$zipName.zip" -Force
} else {
    Write-Host "dist\$name 不存在，压缩失败" -ForegroundColor Red
    Pop-Location
    exit 1
}
Pop-Location

Write-Host "已生成：packages\\$zipName.zip" -ForegroundColor Green

if ($BuildMsi) {
    Write-Host "尝试构建 MSI（需要已安装 WiX Toolset，candle.exe / light.exe 在 PATH）" -ForegroundColor Cyan
    $wixCandle = Get-Command candle.exe -ErrorAction SilentlyContinue
    $wixLight = Get-Command light.exe -ErrorAction SilentlyContinue
    if (-not $wixCandle -or -not $wixLight) {
        Write-Host "未检测到 WiX (candle.exe 或 light.exe)。请先安装 WiX Toolset，然后将其安装目录下的 bin 添加到 PATH。" -ForegroundColor Yellow
    } else {
        # 将 installer 文件复制到 dist\ClassWidgets 下以便 .wxs 中的相对路径能被解析
        $msiDir = Join-Path $PWD "dist\$name"
        Copy-Item -Path installer\ClassWidgets.wxs -Destination $msiDir -Force
        Copy-Item -Path installer\cleanup.vbs -Destination $msiDir -Force

        Push-Location $msiDir
        Write-Host "在 $msiDir 运行 candle/light 生成 MSI..."
        & candle.exe ClassWidgets.wxs
        if (-not (Test-Path "ClassWidgets.wixobj")) {
            Write-Host "candle 编译失败" -ForegroundColor Red
            Pop-Location
            exit 1
        }
        & light.exe -out "..\\..\\packages\\ClassWidgets-Windows-x64.msi" ClassWidgets.wixobj
        Pop-Location
        Write-Host "已生成 MSI: packages\\ClassWidgets-Windows-x64.msi" -ForegroundColor Green
    }
}

Write-Host "== 构建完成 ==" -ForegroundColor Cyan
