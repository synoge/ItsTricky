# Launch ItsTricky with the installed Godot 4 binary.
$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $MyInvocation.MyCommand.Path
$godot = $null
foreach ($c in @(
	"godot",
	"$env:LOCALAPPDATA\Microsoft\WinGet\Links\godot.exe",
	"$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.1-stable_win64.exe"
)) {
	if ($c -eq "godot") {
		$cmd = Get-Command godot -ErrorAction SilentlyContinue
		if ($cmd) { $godot = $cmd.Source; break }
	} elseif (Test-Path $c) {
		$godot = $c
		break
	}
}
if (-not $godot) {
	Write-Error "Godot not found. Install with: winget install GodotEngine.GodotEngine"
}
Write-Host "Starting ItsTricky with $godot"
Start-Process -FilePath $godot -ArgumentList @("--path", $project)
