@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

REM ==================================================
REM Тема: Диагностика клиентского компьютера (с аудитом ПО)
REM Выполнил: Нацаев Сергей
REM Дата: 2026
REM ==================================================

set "REPORT=%~dp0pc_report.txt"
set "TMPAPPS=%~dp0apps_temp.txt"
set "CLEANAPPS=%~dp0apps_clean.txt"

if exist "%REPORT%" del "%REPORT%"
if exist "%TMPAPPS%" del "%TMPAPPS%"
if exist "%CLEANAPPS%" del "%CLEANAPPS%"

call :log "=================================================="
call :log "          ДИАГНОСТИКА КОМПЬЮТЕРА"
call :log "=================================================="
call :log ""
call :log "Дата формирования отчета: %DATE% %TIME%"
call :log ""

REM --- Сбор данных об ОС ---
call :log "--- Операционная система ---"
set "os_name="
set "os_ver="
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Caption"`) do set "os_name=%%A"
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Version"`) do set "os_ver=%%A"

if not defined os_name (
    call :log "Не удалось получить данные об ОС."
) else (
    call :log "Название: %os_name%"
    call :log "Версия: %os_ver%"
)
call :log ""

REM --- Сбор данных о процессоре ---
call :log "--- Процессор ---"
set "cpu_name="
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "(Get-CimInstance Win32_Processor).Name"`) do set "cpu_name=%%A"

if not defined cpu_name (
    call :log "Не удалось получить данные о процессоре."
) else (
    call :log "Процессор: %cpu_name%"
)
call :log ""

REM --- Сбор данных о памяти ---
call :log "--- Оперативная память ---"
set "total_ram="
set "free_ram="
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).TotalVisibleMemorySize/1MB)"`) do set "total_ram=%%A"
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1MB)"`) do set "free_ram=%%A"

if not defined total_ram (
    call :log "Не удалось получить данные об оперативной памяти."
) else (
    call :log "Всего памяти: %total_ram% ГБ"
    call :log "Свободно памяти: %free_ram% ГБ"
)
call :log ""

REM --- Сбор данных о диске (Исправленный блок) ---
call :log "--- Диск C ---"
set "total_disk="
set "free_disk="

powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_LogicalDisk -Filter 'DeviceID=''C:''').Size/1GB)" > "%~dp0disk_size.tmp"
powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_LogicalDisk -Filter 'DeviceID=''C:''').FreeSpace/1GB)" > "%~dp0disk_free.tmp"

set /p total_disk=<"%~dp0disk_size.tmp"
set /p free_disk=<"%~dp0disk_free.tmp"

del "%~dp0disk_size.tmp"
del "%~dp0disk_free.tmp"

if not defined total_disk (
    call :log "Не удалось получить данные о диске C."
) else (
    call :log "Всего на диске: %total_disk% ГБ"
    call :log "Свободно на диске: %free_disk% ГБ"
)
call :log ""

REM --- Сбор списка программ ---
call :log "--- Установленные программы ---"
echo [*] Опрос реестра: список установленных программ...
powershell -NoProfile -Command "Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -is [string] -and $_.DisplayName.Trim() -ne '' } | Select-Object -ExpandProperty DisplayName | Sort-Object -Unique" > "%TMPAPPS%"

REM --- Формирование чистого списка для анализа ---
if exist "%TMPAPPS%" (
    for /f "usebackq delims=" %%A in ("%TMPAPPS%") do (
        echo %%A>>"%CLEANAPPS%"
    )
) else (
    call :log "Не удалось получить список программ."
)

REM ==================================================
REM АНАЛИЗ: БАЗОВОЕ ПО (БЕЛЫЙ СПИСОК)
REM ==================================================
call :log ""
call :log "=================================================="
call :log "  РЕКОМЕНДАЦИИ: БАЗОВОЕ ОФИСНОЕ ПО"
call :log "=================================================="

REM 1. Офисный пакет
set "found_office="
findstr /i /c:"Office" "%CLEANAPPS%" >nul && set "found_office=Office"
findstr /i /c:"LibreOffice" "%CLEANAPPS%" >nul && set "found_office=LibreOffice"
if not defined found_office (
    call :log "Не обнаружен офисный пакет. Рекомендуется установить Microsoft Office или LibreOffice."
) else (
    call :log "Офисный пакет: найден (%found_office%). Требование выполнено."
)

REM 2. Браузер
set "found_browser="
findstr /i /c:"Chrome" "%CLEANAPPS%" >nul && set "found_browser=Chrome"
findstr /i /c:"Firefox" "%CLEANAPPS%" >nul && set "found_browser=Firefox"
findstr /i /c:"Edge" "%CLEANAPPS%" >nul && set "found_browser=Microsoft Edge (системный компонент)"
if not defined found_browser (
    call :log "Не обнаружен браузер. Рекомендуется установить Google Chrome или Яндекс.Браузер."
) else (
    call :log "Браузер: найден (%found_browser%)."
)

REM 3. PDF
set "found_pdf="
findstr /i /c:"Acrobat" "%CLEANAPPS%" >nul && set "found_pdf=Adobe Acrobat"
findstr /i /c:"Foxit" "%CLEANAPPS%" >nul && set "found_pdf=Foxit Reader"
if not defined found_pdf (
    call :log "Не обнаружена программа для чтения PDF. Рекомендуется установить Adobe Acrobat или Foxit Reader."
) else (
    call :log "Чтение PDF: найдено (%found_pdf%). Требование выполнено."
)

