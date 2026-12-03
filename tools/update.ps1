# ipdw 更新脚本（Windows）
#
# 作用：从 GitHub Release 的固定地址 latest 拉最新未签名 IPA，交给 Sideloadly 重签安装。
# 配合 Sideloadly 自带的 daemon：装好一次后，daemon 会每 7 天自动重签，签名不会过期。
#
# 首次使用前，需要在 Sideloadly 里手动填一次 Apple ID 并点 Start（密码不能脚本代填）；
# 勾选保存凭据后，之后的更新才能一键跑完。
#
# 用法：
#   pwsh -File tools\update.ps1            # 有新版才装
#   pwsh -File tools\update.ps1 -Force     # 强制重装当前 latest

param(
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

$repo      = 'TNEllya/ipdw'
$assetUrl  = "https://github.com/$repo/releases/download/latest/ipdw-unsigned.ipa"
$stateDir  = Join-Path $env:LOCALAPPDATA 'ipdw'
$stateFile = Join-Path $stateDir 'last-install.txt'
$ipaDir    = Join-Path $PSScriptRoot '..\build'
$ipaPath   = Join-Path $ipaDir 'ipdw-unsigned.ipa'

New-Item -ItemType Directory -Force $stateDir | Out-Null
New-Item -ItemType Directory -Force $ipaDir  | Out-Null

Write-Host '==> 查询 latest release' -ForegroundColor Cyan
$release = Invoke-RestMethod "https://api.github.com/repos/$repo/releases/tags/latest" `
    -Headers @{ 'User-Agent' = 'ipdw-update'; 'Accept' = 'application/vnd.github+json' }

$stamp = $release.updated_at
$asset = $release.assets | Where-Object { $_.name -eq 'ipdw-unsigned.ipa' } | Select-Object -First 1
if (-not $asset) { throw "latest release 里没有 ipdw-unsigned.ipa" }

Write-Host ("    release: {0}  更新于 {1}  大小 {2:N0} 字节" -f $release.tag_name, $stamp, $asset.size)

$last = if (Test-Path $stateFile) { (Get-Content $stateFile -Raw).Trim() } else { '' }
if (-not $Force -and $last -eq $stamp) {
    Write-Host '    已经是最新版本，跳过。要强制重装加 -Force。' -ForegroundColor Yellow
    return
}

Write-Host '==> 下载 IPA' -ForegroundColor Cyan
Invoke-WebRequest -Uri $assetUrl -OutFile $ipaPath -UseBasicParsing
$size = (Get-Item $ipaPath).Length
Write-Host ("    已保存 {0}（{1:N0} 字节）" -f $ipaPath, $size)

Write-Host '==> 检查设备' -ForegroundColor Cyan
$device = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
    Where-Object { $_.FriendlyName -match 'Apple iPhone' } | Select-Object -First 1
if (-not $device) {
    Write-Warning '没检测到 iPhone。请用数据线连上、解锁并信任此电脑，然后重跑本脚本。'
    return
}
Write-Host ('    设备: ' + $device.FriendlyName)

$sideloadly = Join-Path $env:LOCALAPPDATA 'Sideloadly\Sideloadly.exe'
if (-not (Test-Path $sideloadly)) { throw "找不到 Sideloadly：$sideloadly" }

Write-Host '==> 交给 Sideloadly' -ForegroundColor Cyan
Get-Process sideloadly -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Start-Process -FilePath $sideloadly -ArgumentList "`"$ipaPath`""
Start-Sleep -Seconds 8

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

$proc = Get-Process sideloadly -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $proc) { throw 'Sideloadly 没起来' }

$root = [System.Windows.Automation.AutomationElement]::RootElement
$cond = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::ProcessIdProperty, $proc.Id)
$win = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $cond)
if (-not $win) { throw '拿不到 Sideloadly 窗口' }

$win.SetFocus()

$startCond = New-Object System.Windows.Automation.AndCondition(
    (New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
        [System.Windows.Automation.ControlType]::Button)),
    (New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::NameProperty, 'Start')))

$startBtn = $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $startCond)
if (-not $startBtn) { throw '找不到 Start 按钮' }

$editCond = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
    [System.Windows.Automation.ControlType]::Edit)
$appleIdBox = $win.FindAll([System.Windows.Automation.TreeScope]::Descendants, $editCond) |
    Select-Object -First 1

$appleIdValue = ''
if ($appleIdBox) {
    try {
        $appleIdValue = $appleIdBox.GetCurrentPattern(
            [System.Windows.Automation.ValuePattern]::Pattern).Current.Value
    } catch {
        $appleIdValue = ''
    }
}

if ([string]::IsNullOrWhiteSpace($appleIdValue)) {
    Write-Warning 'Apple ID 还没填。请在 Sideloadly 里填一次账号密码并勾选保存，之后本脚本才能全自动。'
    return
}

Write-Host '==> 点击 Start' -ForegroundColor Cyan
$startBtn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()

Write-Host '    已触发安装。接下来 Sideloadly 会自己跑完签名与安装；'
Write-Host '    如果弹出密码框或双重认证验证码，按提示填一次即可。'
Write-Host ''
Write-Host '    安装完成后，Sideloadly 的 daemon 会在后台每 7 天自动重签，签名不会过期。'
Write-Host '    想确认续签状态：Sideloadly 窗口里的 installations 列表，或 %LOCALAPPDATA%\Sideloadly\sideloadlydaemon.log'

Set-Content -Path $stateFile -Value $stamp -Encoding UTF8
Write-Host ("    已记录版本时间戳 {0}" -f $stamp)
