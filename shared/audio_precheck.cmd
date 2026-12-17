@echo off & setlocal enabledelayedexpansion

:INIT
set "AP_ACTION=%~1"
set "PS_SCRIPT=%TEMP%\audio_precheck_%RANDOM%_%RANDOM%.ps1"
set "S=" & set "E="
for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_AUDIO_PRECHECK_BEGIN#" "%~f0"`) do set /a S=%%A
for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_AUDIO_PRECHECK_END#" "%~f0"`) do set /a E=%%A-S
if not defined S exit /b 9
set /a E=E
if %E% LEQ 0 exit /b 9

powershell -NoProfile -Command ^
  "$lines = Get-Content -Path '%~f0' -Encoding UTF8;" ^
  "$start = %S%;" ^
  "$end = $start + %E% - 1;" ^
  "$lines[$start..$end] | Out-File -FilePath '%PS_SCRIPT%' -Encoding utf8 -Force"

if /i "%AP_ACTION%"=="pre" (
  powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -Action pre -VideoFile "%~2" -AudioMode "%~3" -AudioToken "%~4" -FixedFile "%~5" -ResultFile "%~6"
) else if /i "%AP_ACTION%"=="verify" (
  powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -Action verify -VideoFile "%~2" -OutputFile "%~3" -AudioToken "%~4" -ResultFile "%~5" -SkipDuration "%~6"
) else (
  set "RC=9"
  goto :END
)
set "RC=%ERRORLEVEL%"

:END
if exist "%PS_SCRIPT%" del /F "%PS_SCRIPT%" >nul 2>&1
exit /b %RC%

#PS_AUDIO_PRECHECK_BEGIN#
param(
    [Parameter(Mandatory=$true)][ValidateSet('pre','verify')][string]$Action,
    [Parameter(Mandatory=$true)][string]$VideoFile,
    [string]$AudioMode = '',
    [string]$AudioToken = '',
    [string]$FixedFile = '',
    [string]$ThresholdMs = '1000',
    [string]$ResultFile = '',
    [string]$OutputFile = '',
    [string]$SkipDuration = '0'
)
$ErrorActionPreference = 'Stop'
$Inv = [System.Globalization.CultureInfo]::InvariantCulture
$script:ResultLines = @()

