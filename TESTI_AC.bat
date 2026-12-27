@echo off
chcp 65001 >nul
title Mesai ^& Maas 2027 - Canli Test Sunucusu
cd /d "%~dp0"
if exist "build\web\index.html" (
    echo Canli test ekrani tarayicida aciliyor: http://127.0.0.1:8090
    start "" "http://127.0.0.1:8090"
    "C:\Users\Kuzey\dev\jdk-21\bin\jwebserver.exe" -b 127.0.0.1 -p 8090 -d "%~dp0build\web"
) else (
    echo Web derlemesi hazirlaniyor, lutfen bekleyin...
    call "C:\Users\Kuzey\dev\flutter\bin\flutter.bat" build web --release
    start "" "http://127.0.0.1:8090"
    "C:\Users\Kuzey\dev\jdk-21\bin\jwebserver.exe" -b 127.0.0.1 -p 8090 -d "%~dp0build\web"
)
