@echo off
setlocal
cd /d "%~dp0"

if not exist dist mkdir dist
if errorlevel 1 (
    echo Failed to create the dist directory.
    exit /b 1
)

echo Bundling standalone library...
darklua process bundle/entry.luau dist/OpenRooms.luau --config darklua.bundle.json
if errorlevel 1 (
    echo Darklua bundling failed.
    exit /b 1
)

echo Building Roblox place file...
rojo build default.project.json --output dist/OpenRooms.rbxlx
if errorlevel 1 (
    echo Rojo build failed.
    exit /b 1
)

echo Building API documentation...
ldoc .
if errorlevel 1 (
    echo LDoc documentation build failed.
    exit /b 1
)

echo.
echo Standalone library: %CD%\dist\OpenRooms.luau
echo Place file:         %CD%\dist\OpenRooms.rbxlx
echo API documentation:  %CD%\docs\api\index.html
exit /b 0
