@echo off
chcp 65001 >nul
echo Caglar Boyunca Kurakliklar - Online 2 Oyuncu (Host + Client) pencereleri aciliyor...
echo 1. Pencerede 'Online Cok Oyunculu -> Yeni Oda Kur' tiklayin.
echo 2. Pencerede 'Online Cok Oyunculu -> IP Adresiyle Odaya Katil (127.0.0.1)' tiklayin.
start "" "C:\Users\HARUN BERNA MUTLU\Desktop\Godot_v4.7.2-stable_win64.exe" --path "%~dp0" --resolution 1100x680 --position 30,40
timeout /t 2 /nobreak >nul
start "" "C:\Users\HARUN BERNA MUTLU\Desktop\Godot_v4.7.2-stable_win64.exe" --path "%~dp0" --resolution 1100x680 --position 360,120
