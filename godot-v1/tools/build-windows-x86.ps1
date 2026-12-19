# 用标准版 Godot Windows 控制台程序和 NSIS 3 构建 32 位游戏及单文件安装包。
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string] $Engine,
    [Parameter(Mandatory = $true)][string] $MakeNSIS,
    [string] $Template
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$godot = (Resolve-Path -LiteralPath $Engine).Path
$compiler = (Resolve-Path -LiteralPath $MakeNSIS).Path
$destination = Join-Path $project 'delivery'
$stage = Join-Path ([IO.Path]::GetTempPath()) ('game-monly-build-' + [Guid]::NewGuid().ToString('N'))
$source = Join-Path $stage 'project'
$game = Join-Path $stage 'game_monly-win-x86.exe'
$setup = Join-Path $stage 'game_monly-win-x86-setup.exe'

function Test-MonthlyWin32 {
    param([string] $FilePath)
    $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($FilePath))
    try {
        if ($reader.ReadUInt16() -ne 0x5A4D) { throw "缺少 MZ 文件头 $FilePath" }
        $reader.BaseStream.Position = 60
        $offset = $reader.ReadInt32()
        $reader.BaseStream.Position = $offset
        if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne 0x14c) {
            throw "该文件并非 Windows x86 程序 $FilePath"
        }
        $reader.BaseStream.Position = $offset + 24
        if ($reader.ReadUInt16() -ne 0x10b) { throw "该文件并非 PE32 $FilePath" }
    } finally {
        $reader.Dispose()
    }
}

function Invoke-MonthlyExportStep {
    param([string] $Name, [string[]] $Options)
    $log = Join-Path $stage ($Name + '.log')
    & $godot --headless --single-threaded-scene --path $source --log-file $log @Options | Out-Null
    if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:|SCRIPT ERROR:|Unicode parsing error:' -Quiet)) {
        throw "Godot 构建失败，请查看 $log"
    }
}

New-Item -ItemType Directory -Path $source, $destination -Force | Out-Null
Write-Host "隔离构建目录 $stage"
# 仅将运行所需的源文件复制到临时目录，不打包存档、测试、说明、历史产物和导出凭据。
foreach ($relative in 'core','story','ui','art','audio','type','project.godot','main.tscn','export_presets.cfg') {
    Copy-Item -LiteralPath (Join-Path $project $relative) -Destination $source -Recurse
}
$versionLine = [IO.File]::ReadAllText((Join-Path $source 'project.godot'))
$version = [regex]::Match($versionLine,'(?m)^config/version="(\d+\.\d+\.\d+)"').Groups[1].Value
if (-not $version) { throw '请先设置三段式游戏版本号。' }

if ($Template) {
    # 如果模板尚未安装，可在本次构建中指定同版本的标准版 x86_32 发布模板。
    $templateFile = (Resolve-Path -LiteralPath $Template).Path
    Test-MonthlyWin32 $templateFile
    $configuration = Join-Path $source 'export_presets.cfg'
    $cfg = [IO.File]::ReadAllText($configuration)
    $start = $cfg.IndexOf('[preset.1.options]')
    if ($start -lt 0) { throw '找不到 Windows x86 导出预设' }
    $cfg = $cfg.Substring(0,$start) + $cfg.Substring($start).Replace('custom_template/release=""','custom_template/release="' + $templateFile.Replace('\','/') + '"')
    [IO.File]::WriteAllText($configuration, $cfg, [Text.UTF8Encoding]::new($false))
}

Invoke-MonthlyExportStep 'import' @('--import')
Invoke-MonthlyExportStep 'export' @('--export-release','Windows x86',$game)
Test-MonthlyWin32 $game
if (Test-Path -LiteralPath ([IO.Path]::ChangeExtension($game, '.pck'))) { throw '游戏主包需要内嵌到 EXE。' }
$kb = [int][Math]::Ceiling((Get-Item -LiteralPath $game).Length / 1024.0)
& $compiler '/V2' '/INPUTCHARSET' 'UTF8' "/DBINARY=$game" "/DOUTPUT=$setup" "/DVERSION=$version" "/DSIZE_KB=$kb" (Join-Path $PSScriptRoot 'windows-x86.nsi')
if ($LASTEXITCODE -ne 0) { throw 'NSIS 打包失败' }
Test-MonthlyWin32 $setup

foreach ($file in $game,$setup) {
    $target = Join-Path $destination ([IO.Path]::GetFileName($file))
    Copy-Item -LiteralPath $file -Destination $target -Force
    $sha = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
    if ($sha -ne (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash) { throw '拷贝校验失败' }
    Write-Output "$sha  $target"
}
