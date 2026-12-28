@echo off
chcp 65001 >nul
title Kuzey Studio - Mesai ^& Maas 2027 Global Bento Test Sunucusu
cd /d "%~dp0"
if exist "build\web\index.html" (
    echo Canli test ekrani tarayicida aciliyor: http://127.0.0.1:8096
    start "" "http://127.0.0.1:8096"
    "C:\Users\Kuzey\dev\jdk-21\bin\jwebserver.exe" -b 127.0.0.1 -p 8096 -d "%~dp0build\web"
) else (
    echo Web derlemesi hazirlaniyor, lutfen bekleyin...
    call "C:\Users\Kuzey\dev\flutter\bin\flutter.bat" build web --release --no-tree-shake-icons
    start "" "http://127.0.0.1:8096"
    "C:\Users\Kuzey\dev\jdk-21\bin\jwebserver.exe" -b 127.0.0.1 -p 8096 -d "%~dp0build\web"
)
