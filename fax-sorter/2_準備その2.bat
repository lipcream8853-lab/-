@echo off
chcp 65001 >nul
echo === 部品をインストール ===
py -m pip install pypdf pypdfium2
echo.
echo 完了です。次は「3_起動.bat」をダブルクリックしてください。
pause
