@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo FAXの仕分けを開始します。この黒い画面は閉じずに置いておいてください。
py fax_sorter.py
pause
