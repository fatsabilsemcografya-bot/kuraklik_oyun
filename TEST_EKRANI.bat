@echo off
chcp 65001 >nul
echo Caglar Boyunca Kurakliklar - Test Ekrani aciliyor...
start "" "C:\Users\HARUN BERNA MUTLU\Desktop\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." res://scenes/TestEkrani.tscn
