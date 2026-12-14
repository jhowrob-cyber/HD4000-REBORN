@echo off
setlocal
cd /d "%~dp0"
set "SESSION=CHEFIM-ETL-%RANDOM%-%RANDOM%"
set "LOG=etl-diagnostico.log"
if not exist ETW-SelfTest.exe (
 echo Execute TESTAR-ETW-INDEPENDENTE.bat primeiro para compilar o teste.
 pause
 exit /b 1
)
if exist chefim-test.etl del /q chefim-test.etl
if exist chefim-etl-summary.txt del /q chefim-etl-summary.txt
if exist chefim-etl.csv del /q chefim-etl.csv
logman start "%SESSION%" -p "{ca11c036-0102-4a2d-a6ad-f03cfed5d3c9}" 0xffffffffffffffff 5 -o "%CD%\chefim-test.etl" -ets > "%LOG%" 2>&1
if errorlevel 1 (type "%LOG%" & pause & exit /b 1)
ETW-SelfTest.exe >> "%LOG%" 2>&1
logman stop "%SESSION%" -ets >> "%LOG%" 2>&1
tracerpt "%CD%\chefim-test.etl" -o "%CD%\chefim-etl.csv" -of CSV -summary "%CD%\chefim-etl-summary.txt" -y >> "%LOG%" 2>&1
if exist chefim-etl-summary.txt type chefim-etl-summary.txt >> "%LOG%"
type "%LOG%"
echo Envie etl-diagnostico.log e chefim-etl-summary.txt, se existir.
pause
