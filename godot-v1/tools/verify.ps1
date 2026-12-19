# 使用标准版 Godot 的控制台程序验证源工程，或直接验证 Windows 单文件中的资源包。
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string] $Engine,
    [string] $Build,
    [switch] $FullHD
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$engineFile = (Resolve-Path -LiteralPath $Engine).Path
$packed = -not [string]::IsNullOrEmpty($Build)
if ($packed) { $package = (Resolve-Path -LiteralPath $Build).Path }
$work = Join-Path ([IO.Path]::GetTempPath()) ('wutong-tests-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$previous = @{}
foreach ($name in 'TEMP','TMP','APPDATA','CAMPUS_FULL_HD','CAMPUS_SCREENSHOTS') {
    $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}

function Invoke-CampusCheck {
    param([string] $Suite, [string] $Expected)
    $log = Join-Path $work ($Suite + '.log')
    $console = Join-Path $work ($Suite + '-console.txt')
    $arguments = @('--verbose','--log-file',$log,'--quit-after','2400')
    if ($FullHD -and $Suite -in 'playthrough','visual') {
        $arguments += @('--audio-driver','Dummy','--disable-vsync','--borderless','--position','2900,2000','--resolution','1920x1080')
    } else {
        $arguments += '--headless'
    }
    if ($packed) {
        # 外置测试脚本从空目录运行，游戏画面、脚本和声音均取自交付给玩家的内嵌包。
        $script = Join-Path $work ($Suite + '.gd')
        Copy-Item -LiteralPath (Join-Path $project ('test/' + $Suite + '.gd')) -Destination $script
        $arguments += @('--main-pack',$package,'--script',$script)
    } else {
        $arguments += @('--path',$project,'--script',('res://test/' + $Suite + '.gd'))
    }
    if ($Suite -eq 'visual') {
        $arguments += @('--','home','setup','breakfast_full','tea','shop','phone','walk','games','people','normal','spending','friends')
    }
    Write-Host ("检查 " + $Suite)
    & $engineFile @arguments *> $console
    $result = $LASTEXITCODE
    $lines = Get-Content -LiteralPath $log -Encoding UTF8
    $lines | Where-Object { $_ -match '^(CASES|ROUTES|COVERAGE|PLAY|MENU|QUIT|VISUAL|NORMAL|SNAP)' }
    # 部分音频清理日志在 Godot 关闭日志文件后才打印，同时校验控制台。
    $problems = ($lines + (Get-Content -LiteralPath $console)) | Where-Object { $_ -match '(SCRIPT ERROR:|ERROR:|WARNING:|Leaked instance:|Resource still in use:)' }
    if ($result -ne 0 -or $problems -or -not ($lines -match $Expected)) {
        $problems | Select-Object -First 8
        throw ("验收失败，请检查 " + $log)
    }
    if ($packed -and $Suite -eq 'playthrough' -and -not ($lines -match 'res://ui/main\.gdc')) {
        throw '没有找到已编译的游戏脚本，无法证明测试运行的是导出包。'
    }
}

Write-Host ("隔离日志目录 " + $work)
Push-Location -LiteralPath $work
try {
    $env:APPDATA = $work
    $env:TEMP = $work
    $env:TMP = $work
    $env:CAMPUS_SCREENSHOTS = $work
    $env:CAMPUS_FULL_HD = '0'
    if ($FullHD) { $env:CAMPUS_FULL_HD = '1' }
    if (-not $packed) {
        # 缓存存在时仍让 Godot 增量检查变动。部分贴图导入错误不会改变进程退出码。
        $importLog = Join-Path $work 'import.log'
        $importConsole = Join-Path $work 'import-console.txt'
        Write-Host '检查工程资源导入'
        & $engineFile --headless --single-threaded-scene --path $project --import --log-file $importLog *> $importConsole
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $importLog) -or
            (Select-String -LiteralPath $importLog,$importConsole -Pattern 'ERROR:|Unicode parsing error:' -Quiet)) {
            throw "工程导入失败，请查看 $importLog 和 $importConsole"
        }
    }
    Invoke-CampusCheck 'rules' '^CASES assertions=\d+ failures=0'
    Invoke-CampusCheck 'routes' '^ROUTES complete: 160 .* errors: 0'
    Invoke-CampusCheck 'balance' '^COVERAGE .*endings=8 .* errors=0'
    Invoke-CampusCheck 'playthrough' '^PLAY clicks=\d+ .* failures=0'
    Invoke-CampusCheck 'quit' '^QUIT stopped=true'
    if ($FullHD) { Invoke-CampusCheck 'visual' '^VISUAL errors: 0' }
    Write-Host '全部通过。'
} finally {
    Pop-Location
    foreach ($name in $previous.Keys) {
        [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process')
    }
}
