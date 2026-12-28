$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ZipName = 'SILICON_RP.zip'
$ZipUrlBase = 'https://github.com/sermalus/SiliconRP/releases/latest/download/SILICON_RP.zip'

Write-Host ''
Write-Host '==================================================' -ForegroundColor Green
Write-Host '  SILICON RP // PINE RIDGE ROAD 1994 INSTALLER' -ForegroundColor Green
Write-Host '==================================================' -ForegroundColor Green

function Test-GModDir($dir) {
    if ([string]::IsNullOrWhiteSpace($dir)) { return $false }
    return (Test-Path (Join-Path $dir 'gameinfo.txt')) -or (Test-Path (Join-Path $dir 'addons'))
}

function Find-GModDir {
    $candidates = New-Object System.Collections.Generic.List[string]

    $steamPaths = @()
    foreach ($reg in @(
        @{ Path = 'HKCU:\Software\Valve\Steam'; Name = 'SteamPath' },
        @{ Path = 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam'; Name = 'InstallPath' },
        @{ Path = 'HKLM:\SOFTWARE\Valve\Steam'; Name = 'InstallPath' }
    )) {
        try {
            $val = (Get-ItemProperty -Path $reg.Path -Name $reg.Name -ErrorAction Stop).($reg.Name)
            if ($val) { $steamPaths += ($val -replace '/', '\') }
        } catch {}
    }

    foreach ($sp in ($steamPaths | Select-Object -Unique)) {
        $candidates.Add((Join-Path $sp 'steamapps\common\GarrysMod\garrysmod'))
        $vdf = Join-Path $sp 'steamapps\libraryfolders.vdf'
        if (Test-Path $vdf) {
            try {
                $txt = Get-Content -Path $vdf -Raw -Encoding UTF8
                foreach ($m in [regex]::Matches($txt, '"path"\s+"([^"]+)"')) {
                    $lib = $m.Groups[1].Value -replace '\\\\', '\'
                    $candidates.Add((Join-Path $lib 'steamapps\common\GarrysMod\garrysmod'))
                }
            } catch {}
        }
    }

    foreach ($drv in (Get-PSDrive -PSProvider FileSystem)) {
        $r = $drv.Root
        $candidates.Add((Join-Path $r 'SteamLibrary\steamapps\common\GarrysMod\garrysmod'))
        $candidates.Add((Join-Path $r 'Program Files (x86)\Steam\steamapps\common\GarrysMod\garrysmod'))
        $candidates.Add((Join-Path $r 'Steam\steamapps\common\GarrysMod\garrysmod'))
        $candidates.Add((Join-Path $r 'Games\Steam\steamapps\common\GarrysMod\garrysmod'))
    }

    foreach ($c in ($candidates | Select-Object -Unique)) {
        if (Test-GModDir $c) { return $c }
    }
    return $null
}

$GModDir = if ($env:SRP_GMOD_DIR) { $env:SRP_GMOD_DIR } elseif ($env:URP_GMOD_DIR) { $env:URP_GMOD_DIR } else { Find-GModDir }
while (-not (Test-GModDir $GModDir)) {
    Write-Host "[!] Could not find Garry's Mod folder automatically." -ForegroundColor Yellow
    $inputPath = Read-Host 'Enter path to garrysmod folder (e.g. D:\SteamLibrary\steamapps\common\GarrysMod\garrysmod)'
    $inputPath = $inputPath.Trim().Trim('"')
    if (Test-GModDir (Join-Path $inputPath 'garrysmod')) {
        $GModDir = Join-Path $inputPath 'garrysmod'
    } else {
        $GModDir = $inputPath
    }
}

Write-Host "[1/4] Found GMod folder: $GModDir" -ForegroundColor Cyan

$TmpRoot = Join-Path $env:TEMP ('srp_install_' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$TmpZip  = Join-Path $TmpRoot $ZipName
$TmpExt  = Join-Path $TmpRoot 'extract'
New-Item -ItemType Directory -Force -Path $TmpExt | Out-Null

try {
    $localZip = if ($PSScriptRoot) { Join-Path $PSScriptRoot $ZipName }
    if ($localZip -and (Test-Path -LiteralPath $localZip -PathType Leaf)) {
        Write-Host "[2/4] Using $localZip" -ForegroundColor Cyan
        Copy-Item -LiteralPath $localZip -Destination $TmpZip
    } else {
        Write-Host "[2/4] Downloading $ZipName..." -ForegroundColor Cyan
        $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
        if ($curl) {
            & $curl.Source -fSL --retry 3 --retry-delay 2 -o $TmpZip $ZipUrlBase
            if ($LASTEXITCODE -ne 0) {
                throw "Download failed (curl exit $LASTEXITCODE)"
            }
        } else {
            Invoke-WebRequest -Uri $ZipUrlBase -OutFile $TmpZip -UseBasicParsing
        }
    }
    Write-Host '[3/4] Installing Silicon RP addon...' -ForegroundColor Cyan
    Expand-Archive -Path $TmpZip -DestinationPath $TmpExt -Force

    $SrcAddon = Join-Path $TmpExt 'universal_rp_core'
    $CheckFile = Join-Path $SrcAddon 'lua\autorun\sh_urp_config.lua'
    if (-not (Test-Path $CheckFile)) {
        throw 'Archive is missing universal_rp_core\lua\autorun\sh_urp_config.lua'
    }

    $park = Join-Path $TmpExt 'summerpark_atmosphere'
    $parkLua = Join-Path $park 'lua\autorun\summerpark.lua'
    $mapFile = Join-Path $TmpExt 'maps\gm_summerpark.bsp'
    if (!(Test-Path -LiteralPath $mapFile)) {
        $mapFile = Join-Path $TmpExt 'universal_rp_core\maps\gm_summerpark.bsp'
    }
    $installedMap = Join-Path $GModDir 'maps\gm_summerpark.bsp'
    if (!(Test-Path -LiteralPath $parkLua) -or !(Test-Path -LiteralPath $mapFile) -or
        !(Test-Path -LiteralPath (Join-Path $SrcAddon 'materials\silicon\onair\tv_day5_eas_0.vtf'))) {
        throw 'Incomplete build. Use the new SILICON_RP.zip next to this installer.'
    }
    $AddonsDir = Join-Path $GModDir 'addons'
    New-Item -ItemType Directory -Force -Path $AddonsDir | Out-Null

    $DstAddon = Join-Path $AddonsDir 'silicon_rp'
    $legacy1 = Join-Path $AddonsDir 'universal_rp_core'
    $legacy2 = Join-Path $AddonsDir 'polar_night_rp'
    $backup = Join-Path $GModDir ('addons_disabled\silicon_' + [guid]::NewGuid().ToString('N'))
    $root = (Resolve-Path -LiteralPath $AddonsDir).Path
    $dstPark = Join-Path $AddonsDir 'summerpark_atmosphere'
    $previous = @($legacy1, $legacy2, $DstAddon, $dstPark) | Where-Object { Test-Path -LiteralPath $_ }
    foreach ($path in $previous) {
        $item = Get-Item -LiteralPath $path
        $required = if ($path -eq $dstPark) { 'lua\autorun\summerpark.lua' } else { 'lua\autorun\sh_urp_config.lua' }
        if (!$item.PSIsContainer -or $item.Parent.FullName -ne $root -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            !(Test-Path -LiteralPath (Join-Path $path $required))) {
            throw "Unexpected addon path: $path"
        }
    }
    if ($previous) {
        New-Item -ItemType Directory -Path $backup -Force | Out-Null
        foreach ($path in $previous) { Move-Item -LiteralPath $path -Destination $backup }
        Write-Host "Previous version saved in $backup"
    }
    Copy-Item -LiteralPath $SrcAddon -Destination $DstAddon -Recurse
    Copy-Item -LiteralPath $park -Destination $dstPark -Recurse
    New-Item -ItemType Directory -Force -Path (Join-Path $GModDir 'maps') | Out-Null
    if (Test-Path -LiteralPath $installedMap) {
        if ((Get-FileHash -LiteralPath $installedMap).Hash -ne (Get-FileHash -LiteralPath $mapFile).Hash) {
            New-Item -ItemType Directory -Force -Path $backup | Out-Null
            Copy-Item -LiteralPath $installedMap -Destination $backup
            Write-Host "Previous map saved in $backup"
            Copy-Item -LiteralPath $mapFile -Destination $installedMap -Force
        }
    } else {
        Copy-Item -LiteralPath $mapFile -Destination $installedMap
    }
    Write-Host 'Installed SummerPark 5.0 and the circuit bridge.'
    $srcCount = (Get-ChildItem -Path $SrcAddon -Recurse -File).Count
    $dstCount = (Get-ChildItem -Path $DstAddon -Recurse -File).Count
    if ($srcCount -ne $dstCount) {
        throw "File count mismatch after copy: expected $srcCount, got $dstCount"
    }

    Write-Host "[4/4] Done! Installed $dstCount files to addons\silicon_rp." -ForegroundColor Green
}
finally {
    if (Test-Path -LiteralPath $TmpRoot) {
        $scratch = Get-Item -LiteralPath $TmpRoot
        $safeParent = (Resolve-Path -LiteralPath $env:TEMP).Path
        if ($scratch.Parent.FullName -eq $safeParent -and $scratch.Name -match '^srp_install_[0-9a-f]{8}$' -and
            !($scratch.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            Remove-Item -LiteralPath $scratch.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

$ConflictAddon = Join-Path $GModDir 'addons\boreas_rp_core'
if (Test-Path $ConflictAddon) {
    Write-Host ''
    Write-Host '[!] WARNING: Found addons\boreas_rp_core!' -ForegroundColor Yellow
    Write-Host '    Move or remove addons\boreas_rp_core before hosting to avoid HUD/radio/voice conflicts.' -ForegroundColor Yellow
}

if (-not $env:SILICON_SKIP_UI) {
    Write-Host ''
    Write-Host '[5/5] Installing SiliconUI engine...' -ForegroundColor Cyan
    try {
        $uiScript = Invoke-RestMethod -Uri 'https://raw.githubusercontent.com/sermalus/SiliconUI/main/installers/install.ps1' -UseBasicParsing
        & ([scriptblock]::Create($uiScript))
    } catch {
        Write-Warning "SiliconUI install failed: $_"
    }
}

Write-Host ''
Write-Host '==================================================' -ForegroundColor Green
Write-Host '  INSTALLATION COMPLETE!' -ForegroundColor Green
Write-Host '==================================================' -ForegroundColor Green
Write-Host '1. Make sure Garry''s Mod is up to date in Steam.'
Write-Host '2. Mount the required Workshop dependencies. Use gm_summerpark.'
Write-Host "3. Restart Garry's Mod."
Write-Host '4. Start a P2P server (F4 opens Silicon GM panel, !setup gives map setup tool).'
Write-Host ''