function Clean-Value([string]$Value) {
    if ($null -eq $Value) { return '' }
    return (('' + $Value) -replace '["\r\n]', ' ').Trim()
}
function Add-Result([string]$Name, [string]$Value) {
    $script:ResultLines += ('SET "' + $Name + '=' + (Clean-Value $Value) + '"')
}
function Save-Result {
    if ($ResultFile) {
        $enc = New-Object System.Text.ASCIIEncoding
        [System.IO.File]::WriteAllLines($ResultFile, $script:ResultLines, $enc)
    }
}
function Get-StreamList([string]$Path) {
    $raw = (& ffprobe.exe -v error -show_streams -of json -- $Path 2>$null | Out-String)
    if (-not $raw -or -not $raw.Trim()) { return @() }
    $j = $raw | ConvertFrom-Json
    return @($j.streams)
}
function Get-FirstPts([string]$Path, [string]$Spec) {
    $out = @(& ffprobe.exe -v error -select_streams $Spec -read_intervals '0%+#1' -show_entries packet=pts_time -of csv=p=0 -- $Path 2>$null)
    foreach ($x in $out) {
        $t = ('' + $x).Trim()
        if ($t -match '^-?\d+(\.\d+)?$') {
            return [double]::Parse($t, $Inv)
        }
    }
    return $null
}
function Get-Lang($Stream) {
    $l = ''
    if ($null -ne $Stream.tags -and $null -ne $Stream.tags.language) { $l = '' + $Stream.tags.language }
    return $l.Trim().ToLowerInvariant()
}
function Canon-Lang([string]$Lang) {
    $l = ('' + $Lang).Trim().ToLowerInvariant()
    if ($l -eq 'ger' -or $l -eq 'deu') { return 'ger' }
    if ($l -eq '') { return 'und' }
    return $l
}
function Get-Duration([string]$Path) {
    $out = @(& ffprobe.exe -v error -show_entries format=duration -of default=nw=1:nk=1 -- $Path 2>$null)
    foreach ($x in $out) {
        $t = ('' + $x).Trim()
        if ($t -match '^\d+(\.\d+)?$') {
            return [double]::Parse($t, $Inv)
        }
    }
    return $null
}
function Set-PreResult([string]$Act, [int]$DelayMs, [string]$Lang, [int]$GermanCount, [string]$Reason) {
    $script:ResultLines = @()
    Add-Result 'AUDIO_PRE_ACTION' $Act
    Add-Result 'AUDIO_PRE_DELAY_MS' ('' + $DelayMs)
    Add-Result 'AUDIO_PRE_LANG' $Lang
    Add-Result 'AUDIO_PRE_GERMAN_COUNT' ('' + $GermanCount)
    Add-Result 'AUDIO_PRE_REASON' $Reason
}
function Set-VerifyResult([string]$Status, [string]$Reason) {
    $script:ResultLines = @()
    Add-Result 'AUDIO_VERIFY_STATUS' $Status
    Add-Result 'AUDIO_VERIFY_REASON' $Reason
}
function Invoke-Precheck {
    $streams = Get-StreamList $VideoFile
    if ($streams.Count -eq 0) {
        Set-PreResult 'ERROR' 0 '' 0 'could not read source streams'
        return
    }
    $audio = @($streams | Where-Object { $_.codec_type -eq 'audio' })
    if ($audio.Count -eq 0) {
        Set-PreResult 'OK' 0 '' 0 ''
        return
    }
    $first = $audio[0]
    $lang = Get-Lang $first
    if ($lang -ne 'ger' -and $lang -ne 'deu') {
        Set-PreResult 'OK' 0 $lang 0 ''
        return
    }
    $germanCount = 0
    foreach ($a in $audio) {
        $l = Get-Lang $a
        if ($l -eq 'ger' -or $l -eq 'deu') { $germanCount += 1 }
    }
    $vpts = Get-FirstPts $VideoFile 'v:0'
    $apts = Get-FirstPts $VideoFile 'a:0'
    if ($null -eq $vpts -or $null -eq $apts) {
        Set-PreResult 'ERROR' 0 $lang $germanCount 'could not read first packet timestamps'
        return
    }
    $delayMs = [int][math]::Round((($apts - $vpts) * 1000.0))
    if ($delayMs -le [int]$ThresholdMs) {
        Set-PreResult 'OK' $delayMs $lang $germanCount ''
        return
    }
    if ($germanCount -gt 1) {
        Set-PreResult 'MOVE_CHECK' $delayMs $lang $germanCount ('first audio is ' + $lang + ' and delayed by ' + $delayMs + ' ms; multiple GER/DEU audio tracks present')
        return
    }
    if ($AudioMode -match '^copy') {
        Set-PreResult 'WARN_COPY' $delayMs $lang $germanCount ('first audio is ' + $lang + ' and delayed by ' + $delayMs + ' ms; audio mode ' + $AudioMode + ' is copy-only')
        return
    }
    Write-Host ('WARNING: First audio track (' + $lang + ') starts ' + $delayMs + ' ms after video - normalizing with leading silence.')
    $mode = $AudioMode.ToLowerInvariant()
    $channels = 0
    try { $channels = [int]$first.channels } catch { $channels = 0 }
    $ffargs = @('-hide_banner', '-v', 'error', '-y', '-i', $VideoFile, '-map', '0', '-c', 'copy')
    if ($mode -eq 'ac3') {
        $br = '192k'
        if ($channels -gt 2) { $br = '384k' }
        $ffargs += @('-c:a:0', 'ac3', '-b:a:0', $br)
        if ($channels -gt 6) { $ffargs += @('-ac:a:0', '6') }
    } elseif ($mode -eq 'aac') {
        $br = '128k'
        if ($channels -gt 2) { $br = '256k' }
        $ffargs += @('-c:a:0', 'aac', '-b:a:0', $br)
    } elseif ($mode -eq 'aacs') {
        $ffargs += @('-c:a:0', 'aac', '-b:a:0', '128k', '-ac:a:0', '2')
    } elseif ($mode -eq 'eac3') {
        $br = '320k'
        if ($channels -gt 2) { $br = '640k' }
        $ffargs += @('-c:a:0', 'eac3', '-b:a:0', $br)
    } else {
        Set-PreResult 'ERROR' $delayMs $lang $germanCount ('unsupported audio mode ' + $AudioMode + ' for normalization')
        return
    }
    $ffargs += @('-filter:a:0', 'aresample=async=1:first_pts=0', '-map_metadata', '0', '-map_chapters', '0', $FixedFile)
    if (Test-Path -LiteralPath $FixedFile) { Remove-Item -LiteralPath $FixedFile -Force -ErrorAction SilentlyContinue }
    $ffout = (& ffmpeg.exe @ffargs 2>&1 | Out-String)
    $rc = $LASTEXITCODE
    if ($rc -ne 0 -or -not (Test-Path -LiteralPath $FixedFile)) {
        if (Test-Path -LiteralPath $FixedFile) { Remove-Item -LiteralPath $FixedFile -Force -ErrorAction SilentlyContinue }
        Set-PreResult 'ERROR' $delayMs $lang $germanCount ('normalization ffmpeg failed rc ' + $rc)
        return
    }
    try {
        $fstreams = Get-StreamList $FixedFile
        $faudio = @($fstreams | Where-Object { $_.codec_type -eq 'audio' })
        $fpts = Get-FirstPts $FixedFile 'a:0'
        if (($fstreams.Count -ne $streams.Count) -or ($faudio.Count -ne $audio.Count) -or ($null -eq $fpts) -or ($fpts -gt 0.1)) {
            Remove-Item -LiteralPath $FixedFile -Force -ErrorAction SilentlyContinue
            Set-PreResult 'ERROR' $delayMs $lang $germanCount 'normalized temp file failed validation'
            return
        }
    } catch {
        if (Test-Path -LiteralPath $FixedFile) { Remove-Item -LiteralPath $FixedFile -Force -ErrorAction SilentlyContinue }
        Set-PreResult 'ERROR' $delayMs $lang $germanCount 'normalized temp file failed validation'
        return
    }
    Set-PreResult 'FIXED' $delayMs $lang $germanCount ('normalized first audio track with leading silence')
}
function Invoke-Verify {
    if (-not (Test-Path -LiteralPath $VideoFile)) { Set-VerifyResult 'ERROR' 'source file missing'; return }
    if (-not (Test-Path -LiteralPath $OutputFile)) { Set-VerifyResult 'ERROR' 'output file missing'; return }
    $srcStreams = Get-StreamList $VideoFile
    $outStreams = Get-StreamList $OutputFile
    $sa = @($srcStreams | Where-Object { $_.codec_type -eq 'audio' })
    $oa = @($outStreams | Where-Object { $_.codec_type -eq 'audio' })
    $tok = ('' + $AudioToken).Trim().ToLowerInvariant()
    $expected = @($sa)
    if ($tok -eq 'copy1') {
        $expected = @()
        if ($sa.Count -ge 1) { $expected = @($sa[0]) }
    } elseif ($tok -eq 'copy2') {
        $expected = @()
        if ($sa.Count -ge 2) { $expected = @($sa[1]) }
    } elseif ($tok -eq 'copy12') {
        $expected = @()
        if ($sa.Count -ge 1) { $expected += $sa[0] }
        if ($sa.Count -ge 2) { $expected += $sa[1] }
    } elseif ($tok -eq 'copy23') {
        $expected = @()
        if ($sa.Count -ge 2) { $expected += $sa[1] }
        if ($sa.Count -ge 3) { $expected += $sa[2] }
    }
    if ($expected.Count -ne $oa.Count) {
        Set-VerifyResult 'FAIL' ('audio track count source=' + $expected.Count + ' output=' + $oa.Count)
        return
    }
    $srcLangs = @()
    foreach ($s in $expected) { $srcLangs += (Canon-Lang (Get-Lang $s)) }
    $outLangs = @()
    foreach ($s in $oa) { $outLangs += (Canon-Lang (Get-Lang $s)) }
    if (($srcLangs -join ',') -ne ($outLangs -join ',')) {
        Set-VerifyResult 'FAIL' ('audio languages differ source=' + ($srcLangs -join ',') + ' output=' + ($outLangs -join ','))
        return
    }
    if ($SkipDuration -ne '1') {
        $sd = Get-Duration $VideoFile
        $od = Get-Duration $OutputFile
        if ($null -ne $sd -and $null -ne $od -and $sd -gt 0 -and $od -gt 0) {
            $tol = [math]::Max(5.0, ($sd * 0.002))
            if ([math]::Abs($od - $sd) -gt $tol) {
                Set-VerifyResult 'FAIL' ('duration differs source=' + [math]::Round($sd, 1) + 's output=' + [math]::Round($od, 1) + 's')
                return
            }
        }
    }
    Set-VerifyResult 'OK' ''
}

try {
    if ($Action -eq 'pre') {
        Invoke-Precheck
    } else {
        Invoke-Verify
    }
} catch {
    if ($Action -eq 'pre') {
        Set-PreResult 'ERROR' 0 '' 0 ('audio precheck exception: ' + $_.Exception.Message)
    } else {
        Set-VerifyResult 'ERROR' ('audio verification exception: ' + $_.Exception.Message)
    }
}
Save-Result
exit 0
#PS_AUDIO_PRECHECK_END#
