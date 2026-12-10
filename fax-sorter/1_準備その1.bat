@echo off
chcp 65001 >nul
echo === FAX仕分けツール 初回準備 ===
echo Pythonを入れます。「このアプリがデバイスに変更を加える」と出たら「はい」を押してください。
winget install -e --id Python.Python.3.12 --accept-package-agreements --accept-source-agreements
echo.
echo 一度この画面を閉じて、次に「2_準備その2.bat」をダブルクリックしてください。
pause