REM 4. Архиватор
set "found_arch="
findstr /i /c:"7-Zip" "%CLEANAPPS%" >nul && set "found_arch=7-Zip"
findstr /i /c:"WinRAR" "%CLEANAPPS%" >nul && set "found_arch=WinRAR"
if not defined found_arch (
    call :log "Не обнаружен архиватор. Рекомендуется установить 7-Zip или WinRAR."
) else (
    call :log "Архиватор: найден (%found_arch%). Требование выполнено."
)

REM 5. Антивирус
set "found_av="
findstr /i /c:"Defender" "%CLEANAPPS%" >nul && set "found_av=Windows Defender"
findstr /i /c:"Kaspersky" "%CLEANAPPS%" >nul && set "found_av=Kaspersky"
findstr /i /c:"ESET" "%CLEANAPPS%" >nul && set "found_av=ESET"
if not defined found_av (
    call :log "Не обнаружен антивирус. Рекомендуется установить антивирусное ПО."
) else (
    call :log "Антивирус: найден (%found_av%). Требование выполнено."
)

REM ==================================================
REM АНАЛИЗ: ИЗЛИШНЕЕ ПО (ЧЕРНЫЙ СПИСОК)
REM ==================================================
call :log ""
call :log "=================================================="
call :log "  РЕКОМЕНДАЦИИ: ИЗЛИШНЕЕ ПО (ПРОВЕРИТЬ)"
call :log "=================================================="

REM 1. Игры (Заменено на прямые проверки)
call :log "--- Игровое ПО и платформы ---"
set "found_games="
findstr /i /c:"Steam" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Steam" & set "found_games=1")
findstr /i /c:"Epic Games" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Epic Games" & set "found_games=1")
findstr /i /c:"GOG" "%CLEANAPPS%" >nul && (call :log "  - Найдено: GOG" & set "found_games=1")
findstr /i /c:"Origin" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Origin" & set "found_games=1")
findstr /i /c:"Ubisoft" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Ubisoft" & set "found_games=1")
findstr /i /c:"Battle.net" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Battle.net" & set "found_games=1")
findstr /i /c:"Riot" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Riot" & set "found_games=1")
findstr /i /c:"game" "%CLEANAPPS%" >nul && (call :log "  - Найдено: game" & set "found_games=1")
findstr /i /c:"gaming" "%CLEANAPPS%" >nul && (call :log "  - Найдено: gaming" & set "found_games=1")
if not defined found_games call :log "  Программ этой группы не обнаружено."

REM 2. Торренты
call :log "--- Торрент-клиенты и файлообменники ---"
set "found_torrent="
findstr /i /c:"torrent" "%CLEANAPPS%" >nul && (call :log "  - Найдено: torrent" & set "found_torrent=1")
findstr /i /c:"uTorrent" "%CLEANAPPS%" >nul && (call :log "  - Найдено: uTorrent" & set "found_torrent=1")
findstr /i /c:"BitTorrent" "%CLEANAPPS%" >nul && (call :log "  - Найдено: BitTorrent" & set "found_torrent=1")
findstr /i /c:"qBittorrent" "%CLEANAPPS%" >nul && (call :log "  - Найдено: qBittorrent" & set "found_torrent=1")
findstr /i /c:"Vuze" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Vuze" & set "found_torrent=1")
if not defined found_torrent call :log "  Программ этой группы не обнаружено."

REM 3. Мессенджеры
call :log "--- Мессенджеры и личное общение ---"
set "found_msg="
findstr /i /c:"Discord" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Discord (проверьте стандарт)" & set "found_msg=1")
findstr /i /c:"Telegram" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Telegram (проверьте стандарт)" & set "found_msg=1")
findstr /i /c:"WhatsApp" "%CLEANAPPS%" >nul && (call :log "  - Найдено: WhatsApp (проверьте стандарт)" & set "found_msg=1")
findstr /i /c:"Viber" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Viber (проверьте стандарт)" & set "found_msg=1")
findstr /i /c:"Skype" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Skype (проверьте стандарт)" & set "found_msg=1")
if not defined found_msg call :log "  Программ этой группы не обнаружено."

REM 4. Развлечения (Заменено на прямые проверки)
call :log "--- Развлечения и оформление ---"
set "found_ent="
findstr /i /c:"Wallpaper Engine" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Wallpaper Engine" & set "found_ent=1")
findstr /i /c:"OBS" "%CLEANAPPS%" >nul && (call :log "  - Найдено: OBS" & set "found_ent=1")
findstr /i /c:"Soundpad" "%CLEANAPPS%" >nul && (call :log "  - Найдено: Soundpad" & set "found_ent=1")
if not defined found_ent call :log "  Программ этой группы не обнаружено."

call :log ""
call :log "ВНИМАНИЕ: Вывод скрипта является рекомендацией к проверке, а не указанием к удалению."
call :log "Часть программ может быть установлена по согласованию с руководством."
call :log "Решение принимает человек."

REM ==================================================
REM ЗАВЕРШЕНИЕ РАБОТЫ
REM ==================================================
call :log ""
call :log "=================================================="
call :log "Отчёт сохранён в файл pc_report.txt!"
call :log "=================================================="

REM Удаление временных файлов
if exist "%TMPAPPS%" del "%TMPAPPS%"
if exist "%CLEANAPPS%" del "%CLEANAPPS%"

echo.
pause
exit /b

REM ==================================================
REM ПОДПРОГРАММА ВЫВОДА (Пишет в консоль и в файл)
REM ==================================================
:log
echo(%~1
echo(%~1>>"%REPORT%"
exit /b