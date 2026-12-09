@echo off & cls & setlocal

:INIT
set "MOVE_FILME=@MOVE_FILME@"
set "MOVE_SERIEN=@MOVE_SERIEN@"
if "%MOVE_FILME:~0,1%"=="@" (echo ERROR: MOVE_FILME wurde beim Deployment nicht ersetzt. & exit /b 1)
if "%MOVE_SERIEN:~0,1%"=="@" (echo ERROR: MOVE_SERIEN wurde beim Deployment nicht ersetzt. & exit /b 1)
set "Filme=%MOVE_FILME%"
set "Serien=%MOVE_SERIEN%"
if not "%Filme:~-1%"=="\" set "Filme=%Filme%\"
if not "%Serien:~-1%"=="\" set "Serien=%Serien%\"

:MAIN
for %%I in (HQ LQ) do if exist "%%I" (
	pushd "%%I"

	for %%F in (*.mkv *.mp4) do (
		for %%E in (mkv mp4) do (
			if exist "_Converted\%%~nF.%%E" (
				echo %%~nF.%%E | findstr /i /r /c:"S[0-9][0-9]" /c:"S[0-9]E[0-9]" >nul
				if errorlevel 1 (
					move "_Converted\%%~nF.%%E" "%Filme%"
				) else (
					move "_Converted\%%~nF.%%E" "%Serien%"
				)
				del /Q "%%F" 2>NUL
			)
		)
	)

	popd
)

for %%F in (*.mkv *.mp4) do (
	for %%E in (mkv mp4) do (
		if exist "_Converted\%%~nF.%%E" (
			echo %%~nF.%%E | findstr /i /r /c:"S[0-9][0-9]" /c:"S[0-9]E[0-9]" >nul
			if errorlevel 1 (
				move "_Converted\%%~nF.%%E" "%Filme%"
			) else (
				move "_Converted\%%~nF.%%E" "%Serien%"
			)
			del /Q "%%F" 2>NUL
		)
	)
)

if exist "_Converted" (
	pushd "_Converted"

	for %%F in (*.mkv *.mp4) do (
		echo %%F | findstr /i /r /c:"S[0-9][0-9]" /c:"S[0-9]E[0-9]" >nul
		if errorlevel 1 (
			move "%%F" "%Filme%"
		) else (
			move "%%F" "%Serien%"
		)
	)

	popd
)

:END
endlocal
exit /b 0
