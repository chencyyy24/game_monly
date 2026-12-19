# 兼容历史的 32 位打包命令。默认发布版使用 build-windows.ps1 -ISCC。
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string] $Engine,
    [Parameter(Mandatory = $true)][string] $MakeNSIS,
    [string] $Template
)
& (Join-Path $PSScriptRoot 'build-windows.ps1') @PSBoundParameters
