# Corre todas las pruebas de gdUnit4 sin abrir el editor (Windows).
# Uso: .\tools\run_tests.ps1 [carpeta-de-pruebas]
# Requiere la variable de entorno GODOT con la ruta a Godot_v4.8-stable_win64_console.exe
param([string]$Tests = "res://test")
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
if (-not $env:GODOT) { throw "Define la variable GODOT con la ruta a Godot_v4.8-stable_win64_console.exe" }
& $env:GODOT --headless --path . --import *> $null
& $env:GODOT --headless --path . -s -d res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a $Tests --ignoreHeadlessMode -c
exit $LASTEXITCODE
