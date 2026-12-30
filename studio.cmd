@echo off
cd /d "%~dp0"
set "GODOT="
for %%G in ("%~dp0.tools\godot-4.7.2\*_console.exe") do set "GODOT=%%~fG"
if not defined GODOT (
  echo Godot 4.7.2 console executable not found in .tools\godot-4.7.2
  exit /b 1
)
claude --mcp-config .mcp.json --strict-mcp-config %*
