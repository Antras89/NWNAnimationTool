#requires -Version 5.1
param(
 [Parameter(Mandatory=$true)][string]$GodotExe,
 [Parameter(Mandatory=$true)][string]$InnoCompiler,
 [Parameter(Mandatory=$true)][string]$PythonZip,
 [Parameter(Mandatory=$true)][string]$PoseModel,
 [string]$PoseSitePackages = "",
 [string]$PythonExe = "python",
 [string]$Version = "2026.12.04"
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root 'dist'
$payload = Join-Path ([System.IO.Path]::GetTempPath()) ('nwn-' + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Force -Path $dist | Out-Null
New-Item -ItemType Directory -Force -Path $payload | Out-Null
if ((Get-FileHash -LiteralPath $PythonZip).Hash -ne '4ACBED6DD1C744B0376E3B1CF57CE906F9DC9E95E68824584C8099A63025A3C3') { throw 'Expected official Python 3.12.10 embedded x64 archive.' }
& $GodotExe --headless --editor --path $root --import --quit
if ($LASTEXITCODE -ne 0) { throw 'Godot import failed' }
& $GodotExe --headless --path $root --export-pack 'Windows Desktop' (Join-Path $payload 'NWNAnimationTool.pck')
if ($LASTEXITCODE -ne 0) { throw 'Godot pack export failed' }
Copy-Item -LiteralPath $GodotExe -Destination (Join-Path $payload 'NWNAnimationTool.exe')
Copy-Item -LiteralPath (Join-Path $root 'content') -Destination $payload -Recurse
Copy-Item -LiteralPath (Join-Path $root 'LICENSE') -Destination $payload
Copy-Item -LiteralPath (Join-Path $root 'docs/windows-installer.md') -Destination (Join-Path $payload 'README.txt')
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'GODOT-LICENSE.txt') -Destination $payload
$runtime = Join-Path $payload 'runtime'
Expand-Archive -LiteralPath $PythonZip -DestinationPath $runtime
@('python312.zip','.','Lib/site-packages','import site') | Set-Content -LiteralPath (Join-Path $runtime 'python312._pth') -Encoding ASCII
$packages = Join-Path $runtime 'Lib/site-packages'
New-Item -ItemType Directory -Force -Path $packages | Out-Null
if ($PoseSitePackages) {
 Get-ChildItem -LiteralPath $PoseSitePackages | Where-Object { $_.Name -notmatch '^(pip|__pycache__)(-|$)' } | Copy-Item -Destination $packages -Recurse
 Get-ChildItem -LiteralPath $packages -Recurse -File | Where-Object { $_.Extension -eq '.pyc' -or $_.Name -eq 'direct_url.json' } | Remove-Item
} else {
 & $PythonExe -m pip install --only-binary=:all: --target $packages -r (Join-Path $PSScriptRoot 'pose-requirements.txt')
 if ($LASTEXITCODE -ne 0) { throw 'Pose dependency installation failed; use Python 3.12 x64.' }
}
Copy-Item -LiteralPath $PoseModel -Destination (Join-Path $runtime 'pose_landmarker_full.task')
& (Join-Path $runtime 'python.exe') -B -c 'import mediapipe, cv2, PIL; print("Portable pose runtime OK")'
if ($LASTEXITCODE -ne 0) { throw 'Portable pose runtime failed' }
& $InnoCompiler "/DAppVersion=$Version" "/DPayloadDir=$payload" "/DOutputDir=$dist" (Join-Path $PSScriptRoot 'NWNAnimationTool.iss')
if ($LASTEXITCODE -ne 0) { throw 'Installer compilation failed' }
$setup = Join-Path $dist "NWNAnimationTool-Setup-$Version-win64.exe"
(Get-FileHash -LiteralPath $setup).Hash.ToLower() + '  ' + (Split-Path -Leaf $setup) | Set-Content -LiteralPath "$setup.sha256" -Encoding ASCII
Write-Output "Installer: $setup"
Write-Output "Payload: $payload"
