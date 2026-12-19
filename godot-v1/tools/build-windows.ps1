# ISCC 构建原生 Windows x64 安装包，MakeNSIS 保留旧版 x86 构建入口。
[CmdletBinding(DefaultParameterSetName = 'x64')]
param(
    [Parameter(Mandatory = $true)][string] $Engine,
    [Parameter(Mandatory = $true, ParameterSetName = 'x64')][string] $ISCC,
    [Parameter(Mandatory = $true, ParameterSetName = 'x86')][string] $MakeNSIS,
    [string] $Template
)

$ErrorActionPreference = 'Stop'
$arch = $PSCmdlet.ParameterSetName
$project = Split-Path -Parent $PSScriptRoot
$godot = (Resolve-Path -LiteralPath $Engine).Path
$destination = Join-Path $project 'delivery'
$stage = Join-Path ([IO.Path]::GetTempPath()) ('game-monly-build-' + [Guid]::NewGuid().ToString('N'))
$source = Join-Path $stage 'project'
$game = Join-Path $stage "game_monly-win-$arch.exe"
$setup = Join-Path $stage "game_monly-win-$arch-setup.exe"
if ($arch -eq 'x64') {
    $compiler = (Resolve-Path -LiteralPath $ISCC).Path
    $preset = 'Windows Desktop'
    $machine = 0x8664
    $magic = 0x20b
} else {
    $compiler = (Resolve-Path -LiteralPath $MakeNSIS).Path
    $preset = 'Windows x86'
    $machine = 0x14c
    $magic = 0x10b
}

function Assert-MonthlyArchitecture {
    param([string] $FilePath)
    $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($FilePath))
    try {
        if ($reader.ReadUInt16() -ne 0x5A4D) { throw "缺少 MZ 文件头 $FilePath" }
        $reader.BaseStream.Position = 60
        $offset = $reader.ReadInt32()
        $reader.BaseStream.Position = $offset
        if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne $machine) {
            throw "可执行文件处理器架构与 $arch 不符 $FilePath"
        }
        $reader.BaseStream.Position = $offset + 24
        if ($reader.ReadUInt16() -ne $magic) { throw "PE 格式与 $arch 不符 $FilePath" }
    } finally {
        $reader.Dispose()
    }
}

function Invoke-MonthlyExportStep {
    param([string] $Name, [string[]] $Options)
    $log = Join-Path $stage ($Name + '.log')
    $console = Join-Path $stage ($Name + '-console.txt')
    & $godot --headless --single-threaded-scene --path $source --log-file $log @Options *> $console
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $log) -or
        (Select-String -LiteralPath $log,$console -Pattern 'ERROR:|Unicode parsing error:' -Quiet)) {
        throw "Godot 构建失败，请查看 $log 和 $console"
    }
}

New-Item -ItemType Directory -Path $source, $destination -Force | Out-Null
Write-Host "构建 $arch 版本，隔离目录 $stage"
# 仅复制运行所需的源文件，不打包存档、测试、说明、历史产物和导出凭据。
foreach ($relative in 'core','story','ui','art','audio','type','project.godot','main.tscn','export_presets.cfg') {
    Copy-Item -LiteralPath (Join-Path $project $relative) -Destination $source -Recurse
}
$versionLine = [IO.File]::ReadAllText((Join-Path $source 'project.godot'))
$version = [regex]::Match($versionLine,'(?m)^config/version="(\d+\.\d+\.\d+)"').Groups[1].Value
if (-not $version) { throw '请先设置三段式游戏版本号。' }
if ($Template) {
    # 同版本的官方模板可以直接指定，改动仅限当前预设的临时副本。
    $templateFile = (Resolve-Path -LiteralPath $Template).Path
    Assert-MonthlyArchitecture $templateFile
    $configuration = Join-Path $source 'export_presets.cfg'
    $cfg = [IO.File]::ReadAllText($configuration)
    $section = [regex]::Match($cfg, '(?m)^\[preset\.(\d+)\]\s+name="' + [regex]::Escape($preset) + '"')
    if (-not $section.Success) { throw "找不到 $preset 导出预设" }
    $start = $cfg.IndexOf('[preset.' + $section.Groups[1].Value + '.options]')
    if ($start -lt 0) { throw "找不到 $preset 的导出选项" }
    $end = $cfg.IndexOf('[preset.', $start + 1)
    if ($end -lt 0) { $end = $cfg.Length }
    $options = $cfg.Substring($start,$end - $start)
    $updated = $options.Replace('custom_template/release=""','custom_template/release="' + $templateFile.Replace('\','/') + '"')
    if ($updated -eq $options) { throw '请检查导出预设中的发布模板路径。' }
    [IO.File]::WriteAllText($configuration, $cfg.Substring(0,$start) + $updated + $cfg.Substring($end), [Text.UTF8Encoding]::new($false))
}

Invoke-MonthlyExportStep 'import' @('--import')
Invoke-MonthlyExportStep 'export' @('--export-release',$preset,$game)
Assert-MonthlyArchitecture $game
if (Test-Path -LiteralPath ([IO.Path]::ChangeExtension($game, '.pck'))) { throw '游戏主包需要内嵌到 EXE。' }

if ($arch -eq 'x64') {
    & $compiler "--output-dir=$stage" "--define=GameFile=$game" "--define=GameVersion=$version" '--quiet' (Join-Path $PSScriptRoot 'windows-x64.iss')
} else {
    $kb = [int][Math]::Ceiling((Get-Item -LiteralPath $game).Length / 1024.0)
    & $compiler '/V2' '/INPUTCHARSET' 'UTF8' "/DBINARY=$game" "/DOUTPUT=$setup" "/DVERSION=$version" "/DSIZE_KB=$kb" (Join-Path $PSScriptRoot 'windows-x86.nsi')
}
if ($LASTEXITCODE -ne 0) { throw "$arch 安装包构建失败" }
Assert-MonthlyArchitecture $setup
foreach ($file in $game,$setup) {
    $target = Join-Path $destination ([IO.Path]::GetFileName($file))
    Copy-Item -LiteralPath $file -Destination $target -Force
    $sha = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
    if ($sha -ne (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash) { throw '拷贝校验失败' }
    Write-Output "$sha  $target"
}
