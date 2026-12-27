@echo off
chcp 65001 >nul
title Mesai ^& Maas 2027 - Canli Test Sunucusu
cd /d "%~dp0"
if exist "build\web\index.html" (
    echo Canli test ekrani tarayicida aciliyor: http://localhost:8090
    start "" "http://localhost:8090"
    python -m http.server 8090 --directory "build\web"
) else (
    echo Web derlemesi hazirlaniyor, lutfen bekleyin...
    call "C:\Users\Kuzey\dev\flutter\bin\flutter.bat" run -d chrome
)
