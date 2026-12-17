@echo off & setlocal enabledelayedexpansion

:INIT
call :SETESC
call :SETTOKEN
set "FF_FLAGS=-v info -hide_banner -stats -err_detect ignore_err -fflags +genpts+igndts"
set "INPUT_GLOBS=*.mkv"

if '%1'=='-h' goto USAGE
if '%1'=='' goto USAGE

call :VALIDATE-PARAMS %*
if "!PARAM_ERR!"=="1" goto :END

call :SETPROFILE %1
call :MAIN
goto :END

:SETPROFILE
set "MODE=" & set "OUT_EXT=.mkv"
if /i "%1"=="mkv"  (set "MODE=MKV"  & set "OUT_EXT=.mkv"  & set "INPUT_GLOBS=*.avi *.mov *.mp4 *.webm")
if /i "%1"=="mp4"  (set "MODE=MP4"  & set "OUT_EXT=.mp4"  & set "INPUT_GLOBS=*.mkv")
if /i "%1"=="webm" (set "MODE=WEBM" & set "OUT_EXT=.webm" & set "INPUT_GLOBS=*.mkv *.mp4")
exit /b

:MAIN
call :ENSURE_DIR "_Converted"
if exist "_Converted\*.part.*" del /Q "_Converted\*.part.*" >nul 2>&1
for %%I in (!INPUT_GLOBS!) do if exist "%%I" if not exist "_Converted\%%~nI!OUT_EXT!" (
    echo %ESC%[101;93m %%I %ESC%[0m
    if /i "!MODE!"=="MKV" call :RUN_MKV "%%I"
    if /i "!MODE!"=="MP4" call :RUN_MP4 "%%I"
    if /i "!MODE!"=="WEBM" call :RUN_WEBM "%%I"
)
exit /b

:RUN_MKV
set "SRC=%~1"
set "BASE=%~n1"
set "NAME=%~nx1"
mediainfo --Inform="General;%%Duration/String2%% - %%FileSize/String4%%" "!SRC!"
mkvmerge -o "_Converted\!BASE!.part.mkv" "!SRC!"
set "RC=!ERRORLEVEL!"
if not "!RC!"=="0" if not "!RC!"=="1" (
    if exist "_Converted\!BASE!.part.mkv" del /Q "_Converted\!BASE!.part.mkv" >nul 2>&1
    echo %ESC%[91mWARNING: Conversion failed or cancelled. Source not moved.%ESC%[0m
    exit /b
)
if not exist "_Converted\!BASE!.part.mkv" (
    echo %ESC%[91mWARNING: No output file.%ESC%[0m
    exit /b
)
move /Y "_Converted\!BASE!.part.mkv" "_Converted\!BASE!.mkv" >nul
if not exist "_Converted\!BASE!.mkv" echo %ESC%[91mWARNING: Rename failed.%ESC%[0m
exit /b

:RUN_MP4
set "SRC=%~1"
set "BASE=%~n1"
set "NAME=%~nx1"
call :COUNT_STREAMS "!SRC!"
set "SRC_STREAMS=!STREAM_COUNT!"
mediainfo --Inform="General;%%Duration/String2%% - %%FileSize/String4%%" "!SRC!"
ffmpeg %FF_FLAGS% -hwaccel auto -i "!SRC!" -map 0:v:0? -map 0:a:0? -c copy "_Converted\!BASE!.part.mp4"
set "RC=!ERRORLEVEL!"
if not "!RC!"=="0" (
    if exist "_Converted\!BASE!.part.mp4" del /Q "_Converted\!BASE!.part.mp4" >nul 2>&1
    echo %ESC%[91mWARNING: Conversion failed or cancelled. Source not moved.%ESC%[0m
    exit /b
)
if not exist "_Converted\!BASE!.part.mp4" (
    echo %ESC%[91mWARNING: No output file.%ESC%[0m
    exit /b
)
call :COUNT_STREAMS "_Converted\!BASE!.part.mp4"
set "OUT_STREAMS=!STREAM_COUNT!"
if !OUT_STREAMS! LSS !SRC_STREAMS! (
    set /a "DROPPED=!SRC_STREAMS!-!OUT_STREAMS!"
    echo %ESC%[93mWARNING: !DROPPED! source streams not copied ^(only first video and first audio^).%ESC%[0m
)
move /Y "_Converted\!BASE!.part.mp4" "_Converted\!BASE!.mp4" >nul
if not exist "_Converted\!BASE!.mp4" echo %ESC%[91mWARNING: Rename failed.%ESC%[0m
exit /b

:RUN_WEBM
set "SRC=%~1"
set "BASE=%~n1"
set "NAME=%~nx1"
call :COUNT_STREAMS "!SRC!"
set "SRC_STREAMS=!STREAM_COUNT!"
mediainfo --Inform="General;%%Duration/String2%% - %%FileSize/String4%%" "!SRC!"
ffmpeg %FF_FLAGS% -hwaccel auto -i "!SRC!" -c:v libvpx-vp9 -crf 32 -b:v 0 -deadline realtime -cpu-used 8 -row-mt 1 -tile-columns 4 -tile-rows 2 -threads 16 -c:a libopus -b:a 160k -vbr on "_Converted\!BASE!.part.webm"
set "RC=!ERRORLEVEL!"
if not "!RC!"=="0" (
    if exist "_Converted\!BASE!.part.webm" del /Q "_Converted\!BASE!.part.webm" >nul 2>&1
    echo %ESC%[91mWARNING: Conversion failed or cancelled. Source not moved.%ESC%[0m
    exit /b
)
if not exist "_Converted\!BASE!.part.webm" (
    echo %ESC%[91mWARNING: No output file.%ESC%[0m
    exit /b
)
call :COUNT_STREAMS "_Converted\!BASE!.part.webm"
set "OUT_STREAMS=!STREAM_COUNT!"
if !OUT_STREAMS! LSS !SRC_STREAMS! (
    set /a "DROPPED=!SRC_STREAMS!-!OUT_STREAMS!"
    echo %ESC%[93mWARNING: !DROPPED! source streams not copied ^(ffmpeg default mapping^).%ESC%[0m
)
move /Y "_Converted\!BASE!.part.webm" "_Converted\!BASE!.webm" >nul
if not exist "_Converted\!BASE!.webm" echo %ESC%[91mWARNING: Rename failed.%ESC%[0m
exit /b

:COUNT_STREAMS
set "STREAM_COUNT=0"
for /f "usebackq delims=" %%C in (`ffprobe -hide_banner -v error -show_entries stream^=index -of csv^=p^=0 "%~1" 2^>nul`) do set /a "STREAM_COUNT+=1"
exit /b

:VALIDATE-PARAMS
set "PARAM_ERR=0"
call :VALIDATE_ONE "%1" TOK_PROFILE profile 1
if not "%~2"=="" (
    echo %ESC%[91mERROR: profile '%~1' takes no second parameter.%ESC%[0m
    set "PARAM_ERR=1"
)
exit /b

:VALIDATE_ONE
if "%~1"=="" exit /b
set "VALID=0"
for %%A in (!%2!) do if /i "%~1"=="%%A" set "VALID=1"
if "!VALID!"=="0" (
    set "ERR_MSG=Invalid %3 '%~1' at position %4. Valid values: [!%2: =|!]"
    set "PARAM_ERR=1"
    echo %ESC%[91mERROR: !ERR_MSG!%ESC%[0m
)
exit /b

:PRINT_TOK
setlocal EnableDelayedExpansion
set "LABEL=%~1"
set "INFO=%~2"
set "TOKVAR=%~3"
set LABEL_PAD=10
set INFO_PAD=12
set PAD=22
set "SPACES=                              "
set "L=%LABEL%%SPACES%"
set "L=!L:~0,%LABEL_PAD%!"
set "I=%INFO%%SPACES%"
set "I=!I:~0,%INFO_PAD%!"
set "LEFT=!L!!I!"
set /a PAD1=%PAD%-1
set "INDENT=!SPACES:~0,%PAD1%!"
set "LINE=!LEFT!["
set FIRST=1
set WRAP=115
for %%T in (!%TOKVAR%!) do (
    if "!FIRST!"=="1" (
        set FIRST=0
        set "LINE=!LINE!%%T"
    ) else (
        set "TEST=!LINE!|%%T"
        if not "!TEST:~0,%WRAP%!"=="!TEST!" (
            echo !LINE!]
            set "LINE=!INDENT! [%%T"
        ) else (
            set "LINE=!LINE!|%%T"
        )
    )
)
echo !LINE!]
endlocal & exit /b

:USAGE
setlocal EnableDelayedExpansion
cls
if defined CALLER_NAME (
    set "COMMAND=%CALLER_NAME%"
) else (
    set "COMMAND=%~n0"
)
echo Usage: %COMMAND% ^<profile^>
echo.
call :PRINT_TOK "profile" "(required)" TOK_PROFILE
echo.
echo Example: %COMMAND% mkv
echo Example: %COMMAND% mp4
echo Example: %COMMAND% webm
echo.
endlocal
goto :END

:SETESC
for /f "usebackq delims=" %%A in (`echo prompt $E^| cmd`) do set "ESC=%%A"
set "UL=%ESC%[4m"
set "NO=%ESC%[24m"
exit /b

:SETTOKEN
set "TOK_PROFILE=mkv mp4 webm"
exit /b

:ENSURE_DIR
if not exist "%~1" md "%~1"
exit /b

:END
exit /b 0
