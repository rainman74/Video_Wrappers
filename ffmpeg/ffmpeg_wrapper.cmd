@echo off & setlocal enabledelayedexpansion

:INIT
call :SETESC
call :SETTOKEN
set "FF_FLAGS=-v info -hide_banner -stats -err_detect ignore_err -fflags +genpts+igndts"

if '%1'=='-h' goto USAGE
if '%1'=='' goto USAGE

set "EDIT_TAGS=1"
set "DEBUG=0"
if "%DEBUG%"=="1" (set "DBG=call :DEBUG") else (set "DBG=call :NOP")
set "WRAPPER_ARGS=%*"

set "SEEK_ARG=%~9"
if /i "!SEEK_ARG!"=="seek" (
    call :GET_ARG10 %*
    set "SEEK_ARG=seek=!ARG10!"
)

call :VALIDATE-PARAMS %*
if "!PARAM_ERR!"=="1" goto :END
set "AUDIO_TOKEN=%~2"

call :SETENCODER %1 %2 %3 %4 %5 %6 %7 %8
call :SETAUDIO   %1 %2 %3 %4 %5 %6 %7 %8
call :SETCROP    %1 %2 %3 %4 %5 %6 %7 %8
call :SETFILTER  %1 %2 %3 %4 %5 %6 %7 %8
call :SETMODE    %1 %2 %3 %4 %5 %6 %7 %8
call :SETDECODER %1 %2 %3 %4 %5 %6 %7 %8
call :SETCHKENC  %1 %2 %3 %4 %5 %6 %7 %8

set "DECODER_PARAM="
if defined DECODER set "DECODER_PARAM=!DECODER!"

set "REQ_Q=%3"
set "CROP_PARAM=%4"
if "!REQ_Q!"=="" set "REQ_Q=def"

set "SEEK_PARAM="
if /i "!SEEK_ARG:~0,5!"=="seek=" set "SEEK_PARAM=-ss !SEEK_ARG:~5!"

call :MAIN
goto :END

:SETQUALITY-HEVC
set "AUTO_Q_FALLBACK=0"
set "ACTUAL_Q=!REQ_Q!"
if /i "!REQ_Q!"=="auto" (
    set "ACTUAL_Q=none"
    echo "!FILENAME!" | findstr /c:"(19" >nul && set "ACTUAL_Q=hq"
    echo "!FILENAME!" | findstr /c:"(20" >nul && set "ACTUAL_Q=def"
    if "!ACTUAL_Q!"=="none" (set "ACTUAL_Q=def" & set "AUTO_Q_FALLBACK=1")
)
set "PRESET=-preset:v p7"
set "TUNING=-tune:v hq"
set "B_REF=-bf:v 3 -refs:v 4 -b_ref_mode:v middle"
if /i "!ACTUAL_Q!"=="uhq"       (set "QUALITY=22" & set "TUNING=-tune:v hq" & set "B_REF=-bf:v 4 -refs:v 4 -b_ref_mode:v middle")
if /i "!ACTUAL_Q!"=="hq"        (set "QUALITY=24")
if /i "!ACTUAL_Q!"=="def"       (set "QUALITY=26")
if /i "!ACTUAL_Q!"=="lq"        (set "QUALITY=28")
if /i "!ACTUAL_Q!"=="ulq"       (set "QUALITY=30" & set "TUNING=-tune:v ll" & set "PRESET=-preset p1" & set "B_REF=-bf:v 3 -refs:v 4 -b_ref_mode:v disabled")
exit /b

:SETQUALITY-H264
set "AUTO_Q_FALLBACK=0"
set "ACTUAL_Q=!REQ_Q!"
if /i "!REQ_Q!"=="auto" (
    set "ACTUAL_Q=none"
    echo "!FILENAME!" | findstr /c:"(19" >nul && set "ACTUAL_Q=hq"
    echo "!FILENAME!" | findstr /c:"(20" >nul && set "ACTUAL_Q=def"
    if "!ACTUAL_Q!"=="none" (set "ACTUAL_Q=def" & set "AUTO_Q_FALLBACK=1")
)
set "PRESET=-preset:v p7"
set "TUNING=-tune:v hq"
set "B_REF=-bf:v 3 -refs:v 4"
if /i "!ACTUAL_Q!"=="uhq"       (set "QUALITY=20" & set "TUNING=-tune:v hq" & set "B_REF=-bf:v 4 -refs:v 4")
if /i "!ACTUAL_Q!"=="hq"        (set "QUALITY=22")
if /i "!ACTUAL_Q!"=="def"       (set "QUALITY=24")
if /i "!ACTUAL_Q!"=="lq"        (set "QUALITY=26")
if /i "!ACTUAL_Q!"=="ulq"       (set "QUALITY=28" & set "TUNING=-tune:v ll" & set "PRESET=-preset p1" & set "B_REF=-bf:v 3 -refs:v 4")
exit /b

:SETENCODER
set "ENCODER=hevc_nvenc" & set "PROFILE=main"
if /i "%1"=="def"              (set "ENCODER=hevc_nvenc" & set "PROFILE=main")
if /i "%1"=="hevc"             (set "ENCODER=hevc_nvenc" & set "PROFILE=main")
if /i "%1"=="he10"             (set "ENCODER=hevc_nvenc" & set "PROFILE=main10")
if /i "%1"=="h264"             (set "ENCODER=h264_nvenc" & set "PROFILE=high")
if /i "%1"=="av1"              (set "ENCODER=av1_nvenc"  & set "PROFILE=main")
if /i "%1"=="av10"             (set "ENCODER=av1_nvenc"  & set "PROFILE=main")
exit /b

:SETAUDIO
set "AUDIO=AUTO_LOGIC"
set "AUDIO_MODE=ac3"
if /i "%2"=="copy" set "AUDIO_MODE=copy"
if /i "%2"=="copy1" set "AUDIO_MODE=copy"
if /i "%2"=="copy2" set "AUDIO_MODE=copy"
if /i "%2"=="copy12" set "AUDIO_MODE=copy"
if /i "%2"=="copy23" set "AUDIO_MODE=copy"
if /i "%2"=="ac3" set "AUDIO_MODE=ac3"
if /i "%2"=="aac" set "AUDIO_MODE=aac"
if /i "%2"=="aacs" set "AUDIO_MODE=aacs"
if /i "%2"=="eac3" set "AUDIO_MODE=eac3"
if /i "%2"=="copy"             (set "AUDIO=-c:a copy")
if /i "%2"=="copy1"            (set "AUDIO=-map 0:a:0 -c:a copy")
if /i "%2"=="copy2"            (set "AUDIO=-map 0:a:1 -c:a copy")
if /i "%2"=="copy12"           (set "AUDIO=-map 0:a:0 -c:a:0 copy -map 0:a:1 -c:a:1 copy")
if /i "%2"=="copy23"           (set "AUDIO=-map 0:a:1 -c:a:0 copy -map 0:a:2 -c:a:1 copy")
if /i "%2"=="ac3"              (set "AUDIO=AUTO_LOGIC")
if /i "%2"=="aac"              (set "AUDIO=AUTO_LOGIC")
if /i "%2"=="aacs"             (set "AUDIO=AUTO_LOGIC")
if /i "%2"=="eac3"             (set "AUDIO=AUTO_LOGIC")
exit /b

:SETCROP
set "CROP_VAL=" & set "CROP_MODE="
if /i "%4"=="auto"             (
    set "CROP_MODE=AUTO"
    exit /b
)
if /i "%4"=="none"             (
    set "CROP_VAL="
    exit /b
)
if /i "%4"=="43"               (set "CROP_VAL=zscale=w=720:h=540:filter=spline36")
if /i "%4"=="169"              (set "CROP_VAL=zscale=w=960:h=540:filter=spline36")
if /i "%4"=="696"              (set "CROP_VAL=crop=1920:696:0:192")
if /i "%4"=="752"              (set "CROP_VAL=crop=1920:752:0:164")
if /i "%4"=="768"              (set "CROP_VAL=crop=1920:768:0:156")
if /i "%4"=="800"              (set "CROP_VAL=crop=1920:800:0:140")
if /i "%4"=="804"              (set "CROP_VAL=crop=1920:804:0:138")
if /i "%4"=="808"              (set "CROP_VAL=crop=1920:808:0:136")
if /i "%4"=="812"              (set "CROP_VAL=crop=1920:812:0:134")
if /i "%4"=="816"              (set "CROP_VAL=crop=1920:816:0:132")
if /i "%4"=="872"              (set "CROP_VAL=crop=1920:872:0:104")
if /i "%4"=="920"              (set "CROP_VAL=crop=1920:920:0:80")
if /i "%4"=="960"              (set "CROP_VAL=crop=1920:960:0:60")
if /i "%4"=="1012"             (set "CROP_VAL=crop=1920:1012:0:34")
if /i "%4"=="1024"             (set "CROP_VAL=crop=1920:1024:0:28")
if /i "%4"=="1036"             (set "CROP_VAL=crop=1920:1036:0:22")
if /i "%4"=="1040"             (set "CROP_VAL=crop=1920:1040:0:20")
if /i "%4"=="720"              (set "CROP_VAL=zscale=w=1280:h=-1:filter=spline36")
if /i "%4"=="720p"             (set "CROP_VAL=zscale=w=-2:h=720:filter=spline36")
if /i "%4"=="720f"             (set "CROP_VAL=zscale=w=1280:h=720:filter=spline36")
if /i "%4"=="1080"             (set "CROP_VAL=zscale=w=1920:h=-1:filter=spline36")
if /i "%4"=="1080p"            (set "CROP_VAL=zscale=w=-2:h=1080:filter=spline36")
if /i "%4"=="1080f"            (set "CROP_VAL=zscale=w=1920:h=1080:filter=spline36")
if /i "%4"=="2160"             (set "CROP_VAL=zscale=w=3840:h=-1:filter=spline36")
if /i "%4"=="2160p"            (set "CROP_VAL=zscale=w=-2:h=2160:filter=spline36")
if /i "%4"=="2160f"            (set "CROP_VAL=zscale=w=3840:h=2160:filter=spline36")
if /i "%4"=="1440"             (set "CROP_VAL=crop=1440:1080:240:0")
if /i "%4"=="1440f"            (set "CROP_VAL=zscale=w=1440:h=1080:filter=spline36")
if /i "%4"=="1348"             (set "CROP_VAL=crop=1348:1080:286:0")
if /i "%4"=="1408"             (set "CROP_VAL=crop=1408:1080:256:0")
if /i "%4"=="1420"             (set "CROP_VAL=crop=1420:1080:250:0")
if /i "%4"=="1480"             (set "CROP_VAL=crop=1480:1080:220:0")
if /i "%4"=="1500"             (set "CROP_VAL=crop=1500:1080:210:0")
if /i "%4"=="1620"             (set "CROP_VAL=crop=1620:1080:150:0")
if /i "%4"=="1764"             (set "CROP_VAL=crop=1764:1080:78:0")
if /i "%4"=="1772"             (set "CROP_VAL=crop=1772:1080:74:0")
if /i "%4"=="1780"             (set "CROP_VAL=crop=1780:1080:70:0")
if /i "%4"=="1788"             (set "CROP_VAL=crop=1788:1080:66:0")
if /i "%4"=="1792"             (set "CROP_VAL=crop=1792:1080:64:0")
if /i "%4"=="1800"             (set "CROP_VAL=crop=1800:1080:60:0")
if /i "%4"=="h464"             (set "CROP_VAL=crop=1280:464:0:128")
if /i "%4"=="h536"             (set "CROP_VAL=crop=1280:536:0:92")
if /i "%4"=="h540"             (set "CROP_VAL=crop=1280:540:0:90")
if /i "%4"=="h544"             (set "CROP_VAL=crop=1280:544:0:88")
if /i "%4"=="h580"             (set "CROP_VAL=crop=1280:580:0:70")
if /i "%4"=="h640"             (set "CROP_VAL=crop=1280:640:0:40")
if /i "%4"=="h692"             (set "CROP_VAL=crop=1280:692:0:14")
if /i "%4"=="h960"             (set "CROP_VAL=crop=960:720:160:0")
if /i "%4"=="h988"             (set "CROP_VAL=crop=988:720:146:0")
if /i "%4"=="h1080"            (set "CROP_VAL=crop=1080:720:100:0")
if /i "%4"=="h1196"            (set "CROP_VAL=crop=1196:720:42:0")
if /i "%4"=="c1"               (set "CROP_VAL=")
if /i "%4"=="c2"               (set "CROP_VAL=")
if /i "%4"=="c3"               (set "CROP_VAL=")
if /i "%4"=="c4"               (set "CROP_VAL=")
if /i "%4"=="c5"               (set "CROP_VAL=")
if /i "%4"=="c6"               (set "CROP_VAL=")
exit /b

:SETFILTER
set "FILTER="
set "AF_PARAM="
if /i "%5"=="none"             (set "FILTER=")
if /i "%5"=="text"             (set "FILTER=drawtext=text='Hallo Welt':font='Arial':fontsize=24:fontcolor=white:x=100:y=100")
if /i "%5"=="reverb"           (set "AF_PARAM=-af afftdn=nr=97:nt=0")
if /i "%5"=="bm3d"             (set "FILTER=bm3d=sigma=1")
if /i "%5"=="deblock"          (set "FILTER=hqdn3d=3:3:6:6")
if /i "%5"=="edgelevel"        (set "FILTER=unsharp=5:5:0.5")
if /i "%5"=="smooth"           (set "FILTER=avgblur=sizeX=3:sizeY=3")
if /i "%5"=="smooth31"         (set "FILTER=avgblur=sizeX=31:sizeY=31")
if /i "%5"=="smooth63"         (set "FILTER=avgblur=sizeX=63:sizeY=63")
if /i "%5"=="nlmeans"          (set "FILTER=nlmeans=s=1.5:p=7:r=15")
if /i "%5"=="gauss"            (set "FILTER=gblur=sigma=1")
if /i "%5"=="gauss5"           (set "FILTER=gblur=sigma=5")
if /i "%5"=="median"           (set "FILTER=median=radius=1:radiusV=1:planes=7")
if /i "%5"=="largemedian"      (set "FILTER=median=radius=2:radiusV=2:planes=7")
if /i "%5"=="sharp"            (set "FILTER=cas=strength=0.5")
if /i "%5"=="denoise"          (set "FILTER=atadenoise=0.05:0.05:0.3")
if /i "%5"=="denoisehq"        (set "FILTER=dctdnoiz=s=4.5,atadenoise=0.05:0.05:0.3")
if /i "%5"=="artifact"         (set "FILTER=deblock=filter=weak")
if /i "%5"=="artifacthq"       (set "FILTER=deblock=filter=strong")
if /i "%5"=="superres"         (set "FILTER=scale=2*iw:2*ih:flags=lanczos")
if /i "%5"=="superreshq"       (set "FILTER=scale=2*iw:2*ih:flags=spline")
if /i "%5"=="log"              (set "FILTER=")
if /i "%5"=="ushrp"            (set "FILTER=scale=2*iw:2*ih:flags=lanczos,unsharp=5:5:1.0")
if /i "%5"=="ushrpdenoise"     (set "FILTER=scale=2*iw:2*ih:flags=lanczos,unsharp=5:5:1.0,atadenoise=0.05:0.05:0.3")
if /i "%5"=="ushrpdenoisehq"   (set "FILTER=scale=2*iw:2*ih:flags=lanczos,unsharp=5:5:1.0,dctdnoiz=s=4.5,atadenoise=0.05:0.05:0.3")
if /i "%5"=="ushrpartifact"    (set "FILTER=scale=2*iw:2*ih:flags=lanczos,unsharp=5:5:1.0,deblock=filter=weak")
if /i "%5"=="ushrpartifacthq"  (set "FILTER=scale=2*iw:2*ih:flags=lanczos,unsharp=5:5:1.0,deblock=filter=strong")
if /i "%5"=="f1"               (set "FILTER=")
if /i "%5"=="f2"               (set "FILTER=")
if /i "%5"=="f3"               (set "FILTER=")
if /i "%5"=="f4"               (set "FILTER=")
if /i "%5"=="f5"               (set "FILTER=")
if /i "%5"=="f6"               (set "FILTER=")
exit /b

:SETMODE
set "MODE="
if /i "%6"=="none"             (set "MODE=")
if /i "%6"=="deint"            (set "MODE=bwdif=mode=send_frame:parity=auto:deint=all")
if /i "%6"=="yadif"            (set "MODE=yadif=0:-1:0")
if /i "%6"=="yadifbob"         (set "MODE=yadif=1:-1:0")
if /i "%6"=="ivtc"             (set "MODE=fieldmatch,decimate")
if /i "%6"=="double"           (set "MODE=minterpolate=fps=60")
if /i "%6"=="23fps"            (set "MODE=fps=23.976")
if /i "%6"=="25fps"            (set "MODE=fps=25")
if /i "%6"=="30fps"            (set "MODE=fps=30")
if /i "%6"=="60fps"            (set "MODE=fps=60")
if /i "%6"=="29fps"            (set "MODE=fps=29.97")
if /i "%6"=="59fps"            (set "MODE=fps=59.94")
if /i "%6"=="tweak"            (set "MODE=eq=brightness=0.0:contrast=1.0:gamma=1.0:saturation=1.0:hue=0.0")
if /i "%6"=="brighter"         (set "MODE=eq=brightness=0.03")
if /i "%6"=="darker"           (set "MODE=eq=brightness=-0.03")
if /i "%6"=="lighter"          (set "MODE=eq=brightness=0.03")
if /i "%6"=="vintage"          (set "MODE=curves=vintage")
if /i "%6"=="linear"           (set "MODE=curves=g=0/0.5/1:r=0/0.5/1:b=0/0.5/1")
if /i "%6"=="HDRtoSDR"         (set "MODE=zscale=t=linear:npl=100,format=gbrpf32le,zscale=p=bt709,tonemap=tonemap=bt2390:desat=0,zscale=t=bt709:m=bt709:r=tv,format=yuv420p")
if /i "%6"=="HDRtoSDRR"        (set "MODE=zscale=t=linear:npl=100,format=gbrpf32le,zscale=p=bt709,tonemap=tonemap=reinhard:desat=0,zscale=t=bt709:m=bt709:r=tv,format=yuv420p")
if /i "%6"=="HDRtoSDRM"        (set "MODE=zscale=t=linear:npl=100,format=gbrpf32le,zscale=p=bt709,tonemap=tonemap=mobius:desat=0,zscale=t=bt709:m=bt709:r=tv,format=yuv420p")
if /i "%6"=="HDRtoSDRH"        (set "MODE=zscale=t=linear:npl=100,format=gbrpf32le,zscale=p=bt709,tonemap=tonemap=hable:desat=0,zscale=t=bt709:m=bt709:r=tv,format=yuv420p")
if /i "%6"=="dv"               (set "MODE=libplacebo=tonemapping=bt2390")
if /i "%6"=="dolby-vision"     (set "MODE=libplacebo=tonemapping=bt2390")
exit /b

:SETDECODER
set "DECODER=-hwaccel auto"
if /i "%7"=="def"              (set "DECODER=-hwaccel auto")
if /i "%7"=="hw"               (set "DECODER=-hwaccel auto")
if /i "%7"=="cuda"             (set "DECODER=-hwaccel cuda -hwaccel_output_format cuda")
if /i "%7"=="cuvid"            (set "DECODER=-hwaccel cuvid")
if /i "%7"=="vp8"              (set "DECODER=-hwaccel cuvid -c:v vp8_cuvid")
if /i "%7"=="vp9"              (set "DECODER=-hwaccel cuvid -c:v vp9_cuvid")
if /i "%7"=="vpx"              (set "DECODER=-hwaccel cuvid -c:v libvpx")
if /i "%7"=="sw"               (set "DECODER=")
if /i "%7"=="mpeg2"            (set "DECODER=-hwaccel cuvid -c:v mpeg2_cuvid -deint adaptive")
if /i "%7"=="auto"             (set "DECODER=-hwaccel auto")
exit /b

:SETCHKENC
set "CHECK_ENCODED=1"
if /i "%8"=="def"              (set "CHECK_ENCODED=1")
if /i "%8"=="true"             (set "CHECK_ENCODED=1")
if /i "%8"=="false"            (set "CHECK_ENCODED=0")
exit /b

:CHECK_AUDIO_STREAMS
setlocal EnableDelayedExpansion
set "AUDIO_STREAM_COUNT=0"
set "AUDIO_NEEDS_REENCODE=0"
set "FF_AUDIO_ARGS="
set "FF_AUDIO_INFO="
set "AIDX=0"
set "ASRC=%~1"
set "ATARGET=%~2"
if not defined ATARGET set "ATARGET=ac3"
set "ACODEC_OUT=!ATARGET!"
for /f "usebackq tokens=1,2,3 delims=," %%A in (`ffprobe -v error -select_streams a -show_entries stream^=index^,codec_name^,channels -of csv^=p^=0 "!ASRC!"`) do (
    set "ACODEC=%%B"
    set "ACH=%%C"
    if not defined ACH set "ACH=2"
    set "AREENCODE=0"
    set "ABITRATE="
    set "AAC_CH="
    set "AINFO="
    if /i "!ATARGET!"=="ac3" (
        if /i not "!ACODEC!"=="ac3" set "AREENCODE=1"
        if !ACH! LEQ 2 (set "ABITRATE=192k") else (set "ABITRATE=384k" & set "AAC_CH=6")
    )
    if /i "!ATARGET!"=="aac" (
        if /i not "!ACODEC!"=="aac" set "AREENCODE=1"
        if !ACH! LEQ 2 (set "ABITRATE=128k") else (set "ABITRATE=256k")
    )
    if /i "!ATARGET!"=="eac3" (
        if /i not "!ACODEC!"=="eac3" set "AREENCODE=1"
        if !ACH! LEQ 2 (set "ABITRATE=320k") else (set "ABITRATE=640k")
    )
    if /i "!ATARGET!"=="aacs" (
        set "ACODEC_OUT=aac"
        set "AREENCODE=1"
        if /i "!ACODEC!"=="aac" if !ACH! LEQ 2 set "AREENCODE=0"
        set "ABITRATE=128k"
        set "AAC_CH=2"
    )
    if "!AREENCODE!"=="1" (
        set "AUDIO_NEEDS_REENCODE=1"
        set "FF_AUDIO_ARGS=!FF_AUDIO_ARGS! -c:a:!AIDX! !ACODEC_OUT!"
        if defined AAC_CH set "FF_AUDIO_ARGS=!FF_AUDIO_ARGS! -ac:a:!AIDX! !AAC_CH!"
        set "FF_AUDIO_ARGS=!FF_AUDIO_ARGS! -b:a:!AIDX! !ABITRATE!"
        if defined AAC_CH (set "AINFO=Track !AIDX!: !ACODEC! (!ACH!ch) -> !ACODEC_OUT! (!AAC_CH!ch,!ABITRATE!)") else (set "AINFO=Track !AIDX!: !ACODEC! (!ACH!ch) -> !ACODEC_OUT! (!ABITRATE!)")
    ) else (
        set "FF_AUDIO_ARGS=!FF_AUDIO_ARGS! -c:a:!AIDX! copy"
        set "AINFO=Track !AIDX!: !ACODEC! (!ACH!ch) -> copy"
    )
    set "FF_AUDIO_INFO=!FF_AUDIO_INFO!!AINFO!; "
    set /a AIDX+=1
)
set "AUDIO_STREAM_COUNT=!AIDX!"
if defined FF_AUDIO_INFO set "FF_AUDIO_INFO=!FF_AUDIO_INFO:~0,-2!"
endlocal & set "AUDIO_STREAM_COUNT=%AUDIO_STREAM_COUNT%" & set "AUDIO_NEEDS_REENCODE=%AUDIO_NEEDS_REENCODE%" & set "FF_AUDIO_ARGS=%FF_AUDIO_ARGS%" & set "FF_AUDIO_INFO=%FF_AUDIO_INFO%"
exit /b

:MAIN
call :ENSURE_DIR "_Converted"
if exist "_Converted\*.part.mkv" del /Q "_Converted\*.part.mkv" >nul 2>&1
if exist "_Converted\*.audionorm.mkv" del /Q "_Converted\*.audionorm.mkv" >nul 2>&1
for %%I in (*.avs *.mkv *.mp4 *.mpg *.mov *.avi *.webm) do if exist "%%I" if not exist "_Converted\%%~nI.mkv" (
    echo %ESC%[101;93m %%I %ESC%[0m

    set "FILENAME=%%~nI"
    set "AUDIO_FIX_FILE="
    set "AUDIO_ENC_SRC=%%I"
    set "SKIP_FILE="
    set "TARGET_DIR="
    set "PROBE_REASON="
    set "SRC_CODEC="
    set "VIDEO_MATCH="
    set "AUDIO_ONLY_FFMPEG=0"
    set "AUDIO_STREAM_COUNT=0"
    set "AUDIO_NEEDS_REENCODE=0"
    set "FF_AUDIO_ARGS="
    set "FF_AUDIO_INFO="

    set "IS_AVS=0"
    if /i "%%~xI"==".avs" set "IS_AVS=1"

    if "!IS_AVS!"=="1" (
        rem AviSynth-Skript: Codec-Erkennung via mediainfo nicht moeglich, wird uebersprungen.
        set "SRC_CODEC=AVS"
    ) else (
        for /f "usebackq delims=" %%C in (`cmd /c mediainfo "--Inform=Video;%%Format%%" "%%I" 2^>nul`) do (
            set "SRC_CODEC=%%C"
        )
    )

    if not defined SRC_CODEC (
        echo %ESC%[91mERROR: Could not detect codec. Moving file to _Check.%ESC%[0m
        call :ENSURE_DIR "_Check"
        move /Y "%%I" "_Check\" >nul
        set "SKIP_FILE=1"
    ) else (
        if "%CHECK_ENCODED%"=="1" (
            if /i "!SRC_CODEC!"=="HEVC" if /i "%ENCODER%"=="hevc_nvenc" set "VIDEO_MATCH=1"
            if /i "!SRC_CODEC!"=="AVC"  if /i "%ENCODER%"=="h264_nvenc" set "VIDEO_MATCH=1"
            if /i "!SRC_CODEC!"=="AV1"  if /i "%ENCODER%"=="av1_nvenc"  set "VIDEO_MATCH=1"
            if defined VIDEO_MATCH (
                if /i "!AUDIO_MODE!"=="copy" (
                    set "TARGET_DIR=_Converted"
                ) else (
                    call :CHECK_AUDIO_STREAMS "%%I" "!AUDIO_MODE!"
                    if "!AUDIO_STREAM_COUNT!"=="0" set "TARGET_DIR=_Converted"
                    if not "!AUDIO_STREAM_COUNT!"=="0" if "!AUDIO_NEEDS_REENCODE!"=="0" set "TARGET_DIR=_Converted"
                    if not "!AUDIO_STREAM_COUNT!"=="0" if "!AUDIO_NEEDS_REENCODE!"=="1" set "AUDIO_ONLY_FFMPEG=1"
                )
            )
        )
    )

    if defined TARGET_DIR (
        call :ENSURE_DIR "!TARGET_DIR!"
        set "MOVED_FILE=!TARGET_DIR!\%%~nI.mkv"
        if /i "x%%~xI"=="x.mkv" (
            echo %ESC%[93mWARNING: Source already encoded as !SRC_CODEC!. Moving to !TARGET_DIR!.%ESC%[0m
        ) else (
            echo %ESC%[93mWARNING: Source already encoded as !SRC_CODEC!. Re-muxing to !TARGET_DIR!.%ESC%[0m
        )
        echo.

        if /i "x%%~xI"=="x.mkv" (
            move /Y "%%I" "!MOVED_FILE!" >nul
        ) else (
            set "MOVED_PART=!MOVED_FILE!.part.mkv"
            mkvmerge -o "!MOVED_PART!" "%%I" >nul 2>&1
            if exist "!MOVED_PART!" (
                move /Y "!MOVED_PART!" "!MOVED_FILE!" >nul
                if /i not "%%I"=="!MOVED_FILE!" del /F "%%I" >nul
            ) else (
                echo %ESC%[93mWARNING: mkvmerge failed, falling back to plain move ^(file may be broken^).%ESC%[0m
                move /Y "%%I" "!MOVED_FILE!" >nul
            )
        )

        setlocal DisableDelayedExpansion
        powershell -command "write-output ('file:///' + (get-item '%%~dpI').FullName.Replace('\', '/') -replace [char]34, [char]7 -replace ' ', '%%20' -replace '#', '%%23' -replace [char]39, '%%27' -replace '!', '%%21' -replace '\(', '%%28' -replace '\)', '%%29')"
        endlocal

        set "SKIP_FILE=1"
        if "%EDIT_TAGS%"=="1" call :EDIT_TAGS "!MOVED_FILE!"
        call :REMUX_IF_NEEDED "%%I" "!MOVED_FILE!"
    )

    if not defined SKIP_FILE call :AUDIO_PRECHECK "%%I" "%%~nI"

    if not defined SKIP_FILE if "!AUDIO_ONLY_FFMPEG!"=="1" (
        echo %ESC%[93mWARNING: Video already encoded as !SRC_CODEC!, but audio tracks require re-encoding...%ESC%[0m
        echo(!FF_AUDIO_INFO!
        setlocal DisableDelayedExpansion
        powershell -command "write-output ('file:///' + (get-item '%%~dpI').FullName.Replace('\', '/') -replace [char]34, [char]7 -replace ' ', '%%20' -replace '#', '%%23' -replace [char]39, '%%27' -replace '!', '%%21' -replace '\(', '%%28' -replace '\)', '%%29')"
        endlocal
        if "!IS_AVS!"=="0" mediainfo --Inform="General;%%Duration/String2%% - %%FileSize/String4%%" "%%I"
        ffmpeg.exe -y -hide_banner -loglevel error -stats !SEEK_PARAM! -i "!AUDIO_ENC_SRC!" -map 0:v -map 0:a? -map 0:s? -map 0:t? -map_chapters 0 -c:v copy -c:s copy -c:t copy !FF_AUDIO_ARGS! "_Converted\%%~nI.part.mkv"
        set "RC=!ERRORLEVEL!"
        if not "!RC!"=="0" (
            if exist "_Converted\%%~nI.part.mkv" del /Q "_Converted\%%~nI.part.mkv" >nul 2>&1
            if defined AUDIO_FIX_FILE if exist "!AUDIO_FIX_FILE!" del /Q "!AUDIO_FIX_FILE!" >nul 2>&1
            set "CANCEL_RETRY=0"
            if "!RC!"=="-1073741510" set "CANCEL_RETRY=1"
            if "!RC!"=="3221225786" set "CANCEL_RETRY=1"
            if "!CANCEL_RETRY!"=="1" (
                echo %ESC%[93mWARNING: Audio re-encoding cancelled via CTRL+C - restarting current file...%ESC%[0m
                call "%~f0" !WRAPPER_ARGS!
                exit /b
            )
            echo %ESC%[93mWARNING: FFmpeg audio re-encoding failed or cancelled. Source not moved.%ESC%[0m
            exit /b
        )
        if not exist "_Converted\%%~nI.part.mkv" (
            if defined AUDIO_FIX_FILE if exist "!AUDIO_FIX_FILE!" del /Q "!AUDIO_FIX_FILE!" >nul 2>&1
            echo %ESC%[93mWARNING: No output file.%ESC%[0m
            exit /b
        )
        move /Y "_Converted\%%~nI.part.mkv" "_Converted\%%~nI.mkv" >nul
        if exist "_Converted\%%~nI.mkv" (
            if "%EDIT_TAGS%"=="1" call :EDIT_TAGS "_Converted\%%~nI.mkv"
            call :REMUX_IF_NEEDED "%%I" "_Converted\%%~nI.mkv"
            call :AUDIO_VERIFY "%%I" "_Converted\%%~nI.mkv"
        )
        for /L %%X in (5,-1,1) do (
            echo Waiting for %%X seconds...
            timeout /t 1 >nul
        )
        echo.
        set "SKIP_FILE=1"
    )
    if not defined SKIP_FILE (
        %DBG% ==========================================
        %DBG% File: %%I
        %DBG% CROP_MODE: "!CROP_MODE!"
        %DBG% ==========================================

        call :SETCROP x x x !CROP_PARAM!

        if "!AUDIO!"=="AUTO_LOGIC" (
            call :APPLY_DYNAMIC_AUDIO "%%I" "!AUDIO_MODE!"
        ) else (
            set "AUDIO_ARGS=!AUDIO!"
        )

        if "%ENCODER%"=="h264_nvenc" (
            call :SETQUALITY-H264
        ) else if "%ENCODER%"=="hevc_nvenc" (
            call :SETQUALITY-HEVC
        ) else if "%ENCODER%"=="av1_nvenc" (
            call :SETQUALITY-HEVC
        )

        if "!AUTO_Q_FALLBACK!"=="1" (
            echo %ESC%[93mWARNING: No year found in filename. Falling back to default quality (!QUALITY!^).%ESC%[0m
        )

        if /i "!CROP_MODE!"=="AUTO" set "CROP_VAL="

        if /i "!CROP_MODE!"=="AUTO" (
            set "PROBE_OK=0"
            %DBG% RUN_PROBE is being executed
            call :RUN_PROBE "%%I"

            if "!PROBE_OK!"=="0" (
                if "!IS_AVS!"=="1" (
                    %DBG% RUN_PROBE failed for AviSynth script, continuing without crop
                    if defined PROBE_REASON (
                        echo %ESC%[93mWARNING: Probe failed for AviSynth script ^(!PROBE_REASON!^) - continuing without auto-crop.%ESC%[0m
                    ) else (
                        echo %ESC%[93mWARNING: Probe failed for AviSynth script - continuing without auto-crop.%ESC%[0m
                    )
                ) else (
                    %DBG% RUN_PROBE failed, moving file to _Check
                    if defined PROBE_REASON (
                        echo %ESC%[93mWARNING: Auto-crop rejected ^(!PROBE_REASON!^). Moving file to _Check.%ESC%[0m
                    ) else (
                        echo %ESC%[93mWARNING: Probe failed or source too small. Moving file to _Check.%ESC%[0m
                    )
                    call :ENSURE_DIR "_Check"
                    move /Y "%%I" "_Check\" >nul
                    set "SKIP_FILE=1"
                )
            ) else (
                set "CROP_VAL=crop=!AUTO_RECT!"
                %DBG% AUTO-CROP final result: !CROP_VAL!
            )
        )

        set "crop_x=0" & set "crop_y=0"
        if defined CROP_VAL (
            for /f "tokens=3,4 delims=:" %%a in ("!CROP_VAL!") do (
                set "crop_x=%%a"
                set "crop_y=%%b"
            )
        )

        set "VF_CHAIN="
        if defined CROP_VAL set "VF_CHAIN=!CROP_VAL!"
        if defined FILTER (
            if defined VF_CHAIN (set "VF_CHAIN=!VF_CHAIN!,!FILTER!") else (set "VF_CHAIN=!FILTER!")
        )
        if defined MODE (
            if defined VF_CHAIN (set "VF_CHAIN=!VF_CHAIN!,!MODE!") else (set "VF_CHAIN=!MODE!")
        )

        set "VF_PARAM="
        if defined VF_CHAIN set "VF_PARAM=-vf !VF_CHAIN!"

        setlocal DisableDelayedExpansion
        powershell -command "write-output ('file:///' + (get-item '%%~dpI').FullName.Replace('\', '/') -replace [char]34, [char]7 -replace ' ', '%%20' -replace '#', '%%23' -replace [char]39, '%%27' -replace '!', '%%21' -replace '\(', '%%28' -replace '\)', '%%29')"
        endlocal

        if "!IS_AVS!"=="0" mediainfo --Inform="General;%%Duration/String2%% - %%FileSize/String4%%" "%%I"

        %DBG% Parameters:
        %DBG%   CROP   = "!CROP_VAL!"
        %DBG%   FILTER = "!VF_PARAM!"
        %DBG%   MODE   = "!MODE!"
        %DBG%   SEEK   = "!SEEK_PARAM!"
        %DBG%   AUDIO  = "!AUDIO!"

        if not defined SKIP_FILE (
            set "DEC_PARAM=!DECODER_PARAM!"
            if "!IS_AVS!"=="1" set "DEC_PARAM="
            ffmpeg %FF_FLAGS% !DEC_PARAM! !SEEK_PARAM! -i "!AUDIO_ENC_SRC!" -map 0:v:0 -map 0:a? -map 0:s? -c:v %ENCODER% -profile:v %PROFILE% -level:v auto -rc:v vbr -cq:v !QUALITY! !PRESET! -multipass:v fullres -spatial-aq:v 1 -temporal-aq:v 1 -aq-strength:v 10 -rc-lookahead:v 24 !TUNING! !B_REF! !VF_PARAM! !AF_PARAM! !AUDIO_ARGS! -c:s copy -map_metadata 0 -map_chapters 0 "_Converted\%%~nI.part.mkv"
            set "RC=!ERRORLEVEL!"
            if not "!RC!"=="0" (
                if exist "_Converted\%%~nI.part.mkv" del /Q "_Converted\%%~nI.part.mkv" >nul 2>&1
                if defined AUDIO_FIX_FILE if exist "!AUDIO_FIX_FILE!" del /Q "!AUDIO_FIX_FILE!" >nul 2>&1
                set "CANCEL_RETRY=0"
                if "!RC!"=="-1073741510" set "CANCEL_RETRY=1"
                if "!RC!"=="3221225786" set "CANCEL_RETRY=1"
                if "!CANCEL_RETRY!"=="1" (
                    echo %ESC%[93mWARNING: Encoding cancelled via CTRL+C - restarting current file...%ESC%[0m
                    call "%~f0" !WRAPPER_ARGS!
                    exit /b
                )
                echo %ESC%[93mWARNING: Encoding failed or cancelled. Source not moved.%ESC%[0m
                exit /b
            )
            if not exist "_Converted\%%~nI.part.mkv" (
                if defined AUDIO_FIX_FILE if exist "!AUDIO_FIX_FILE!" del /Q "!AUDIO_FIX_FILE!" >nul 2>&1
                echo %ESC%[93mWARNING: No output file.%ESC%[0m
                exit /b
            )
            move /Y "_Converted\%%~nI.part.mkv" "_Converted\%%~nI.mkv" >nul
            if not exist "_Converted\%%~nI.mkv" (
                echo %ESC%[93mWARNING: Rename failed.%ESC%[0m
                exit /b
            )

            if exist "_Converted\%%~nI.mkv" (
                if "%EDIT_TAGS%"=="1" call :EDIT_TAGS "_Converted\%%~nI.mkv"
                call :REMUX_IF_NEEDED "%%I" "_Converted\%%~nI.mkv"
                call :AUDIO_VERIFY "%%I" "_Converted\%%~nI.mkv"
            )

            for /L %%X in (5,-1,1) do (
                echo Waiting for %%X seconds...
                timeout /t 1 >nul
            )
            echo.
        )
    )
    if defined AUDIO_FIX_FILE if exist "!AUDIO_FIX_FILE!" del /Q "!AUDIO_FIX_FILE!" >nul 2>&1
    set "AUDIO_FIX_FILE="
)
exit /b

:AUDIO_PRECHECK
set "AUDIO_FIX_FILE="
set "AP_SRC=%~1"
set "AP_BASE=%~2"
set "AUDIO_ENC_SRC=!AP_SRC!"
if "!IS_AVS!"=="1" exit /b
set "AUDIO_PRE_ACTION=ERROR"
set "AUDIO_PRE_DELAY_MS=0"
set "AUDIO_PRE_LANG="
set "AUDIO_PRE_REASON=audio precheck returned no result"
set "AP_RESULT=%TEMP%\audio_pre_%RANDOM%_%RANDOM%.cmd"
set "AP_PS=%TEMP%\audio_pre_%RANDOM%_%RANDOM%.ps1"
if exist "!AP_RESULT!" del /F "!AP_RESULT!" >nul 2>&1
set "S=" & set "E="
for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_AUDIO_PRECHECK_BEGIN#" "%~f0"`) do set /a S=%%A
for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_AUDIO_PRECHECK_END#" "%~f0"`) do set /a E=%%A-S
if defined S set /a E=E
if defined S if !E! GTR 0 powershell -NoProfile -Command "$lines = Get-Content -Path '%~f0' -Encoding UTF8; $start = !S!; $end = $start + !E! - 1; $lines[$start..$end] | Out-File -FilePath '!AP_PS!' -Encoding utf8 -Force"
if exist "!AP_PS!" powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "!AP_PS!" -Action pre -VideoFile "!AP_SRC!" -AudioMode "!AUDIO_MODE!" -AudioToken "!AUDIO_TOKEN!" -FixedFile "_Converted\!AP_BASE!.audionorm.mkv" -ResultFile "!AP_RESULT!"
if exist "!AP_PS!" del /F "!AP_PS!" >nul 2>&1
if exist "!AP_RESULT!" call "!AP_RESULT!"
if exist "!AP_RESULT!" del /F "!AP_RESULT!" >nul 2>&1
if "!AUDIO_PRE_ACTION!"=="FIXED" (
    set "AUDIO_FIX_FILE=_Converted\!AP_BASE!.audionorm.mkv"
    set "AUDIO_ENC_SRC=!AUDIO_FIX_FILE!"
    exit /b
)
if "!AUDIO_PRE_ACTION!"=="WARN_COPY" (
    echo %ESC%[93mWARNING: First audio track ^(!AUDIO_PRE_LANG!^) starts !AUDIO_PRE_DELAY_MS! ms after video - audio mode copy, not normalized.%ESC%[0m
    exit /b
)
if "!AUDIO_PRE_ACTION!"=="MOVE_CHECK" (
    echo %ESC%[93mWARNING: First audio track ^(!AUDIO_PRE_LANG!^) starts !AUDIO_PRE_DELAY_MS! ms after video and multiple GER/DEU audio tracks exist - manual check required. Moving file to _Check.%ESC%[0m
    call :ENSURE_DIR "_Check"
    move /Y "!AP_SRC!" "_Check\" >nul
    set "SKIP_FILE=1"
    exit /b
)
if not "!AUDIO_PRE_ACTION!"=="OK" (
    echo %ESC%[93mWARNING: Audio precheck failed ^(!AUDIO_PRE_REASON!^). Skipping file; source not moved.%ESC%[0m
    set "SKIP_FILE=1"
)
exit /b

:AUDIO_VERIFY
if "!IS_AVS!"=="1" exit /b
set "AV_SRC=%~1"
set "AV_OUT=%~2"
set "AV_SKIP=0"
if defined SEEK_PARAM set "AV_SKIP=1"
set "AUDIO_VERIFY_STATUS=ERROR"
set "AUDIO_VERIFY_REASON=audio verification returned no result"
set "AV_RESULT=%TEMP%\audio_ver_%RANDOM%_%RANDOM%.cmd"
set "AV_PS=%TEMP%\audio_ver_%RANDOM%_%RANDOM%.ps1"
if exist "!AV_RESULT!" del /F "!AV_RESULT!" >nul 2>&1
set "S=" & set "E="
for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_AUDIO_PRECHECK_BEGIN#" "%~f0"`) do set /a S=%%A
for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_AUDIO_PRECHECK_END#" "%~f0"`) do set /a E=%%A-S
if defined S set /a E=E
if defined S if !E! GTR 0 powershell -NoProfile -Command "$lines = Get-Content -Path '%~f0' -Encoding UTF8; $start = !S!; $end = $start + !E! - 1; $lines[$start..$end] | Out-File -FilePath '!AV_PS!' -Encoding utf8 -Force"
if exist "!AV_PS!" powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "!AV_PS!" -Action verify -VideoFile "!AV_SRC!" -OutputFile "!AV_OUT!" -AudioToken "!AUDIO_TOKEN!" -ResultFile "!AV_RESULT!" -SkipDuration "!AV_SKIP!"
if exist "!AV_PS!" del /F "!AV_PS!" >nul 2>&1
if exist "!AV_RESULT!" call "!AV_RESULT!"
if exist "!AV_RESULT!" del /F "!AV_RESULT!" >nul 2>&1
if not "!AUDIO_VERIFY_STATUS!"=="OK" (
    echo %ESC%[93mWARNING: Audio verification failed ^(!AUDIO_VERIFY_REASON!^). Invalid output removed.%ESC%[0m
    if exist "!AV_OUT!" del /F "!AV_OUT!" >nul 2>&1
    if exist "!AV_OUT!" echo %ESC%[93mWARNING: Could not remove invalid output: !AV_OUT!%ESC%[0m
)
exit /b

:VALIDATE-PARAMS
set "PARAM_ERR=0"

call :VALIDATE_ONE "%1" TOK_ENCODER encoder 1
call :VALIDATE_ONE "%2" TOK_AUDIO   audio   2
call :VALIDATE_ONE "%3" TOK_QUALITY quality 3
call :VALIDATE_ONE "%4" TOK_CROP    crop    4
call :VALIDATE_ONE "%5" TOK_FILTER  filter  5
call :VALIDATE_ONE "%6" TOK_MODE    mode    6
call :VALIDATE_ONE "%7" TOK_DECODER decoder 7
call :VALIDATE_ONE "%8" TOK_CHKENC  chkenc  8

if defined SEEK_ARG (
    set "SEEK_ARG_OK=0"
    if /i "!SEEK_ARG!"=="seek" set "SEEK_ARG_OK=1"
    if /i "!SEEK_ARG:~0,5!"=="seek=" set "SEEK_ARG_OK=1"
    if "!SEEK_ARG_OK!"=="1" (
        call :VALIDATE_SEEK "!SEEK_ARG!"
    ) else (
        set "ERR_MSG=Invalid argument '!SEEK_ARG!' at position 9. Use seek=<hh:mm:ss.ms>, e.g. seek=00:00:30.989"
        goto :PARAM_ERROR
    )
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

:VALIDATE_SEEK
set "SEEK_RAW=%~1"
set "SEEK_VAL=!SEEK_RAW:~5!"
if not defined SEEK_VAL (
    set "ERR_MSG=Missing value for seek at position 9. Use seek=<hh:mm:ss.ms>, e.g. seek=00:00:30.989"
    goto :PARAM_ERROR
)
set "SEEK_CHECK=ERR"
for /f "usebackq delims=" %%S in (`powershell -NoProfile -Command "if ('!SEEK_VAL!' -match '^(?:[0-9]+:)?(?:[0-9]+:)?[0-9]+(?:\.[0-9]+)?$') { 'OK' } else { 'ERR' }"`) do set "SEEK_CHECK=%%S"
if not "!SEEK_CHECK!"=="OK" (
    set "ERR_MSG=Invalid seek value '%~1' at position 9. Use seek=<hh:mm:ss.ms>, e.g. seek=00:00:30.989"
    goto :PARAM_ERROR
)
exit /b

:GET_ARG10
set "ARG10="
shift
shift
shift
shift
shift
shift
shift
shift
shift
set "ARG10=%~1"
exit /b

:PARAM_ERROR
set "PARAM_ERR=1"
echo %ESC%[91mERROR: !ERR_MSG!%ESC%[0m
exit /b

:EDIT_TAGS
if not exist "%~1" exit /b 1
setlocal EnableDelayedExpansion
set "S=" & set "E="
set "FILE=%~1"

%DBG% ==== EDIT_TAGS: enter !FILE!
for %%Z in ("!FILE!") do %DBG% EDIT_TAGS: file_size_before=%%~zZ

set "PS_SCRIPT=%TEMP%\edit_tags_%RANDOM%.ps1"
set "PS_SET_FILE=%TEMP%\edit_tags_set_%RANDOM%.cmd"

if exist "%PS_SCRIPT%" del /F "%PS_SCRIPT%"
if exist "%PS_SET_FILE%" del /F "%PS_SET_FILE%"

for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_EDIT_TAGS_BEGIN#" "%~f0"`) do set /a S=%%A
for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_EDIT_TAGS_END#"   "%~f0"`) do set /a E=%%A-S

%DBG% EDIT_TAGS: marker_S=!S! marker_E=!E!

if not defined S endlocal & exit /b 9
set /a E=E
if %E% LEQ 0 endlocal & exit /b 9

powershell -NoProfile -Command ^
  "$lines = Get-Content -Path '%~f0' -Encoding UTF8;" ^
  "$start = %S%;" ^
  "$end = $start + %E% - 1;" ^
  "$lines[$start..$end] | Out-File -FilePath '%PS_SCRIPT%' -Encoding utf8 -Force"

for %%Z in ("%PS_SCRIPT%") do %DBG% EDIT_TAGS: ps_script_size=%%~zZ

powershell.exe -NoProfile -ExecutionPolicy Bypass ^
  -File "%PS_SCRIPT%" "%FILE%" "%PS_SET_FILE%"

%DBG% EDIT_TAGS: ps_exit_code=!ERRORLEVEL!

if errorlevel 1 (
  echo EDIT_TAGS PowerShell failed
  call :ENSURE_DIR "_Check"
  move "%FILE%" "_Check\" >nul
  endlocal & exit /b 1
)

if not exist "%PS_SET_FILE%" (
  echo EDIT_TAGS: missing PS output
  call :ENSURE_DIR "_Check"
  move "%FILE%" "_Check\" >nul
  endlocal & exit /b 1
)

for %%Z in ("%PS_SET_FILE%") do %DBG% EDIT_TAGS: set_file_size=%%~zZ

call "%PS_SET_FILE%"

if defined EDIT_ACTIONS (
    for /f %%L in ('powershell -NoProfile -Command "Write-Output $env:EDIT_ACTIONS.Length" 2^>nul') do %DBG% EDIT_TAGS: edit_actions_length=%%L
    %DBG% EDIT_TAGS: edit_actions_head=!EDIT_ACTIONS:~0,200!
) else (
    %DBG% EDIT_TAGS: edit_actions_undefined
)

%DBG% EDIT_TAGS: running mkvpropedit...
if defined EDIT_ACTIONS (
  mkvpropedit "%FILE%" --edit info --delete title !EDIT_ACTIONS! >nul
) else (
  mkvpropedit "%FILE%" --edit info --delete title >nul
)
%DBG% EDIT_TAGS: mkvpropedit_exit_code=!ERRORLEVEL!

if errorlevel 1 (
    echo mkvpropedit failed
    call :ENSURE_DIR "_Check"
    move "%FILE%" "_Check\" >nul
    endlocal & exit /b 1
)

for %%Z in ("!FILE!") do %DBG% EDIT_TAGS: file_size_after=%%~zZ

for /f "usebackq delims=" %%V in (`cmd /c mediainfo "--Inform=Video;%%Width%%x%%Height%%" "!FILE!" 2^>nul`) do %DBG% EDIT_TAGS: mediainfo_video=%%V
for /f "usebackq delims=" %%V in (`cmd /c mediainfo "--Inform=General;%%VideoCount%%" "!FILE!" 2^>nul`) do %DBG% EDIT_TAGS: mediainfo_video_count=%%V
for /f "usebackq delims=" %%V in (`cmd /c mediainfo "--Inform=General;%%AudioCount%%" "!FILE!" 2^>nul`) do %DBG% EDIT_TAGS: mediainfo_audio_count=%%V
for /f "usebackq delims=" %%V in (`cmd /c mediainfo "--Inform=General;%%TextCount%%" "!FILE!" 2^>nul`) do %DBG% EDIT_TAGS: mediainfo_text_count=%%V
for /f "usebackq delims=" %%N in (`ffprobe -v error -show_entries format^=nb_streams -of default^=noprint_wrappers^=1:nokey^=1 "!FILE!" 2^>nul`) do %DBG% EDIT_TAGS: ffprobe_stream_count=%%N
for /f "usebackq tokens=1,2 delims=," %%W in (`ffprobe -v error -select_streams v:0 -show_entries stream^=width^,height -of csv^=p^=0 "!FILE!" 2^>nul`) do %DBG% EDIT_TAGS: ffprobe_video=%%Wx%%X

%DBG% ==== EDIT_TAGS: exit !FILE!

:EDIT_TAGS_CLEANUP
if exist "%PS_SCRIPT%" del /F "%PS_SCRIPT%"
if exist "%PS_SET_FILE%" del /F "%PS_SET_FILE%"
endlocal & exit /b

:REMUX_IF_NEEDED
if not exist "%~2" exit /b 0
setlocal EnableDelayedExpansion
set "FILE=%~2"
set "SOURCE=%~1"
set "CONVERTED=%~2"
set "FF_STREAMS="
set "MI_VIDEO_COUNT="

for /f "usebackq" %%N in (`ffprobe -v error -show_entries format^=nb_streams -of default^=noprint_wrappers^=1:nokey^=1 "!FILE!" 2^>nul`) do set "FF_STREAMS=%%N"

for /f "usebackq" %%V in (`mediainfo "--Inform=General;%%VideoCount%%" "!FILE!" 2^>nul`) do set "MI_VIDEO_COUNT=%%V"

%DBG% REMUX_IF_NEEDED: file=!FILE! source=!SOURCE! ff_streams=!FF_STREAMS! mi_video=!MI_VIDEO_COUNT!

%DBG% REMUX_IF_NEEDED: branch_check FF_STREAMS=[!FF_STREAMS!] MI_VIDEO=[!MI_VIDEO_COUNT!]
if "!FF_STREAMS!"=="" goto :BRANCH_BROKEN
if "!FF_STREAMS!"=="0" goto :BRANCH_BROKEN
goto :BRANCH_HEALTHY

:BRANCH_BROKEN
call :ENSURE_DIR "_Check"
set "MOVE_OK=0"
if exist "!SOURCE!" (
    move /Y "!SOURCE!" "_Check\" >nul
    if not errorlevel 1 set "MOVE_OK=1"
) else (
    set "MOVE_OK=1"
)
if "!MOVE_OK!"=="1" (
    if /i not "!SOURCE!"=="!CONVERTED!" (
        if exist "!CONVERTED!" del /F "!CONVERTED!" >nul
        %DBG% REMUX_IF_NEEDED: broken file, source moved to _Check, _Converted cleaned
    ) else (
        %DBG% REMUX_IF_NEEDED: broken file, source moved to _Check (same path as _Converted)
    )
) else (
    %DBG% REMUX_IF_NEEDED: broken file, move FAILED, _Converted preserved
)
endlocal & exit /b 0

:BRANCH_HEALTHY
if defined FF_STREAMS if not defined MI_VIDEO_COUNT set "NEEDS_REMUX=1"
if "!NEEDS_REMUX!"=="1" (
    set "REMUX_TMP=!FILE!.remux.tmp"
    mkvmerge -o "!REMUX_TMP!" "!FILE!" >nul 2>&1
    if exist "!REMUX_TMP!" (
        move /Y "!REMUX_TMP!" "!FILE!" >nul
        %DBG% REMUX_IF_NEEDED: re-muxed
    ) else (
        %DBG% REMUX_IF_NEEDED: mkvmerge failed, file left as-is
    )
)
endlocal & exit /b 0

:APPLY_DYNAMIC_AUDIO
set "AUDIO_ARGS="
set "FORCE_STEREO="
set /a "IDX_TARGET=0"
set "SOURCE_FILE=%~1"
set "TARGET_CODEC=%~2"
if "!TARGET_CODEC!"=="" set "TARGET_CODEC=ac3"

if /i "!TARGET_CODEC!"=="ac3"  (set "BR_LOW=192k" & set "BR_HIGH=384k")
if /i "!TARGET_CODEC!"=="aac"  (set "BR_LOW=128k" & set "BR_HIGH=256k")
if /i "!TARGET_CODEC!"=="eac3" (set "BR_LOW=320k" & set "BR_HIGH=640k")
if /i "!TARGET_CODEC!"=="aacs" (
    set "TARGET_CODEC=aac"
    set "FORCE_STEREO=1"
    set "BR_LOW=128k"
    set "BR_HIGH=128k"
)

for /f "usebackq tokens=1,2 delims=," %%A in (`ffprobe -hide_banner -v error -select_streams a -show_entries stream^=codec_name^,channels -of csv^=p^=0 "!SOURCE_FILE!"`) do (
    set "CUR_CODEC=%%A"
    set "CUR_CHANNELS=%%B"
    
    if !CUR_CHANNELS! LEQ 2 (set "BITRATE=!BR_LOW!") else (set "BITRATE=!BR_HIGH!")
    
    if "!FORCE_STEREO!"=="1" (
        set "AUDIO_ARGS=!AUDIO_ARGS! -c:a:!IDX_TARGET! aac -ac:a:!IDX_TARGET! 2 -b:a:!IDX_TARGET! 128k"
    ) else if /i "!CUR_CODEC!"=="!TARGET_CODEC!" (
        set "AUDIO_ARGS=!AUDIO_ARGS! -c:a:!IDX_TARGET! copy"
    ) else (
        set "AUDIO_ARGS=!AUDIO_ARGS! -c:a:!IDX_TARGET! !TARGET_CODEC!"
        if /i "!TARGET_CODEC!"=="ac3" if !CUR_CHANNELS! GTR 2 set "AUDIO_ARGS=!AUDIO_ARGS! -ac:a:!IDX_TARGET! 6"
        set "AUDIO_ARGS=!AUDIO_ARGS! -b:a:!IDX_TARGET! !BITRATE!"
    )
    set /a "IDX_TARGET+=1"
)
exit /b

:RUN_PROBE
setlocal
set "S=" & set "E="
set "PROBE_OK=0"
set "PROBE_CROP_RECT="
set "PROBE_REJECT="
set "PS_SCRIPT=%TEMP%\probe_temp_%RANDOM%.ps1"
set "PS_SET_FILE=%TEMP%\probe_set_vars_%RANDOM%.cmd"
set "PS_STATUS_FILE=%TEMP%\probe_status_output_%RANDOM%.tmp"
if exist "%PS_SET_FILE%" del /F "%PS_SET_FILE%"
if exist "%PS_STATUS_FILE%" del /F "%PS_STATUS_FILE%"
for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_RUN_PROBE_BEGIN#" "%~f0"`) do set /a S=%%A
for /f "usebackq tokens=1 delims=:" %%A in (`findstr /n "^#PS_RUN_PROBE_END#"   "%~f0"`) do set /a E=%%A-S

if not defined S endlocal & exit /b 9
set /a E=E
if %E% LEQ 0 endlocal & exit /b 9

powershell -NoProfile -Command ^
  "$lines = Get-Content -Path '%~f0' -Encoding UTF8;" ^
  "$start = %S%;" ^
  "$end = $start + %E% - 1;" ^
  "$lines[$start..$end] | Out-File -FilePath '%PS_SCRIPT%' -Encoding utf8 -Force"

powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%PS_SCRIPT%" "%~1" -SetFile "%PS_SET_FILE%" -StatusFile "%PS_STATUS_FILE%"

set "RC=%ERRORLEVEL%"

if exist "%PS_SET_FILE%" call "%PS_SET_FILE%"
%DBG% RUN_PROBE: RC=%RC%
%DBG% RUN_PROBE: NVEnc_Crop=%NVEnc_Crop%
%DBG% RUN_PROBE: NVEnc_Res=%NVEnc_Res%
%DBG% RUN_PROBE: PROBE_CROP_RECT=%PROBE_CROP_RECT%
%DBG% RUN_PROBE: PROBE_REJECT=%PROBE_REJECT%

if exist "%PS_SCRIPT%" del /F "%PS_SCRIPT%"
if exist "%PS_SET_FILE%" del /F "%PS_SET_FILE%"
if exist "%PS_STATUS_FILE%" del /F "%PS_STATUS_FILE%"

if "%RC%"=="0" goto :PROBE_OK
if "%RC%"=="8" if defined PROBE_CROP_RECT goto :PROBE_OK

endlocal & set "PROBE_REASON=%PROBE_REJECT%" & exit /b 1

:PROBE_OK
set "TEMP_RECT=%PROBE_CROP_RECT%"
endlocal & (
    set "AUTO_RECT=%TEMP_RECT%"
    set "PROBE_OK=1"
)
exit /b 0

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
if /i "%TOKVAR%"=="TOK_SEEK" (
    echo !LEFT![!TOK_SEEK!]
    endlocal & exit /b
)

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
set "USAGE_PARAMS=^<encoder^> [audio] [quality] [crop] [filter] [mode] [decoder] [chkenc] [seek]"
set "EXAMPLE_PARAMS=hevc ac3 auto auto none none auto false"
set "EXAMPLE_PARAMS2=hevc ac3 auto none gauss deint"
set "EXAMPLE_PARAMS3=hevc ac3 auto 1036"
set "EXAMPLE_PARAMS4=hevc ac3 auto auto none none auto false seek=00:00:30.989"
if defined CALLER_NAME (
    set "COMMAND=%CALLER_NAME%"
) else (
    set "COMMAND=%~n0"
)
echo Usage: %COMMAND% %USAGE_PARAMS%
echo.
call :PRINT_TOK "encoder" "(required)"  TOK_ENCODER
call :PRINT_TOK "audio"   "(def=ac3)"   TOK_AUDIO
call :PRINT_TOK "quality" "(def=26)"    TOK_QUALITY
call :PRINT_TOK "crop"    "(def=none)"  TOK_CROP
call :PRINT_TOK "filter"  "(def=none)"  TOK_FILTER
call :PRINT_TOK "mode"    "(def=none)"  TOK_MODE
call :PRINT_TOK "decoder" "(def=auto)"  TOK_DECODER
call :PRINT_TOK "chkenc"  "(def=true)"  TOK_CHKENC
call :PRINT_TOK "seek"    "(optional)"  TOK_SEEK
echo.
echo Example: %COMMAND% ^| %UL%encoder%NO% ^| %UL%audio%NO%   ^| %UL%quality%NO% ^| %UL%crop%NO%    ^| %UL%filter%NO%  ^| %UL%mode%NO%    ^| %UL%decoder%NO% ^| %UL%chkenc%NO%  ^|
echo Example: %COMMAND% ^| hevc    ^| ac3     ^|         ^|         ^|         ^|         ^|         ^|         ^|
echo Example: %COMMAND% ^| hevc    ^| ac3     ^| auto    ^| auto    ^|         ^|         ^|         ^|         ^|
echo Example: %COMMAND% ^| hevc    ^| copy    ^| auto    ^| 1080    ^| ushrp   ^|         ^|         ^|         ^|
echo Example: %COMMAND% ^| hevc    ^| copy    ^| hq      ^| 1080    ^| gauss   ^|         ^| sw      ^| true    ^|
echo Example: %COMMAND% ^| hevc    ^| copy    ^| def     ^| none    ^| none    ^| none    ^| sw      ^| false   ^|
echo.
echo Example: %COMMAND% %EXAMPLE_PARAMS%
echo Example: %COMMAND% %EXAMPLE_PARAMS2%
echo Example: %COMMAND% %EXAMPLE_PARAMS3%
echo Example: %COMMAND% %EXAMPLE_PARAMS4%

endlocal
goto :END

:SETESC
for /f "usebackq delims=" %%A in (`echo prompt $E^| cmd`) do set "ESC=%%A"
set "UL=%ESC%[4m"
set "NO=%ESC%[24m"
exit /b

:SETTOKEN
set "TOK_ENCODER=def hevc he10 h264 av1 av10"
set "TOK_AUDIO=copy copy1 copy2 copy12 copy23 ac3 aac aacs eac3"
set "TOK_QUALITY=def auto hq uhq lq ulq"
set "TOK_CROP=none auto 43 169 696 752 768 800 804 808 812 816 872 920 960 1012 1024 1036 1040 720 720p 720f 1080 1080p 1080f 2160 2160p 2160f 1440 1440f 1348 1408 1420 1480 1500 1620 1764 1772 1780 1788 1792 1800 h464 h536 h540 h544 h580 h640 h692 h960 h988 h1080 h1196 c1 c2 c3 c4 c5 c6"
set "TOK_FILTER=none text reverb deblock edgelevel smooth smooth31 smooth63 nlmeans gauss gauss5 median largemedian bm3d sharp denoise denoisehq artifact artifacthq superres superreshq ushrp ushrpdenoise ushrpdenoisehq ushrpartifact ushrpartifacthq log f1 f2 f3 f4 f5 f6"
set "TOK_MODE=none deint yadif yadifbob ivtc double 23fps 25fps 30fps 60fps 29fps 59fps tweak brighter darker lighter vintage linear HDRtoSDR HDRtoSDRR HDRtoSDRM HDRtoSDRH dv dolby-vision"
set "TOK_DECODER=def hw cuda cuvid vp8 vp9 vpx sw mpeg2 auto"
set "TOK_CHKENC=def true false"
set "TOK_SEEK=seek=<hh:mm:ss.ms>"
exit /b

:NOP
exit /b

:ENSURE_DIR
if not exist "%~1" md "%~1"
exit /b

:DEBUG
setlocal EnableDelayedExpansion
set "DBG_MSG=%*"
echo [DEBUG] !DBG_MSG!
endlocal & exit /b

:END
exit /b 0

#PS_RUN_PROBE_BEGIN#
param(
    [Parameter(Position=0, Mandatory=$true)]
    [string]$VideoFile,
    [Parameter(Mandatory=$true)]
    [string]$SetFile,
    [Parameter(Mandatory=$true)]
    [string]$StatusFile
)
$ExitCode = 0
$RejectReason = $null
function Write-Status ($Message) {
    $Timestamp = Get-Date -Format "HH:mm:ss"
    Add-Content -Path $StatusFile -Value "[$Timestamp] $Message"
}
function Get-Median {
    param([int[]]$Numbers)
    $Count = $Numbers.Count
    if ($Count -eq 0) { return 0 }
    $Sorted = $Numbers | Sort-Object
    if ($Count % 2 -eq 1) {
        return $Sorted[[math]::Floor($Count / 2)]
    } else {
        return [int](($Sorted[($Count / 2) - 1] + $Sorted[$Count / 2]) / 2)
    }
}
function Set-Reject ($Reason) {
    Write-Status "REJECTED: $Reason"
    "SET NVEnc_Reject=$Reason" | Out-File -Encoding ASCII $SetFile
    "SET PROBE_REJECT=$Reason" | Out-File -Encoding ASCII $SetFile -Append
    exit 8
}
$ffmpegCmd = (get-command ffmpeg.exe).source
$ffprobeCmd = (get-command ffprobe.exe).source
# --- strict whitelist tables: snapping only, never free crop --------------
# Full-HD container (source width >= 1600 or height >= 1000)
$StandardResolutions1080 = @{
    384 = @{ Crop="0:192:0:192"; Res="1920x696" }
    328 = @{ Crop="0:164:0:164"; Res="1920x752" }
    312 = @{ Crop="0:156:0:156"; Res="1920x768" }
    280 = @{ Crop="0:140:0:140"; Res="1920x800" }
    276 = @{ Crop="0:138:0:138"; Res="1920x804" }
    272 = @{ Crop="0:136:0:136"; Res="1920x808" }
    268 = @{ Crop="0:134:0:134"; Res="1920x812" }
    264 = @{ Crop="0:132:0:132"; Res="1920x816" }
    208 = @{ Crop="0:104:0:104"; Res="1920x872" }
    160 = @{ Crop="0:80:0:80";   Res="1920x920" }
    120 = @{ Crop="0:60:0:60";   Res="1920x960" }
     68 = @{ Crop="0:34:0:34";   Res="1920x1012" }
     56 = @{ Crop="0:28:0:28";   Res="1920x1024" }
     44 = @{ Crop="0:22:0:22";   Res="1920x1036" }
     40 = @{ Crop="0:20:0:20";   Res="1920x1040" }
      0 = @{ Crop="0:0:0:0";     Res="1920x1080" }
}
$StandardWidths1080 = @(1800,1792,1788,1780,1772,1764,1500,1620,1480,1440,1420,1408,1348)
# HD container (1280x720 basis); mod8/mod4-preferred values only
$StandardResolutions720 = @{
      0 = @{ Crop="0:0:0:0";     Res="1280x720" }
     28 = @{ Crop="0:14:0:14";   Res="1280x692" }
     80 = @{ Crop="0:40:0:40";   Res="1280x640" }
    140 = @{ Crop="0:70:0:70";   Res="1280x580" }
    176 = @{ Crop="0:88:0:88";   Res="1280x544" }
    184 = @{ Crop="0:92:0:92";   Res="1280x536" }
    256 = @{ Crop="0:128:0:128"; Res="1280x464" }
}
$StandardWidths720 = @(1196,1080,988,960)
# snap window: never cut more than 4px into the picture, tolerate up to 8px bars left
$SnapOver  = 4
$SnapUnder = 8
$ProbeTimes = @()
$CropResults = @()
# --- 1) resolution, SAR and minimum size ---------------------------------
if (-not (Test-Path $VideoFile)) { $ExitCode = 1 }
if ($ExitCode -eq 0) {
    $VideoInfo = @(& $ffprobeCmd -v error -select_streams v:0 -show_entries stream=width,height,sample_aspect_ratio -of default=noprint_wrappers=1:nokey=1 $VideoFile 2>&1)
    $Dims = @($VideoInfo | Where-Object { $_ -match '^\d+$' })
    if ($Dims.Count -lt 2) {
        Set-Reject "could not read source resolution"
    } else {
        $OrigWidth  = [int]$Dims[0]
        $OrigHeight = [int]$Dims[1]
        if ((($OrigWidth % 2) -ne 0) -or (($OrigHeight % 2) -ne 0)) {
            $RejectReason = "odd source dimension (${OrigWidth}x${OrigHeight})"
        } elseif ($OrigWidth -lt 960 -or $OrigHeight -lt 464) {
            $RejectReason = "source too small (${OrigWidth}x${OrigHeight})"
        } else {
            $Sar = $VideoInfo | Where-Object { $_ -match '^\d+:\d+$' } | Select-Object -First 1
            if ($Sar -and ($Sar -notmatch '^(1:1|0:1)$')) {
                $SarTolerance = 0.005
                $SarRatio = 0.0
                $SarParts = $Sar -split ':'
                if ($SarParts.Count -eq 2 -and [double]$SarParts[1] -gt 0) {
                    $SarRatio = [double]$SarParts[0] / [double]$SarParts[1]
                }
                if (($SarRatio -lt (1 - $SarTolerance)) -or ($SarRatio -gt (1 + $SarTolerance))) {
                    $RejectReason = "anamorphic source (SAR $Sar) - manual crop required"
                }
            }
        }
    }
}
if ($ExitCode -eq 0 -and $RejectReason) {
    Set-Reject $RejectReason
}
# --- 2) relative probe positions (works for short clips and trailers) ----
if ($ExitCode -eq 0) {
    $Duration = 0.0
    $DurInfo = @(& $ffprobeCmd -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 $VideoFile 2>&1)
    foreach ($d in $DurInfo) {
        if ($d -match '^\d+(\.\d+)?$') {
            $Duration = [double]::Parse($d, [System.Globalization.CultureInfo]::InvariantCulture)
            break
        }
    }
    if ($Duration -gt 1.5) {
        foreach ($f in @(0.15,0.45,0.75)) {
            $t = [math]::Round($Duration * $f, 3)
            if ($t -gt ($Duration - 0.5)) { $t = [math]::Round($Duration - 0.5, 3) }
            if ($t -lt 0.2) { $t = 0.2 }
            $ProbeTimes += $t.ToString("0.000", [System.Globalization.CultureInfo]::InvariantCulture)
        }
    } else {
        $ProbeTimes = @("0.2","0.6","1.0")
    }
}
# --- 3) cropdetect at the three positions --------------------------------
if ($ExitCode -eq 0) {
    foreach ($Time in $ProbeTimes) {
        $out = & $ffmpegCmd -ss $Time -i $VideoFile -t 5 -vf "cropdetect=limit=20:round=2:reset=0" -f null - 2>&1
        $m = [regex]::Matches($out,"crop=(\d+:\d+:\d+:\d+)") | Select-Object -Last 1
        if ($m) {
            $c = ($m.Value -replace 'crop=','') -split ':'
            $W = [int]$c[0]; $H = [int]$c[1]; $X = [int]$c[2]; $Y = [int]$c[3]
            if ($W -lt ($OrigWidth * 0.5) -or $H -lt ($OrigHeight * 0.5)) {
                Write-Status "IGNORED: implausible crop window ${W}x${H} at ${Time}s"
            } else {
                $CropResults += [PSCustomObject]@{ W=$W; H=$H; X=$X; Y=$Y }
            }
        }
    }
    if ($CropResults.Count -eq 0) {
        Set-Reject "no cropdetect result at probe positions"
    }
}
# --- 4) evaluate: snap to whitelist or reject ----------------------------
if ($ExitCode -eq 0) {
    $W = Get-Median $CropResults.W
    $H = Get-Median $CropResults.H
    $X = Get-Median $CropResults.X
    $Y = Get-Median $CropResults.Y
    $CropL = [math]::Max(0, $X)
    $CropR = [math]::Max(0, $OrigWidth - $X - $W)
    $CropT = [math]::Max(0, $Y)
    $CropB = [math]::Max(0, $OrigHeight - $Y - $H)
    $TotalV = $CropT + $CropB
    $TotalH = $CropL + $CropR
    if ($TotalV -le 4 -and $TotalH -le 10) {
        # nothing (further) to crop - also covers natively cropped sources
        "SET NVEnc_Crop=0:0:0:0" | Out-File -Encoding ASCII $SetFile
        "SET NVEnc_Res=${OrigWidth}x${OrigHeight}" | Out-File -Encoding ASCII $SetFile -Append
        "SET PROBE_CROP_RECT=${OrigWidth}:${OrigHeight}:0:0" | Out-File -Encoding ASCII $SetFile -Append
        exit 0
    }
    if ($TotalV -gt 4 -and $TotalH -gt 10) {
        $RejectReason = "windowbox (V=$TotalV H=$TotalH) not supported"
    }
    if ($TotalV -gt 4 -and (-not $RejectReason)) {
        if ([math]::Abs($CropT - $CropB) -gt 10) {
            $RejectReason = "vertical asymmetry (T=$CropT B=$CropB)"
        } elseif ((($CropT -eq 0) -and ($CropB -gt 0)) -or (($CropB -eq 0) -and ($CropT -gt 0))) {
            $RejectReason = "one-sided vertical crop (T=$CropT B=$CropB)"
        }
    }
    if ($TotalH -gt 10 -and $TotalV -le 4 -and (-not $RejectReason)) {
        if ([math]::Abs($CropL - $CropR) -gt 2) {
            $RejectReason = "horizontal asymmetry (L=$CropL R=$CropR)"
        }
    }
    if ($RejectReason) {
        Set-Reject $RejectReason
    }
    $Use1080 = ($OrigWidth -ge 1600) -or ($OrigHeight -ge 1000)
    if ($TotalV -le 4) {
        # pillarbox: crop left/right, keep height
        $Table = if ($Use1080) { $StandardWidths1080 } else { $StandardWidths720 }
        $MeasuredW = $OrigWidth - $TotalH
        $BestW = @($Table | Sort-Object { [math]::Abs($_ - $MeasuredW) })[0]
        $Over  = $MeasuredW - $BestW
        $Under = $BestW - $MeasuredW
        if (($Over -gt $SnapOver) -or ($Under -gt $SnapUnder) -or ($BestW -ge ($OrigWidth - 4))) {
            $RejectReason = "no standard pillarbox width (measured ${MeasuredW}px, tolerance -${SnapOver}/+${SnapUnder})"
        } else {
            $Side = [int](($OrigWidth - $BestW) / 2)
            "SET NVEnc_Crop=${Side}:0:${Side}:0" | Out-File -Encoding ASCII $SetFile
            "SET NVEnc_Res=${BestW}x${OrigHeight}" | Out-File -Encoding ASCII $SetFile -Append
            "SET PROBE_CROP_RECT=${BestW}:${OrigHeight}:${Side}:0" | Out-File -Encoding ASCII $SetFile -Append
            exit 0
        }
    } else {
        # letterbox: crop top/bottom, keep width
        $Table = if ($Use1080) { $StandardResolutions1080 } else { $StandardResolutions720 }
        $Best = $Table.GetEnumerator() |
            Where-Object { $_.Key -gt 0 } |
            Sort-Object { [math]::Abs($_.Key - $TotalV) } |
            Select-Object -First 1
        if ($null -eq $Best) {
            $RejectReason = "no standard letterbox height (TotalV=${TotalV}px)"
        } else {
            $Over  = $Best.Key - $TotalV
            $Under = $TotalV - $Best.Key
            if (($Over -gt $SnapOver) -or ($Under -gt $SnapUnder)) {
                $RejectReason = "no standard letterbox height (TotalV=${TotalV}px, tolerance -${SnapOver}/+${SnapUnder})"
            } else {
                $TargetH = [int]$Best.Value.Res.Split('x')[1]
                $Top = [int](($OrigHeight - $TargetH) / 2)
                "SET NVEnc_Crop=0:${Top}:0:${Top}" | Out-File -Encoding ASCII $SetFile
                "SET NVEnc_Res=${OrigWidth}x${TargetH}" | Out-File -Encoding ASCII $SetFile -Append
                "SET PROBE_CROP_RECT=${OrigWidth}:${TargetH}:0:${Top}" | Out-File -Encoding ASCII $SetFile -Append
                exit 0
            }
        }
    }
    Set-Reject $RejectReason
}
exit $ExitCode

#PS_RUN_PROBE_END#

#PS_EDIT_TAGS_BEGIN#
param(
    [string]$VideoFile,
    [string]$SetFile
)
$ErrorActionPreference='Stop'
$j=& mkvmerge.exe -J "$VideoFile" | ConvertFrom-Json
$actions=@()
function IsPureLang($n){
    if([string]::IsNullOrWhiteSpace($n)){return $false}
    $n -match '^(?i)(Deutsch|Englisch|German|English|French|Stereo|Surround)$'
}
function IsFullWord($n){
    $n -match '^(?i)full$'
}
function NormalizeName($n){
    if([string]::IsNullOrWhiteSpace($n)){return $null}
    if($n -match '(?i)sdh'){ return 'SDH' }
    if($n -match '(?i)forced'){ return 'Forced' }
    return $null
}
$audioGer=@()
foreach($t in $j.tracks){
    if($t.type -eq 'audio' -and $t.properties.language -match '^(?i)(ger|deu)$'){
        $audioGer+=$t
    }
}
$defaultAudioNum=$null
if($audioGer.Count -gt 0){
    $defaultAudioNum=$audioGer[0].properties.number
}
$forcedDone = $false
foreach($t in $j.tracks){
    $num=$t.properties.number
    $type=$t.type
    $name=$t.properties.track_name
    if($type -eq 'video'){
        $actions+="--edit track:$num --set language=und --set flag-default=0 --set flag-forced=0 --delete name"
        continue
    }
    if($type -eq 'audio'){
        $actions+="--edit track:$num --set flag-forced=0"
        if($num -eq $defaultAudioNum){
            $actions+="--edit track:$num --set flag-default=1"
        }else{
            $actions+="--edit track:$num --set flag-default=0"
        }
        if(-not [string]::IsNullOrWhiteSpace($name)){
            $normalizedName = NormalizeName $name
            if($null -ne $normalizedName){
                $actions+="--edit track:$num --set name=$normalizedName"
            }elseif(IsPureLang $name){
                $actions+="--edit track:$num --delete name"
            }elseif(IsFullWord $name){
                $actions+="--edit track:$num --delete name"
            }
        }
        continue
    }
    if($type -eq 'subtitles'){
        $isForced = $false
        if($t.properties.forced_track -eq $true){ $isForced = $true }
        if($name -match '(?i)forced'){ $isForced = $true }
    
        if($isForced){
            if(-not $forcedDone){
                $actions+="--edit track:$num --set flag-default=1 --set flag-forced=1"
                $forcedDone = $true
            } else {
                $actions+="--edit track:$num --set flag-default=0 --set flag-forced=1"
            }
        } else {
            $actions+="--edit track:$num --set flag-default=0 --set flag-forced=0"
        }
        if(-not [string]::IsNullOrWhiteSpace($name)){
            $normalizedName = NormalizeName $name
            if($null -ne $normalizedName){
                $actions+="--edit track:$num --set name=$normalizedName"
            }elseif(IsPureLang $name){
                $actions+="--edit track:$num --delete name"
            }elseif(IsFullWord $name){
                $actions+="--edit track:$num --delete name"
            }
        }
        continue
    }
}
[System.IO.File]::WriteAllText($SetFile, "SET EDIT_ACTIONS=$($actions -join ' ')", [System.Text.Encoding]::ASCII)
#PS_EDIT_TAGS_END#

#PS_AUDIO_PRECHECK_BEGIN#
param(
    [Parameter(Mandatory=$true)][ValidateSet('pre','verify')][string]$Action,
    [Parameter(Mandatory=$true)][string]$VideoFile,
    [string]$AudioMode = '',
    [string]$AudioToken = '',
    [string]$FixedFile = '',
    [string]$ThresholdMs = '1000',
    [string]$ResultFile = '',
    [string]$OutputFile = '',
    [string]$SkipDuration = '0'
)
$ErrorActionPreference = 'Stop'
$Inv = [System.Globalization.CultureInfo]::InvariantCulture
$script:ResultLines = @()

function Clean-Value([string]$Value) {
    if ($null -eq $Value) { return '' }
    return (('' + $Value) -replace '["\r\n]', ' ').Trim()
}
function Add-Result([string]$Name, [string]$Value) {
    $script:ResultLines += ('SET "' + $Name + '=' + (Clean-Value $Value) + '"')
}
function Save-Result {
    if ($ResultFile) {
        $enc = New-Object System.Text.ASCIIEncoding
        [System.IO.File]::WriteAllLines($ResultFile, $script:ResultLines, $enc)
    }
}
function Get-StreamList([string]$Path) {
    $raw = (& ffprobe.exe -v error -show_streams -of json -- $Path 2>$null | Out-String)
    if (-not $raw -or -not $raw.Trim()) { return @() }
    $j = $raw | ConvertFrom-Json
    return @($j.streams)
}
function Get-FirstPts([string]$Path, [string]$Spec) {
    $out = @(& ffprobe.exe -v error -select_streams $Spec -read_intervals '0%+#1' -show_entries packet=pts_time -of csv=p=0 -- $Path 2>$null)
    foreach ($x in $out) {
        $t = ('' + $x).Trim()
        if ($t -match '^-?\d+(\.\d+)?$') {
            return [double]::Parse($t, $Inv)
        }
    }
    return $null
}
function Get-Lang($Stream) {
    $l = ''
    if ($null -ne $Stream.tags -and $null -ne $Stream.tags.language) { $l = '' + $Stream.tags.language }
    return $l.Trim().ToLowerInvariant()
}
function Canon-Lang([string]$Lang) {
    $l = ('' + $Lang).Trim().ToLowerInvariant()
    if ($l -eq 'ger' -or $l -eq 'deu') { return 'ger' }
    if ($l -eq '') { return 'und' }
    return $l
}
function Get-Duration([string]$Path) {
    $out = @(& ffprobe.exe -v error -show_entries format=duration -of default=nw=1:nk=1 -- $Path 2>$null)
    foreach ($x in $out) {
        $t = ('' + $x).Trim()
        if ($t -match '^\d+(\.\d+)?$') {
            return [double]::Parse($t, $Inv)
        }
    }
    return $null
}
function Set-PreResult([string]$Act, [int]$DelayMs, [string]$Lang, [int]$GermanCount, [string]$Reason) {
    $script:ResultLines = @()
    Add-Result 'AUDIO_PRE_ACTION' $Act
    Add-Result 'AUDIO_PRE_DELAY_MS' ('' + $DelayMs)
    Add-Result 'AUDIO_PRE_LANG' $Lang
    Add-Result 'AUDIO_PRE_GERMAN_COUNT' ('' + $GermanCount)
    Add-Result 'AUDIO_PRE_REASON' $Reason
}
function Set-VerifyResult([string]$Status, [string]$Reason) {
    $script:ResultLines = @()
    Add-Result 'AUDIO_VERIFY_STATUS' $Status
    Add-Result 'AUDIO_VERIFY_REASON' $Reason
}
function Invoke-Precheck {
    $streams = Get-StreamList $VideoFile
    if ($streams.Count -eq 0) {
        Set-PreResult 'ERROR' 0 '' 0 'could not read source streams'
        return
    }
    $audio = @($streams | Where-Object { $_.codec_type -eq 'audio' })
    if ($audio.Count -eq 0) {
        Set-PreResult 'OK' 0 '' 0 ''
        return
    }
    $first = $audio[0]
    $lang = Get-Lang $first
    if ($lang -ne 'ger' -and $lang -ne 'deu') {
        Set-PreResult 'OK' 0 $lang 0 ''
        return
    }
    $germanCount = 0
    foreach ($a in $audio) {
        $l = Get-Lang $a
        if ($l -eq 'ger' -or $l -eq 'deu') { $germanCount += 1 }
    }
    $vpts = Get-FirstPts $VideoFile 'v:0'
    $apts = Get-FirstPts $VideoFile 'a:0'
    if ($null -eq $vpts -or $null -eq $apts) {
        Set-PreResult 'ERROR' 0 $lang $germanCount 'could not read first packet timestamps'
        return
    }
    $delayMs = [int][math]::Round((($apts - $vpts) * 1000.0))
    if ($delayMs -le [int]$ThresholdMs) {
        Set-PreResult 'OK' $delayMs $lang $germanCount ''
        return
    }
    if ($germanCount -gt 1) {
        Set-PreResult 'MOVE_CHECK' $delayMs $lang $germanCount ('first audio is ' + $lang + ' and delayed by ' + $delayMs + ' ms; multiple GER/DEU audio tracks present')
        return
    }
    if ($AudioMode -match '^copy') {
        Set-PreResult 'WARN_COPY' $delayMs $lang $germanCount ('first audio is ' + $lang + ' and delayed by ' + $delayMs + ' ms; audio mode ' + $AudioMode + ' is copy-only')
        return
    }
    $escChar = [string][char]27
    Write-Host ($escChar + '[93mWARNING: First audio track (' + $lang + ') starts ' + $delayMs + ' ms after video - normalizing with leading silence.' + $escChar + '[0m')
    $mode = $AudioMode.ToLowerInvariant()
    $channels = 0
    try { $channels = [int]$first.channels } catch { $channels = 0 }
    $ffargs = @('-hide_banner', '-v', 'error', '-y', '-i', $VideoFile, '-map', '0', '-c', 'copy')
    if ($mode -eq 'ac3') {
        $br = '192k'
        if ($channels -gt 2) { $br = '384k' }
        $ffargs += @('-c:a:0', 'ac3', '-b:a:0', $br)
        if ($channels -gt 6) { $ffargs += @('-ac:a:0', '6') }
    } elseif ($mode -eq 'aac') {
        $br = '128k'
        if ($channels -gt 2) { $br = '256k' }
        $ffargs += @('-c:a:0', 'aac', '-b:a:0', $br)
    } elseif ($mode -eq 'aacs') {
        $ffargs += @('-c:a:0', 'aac', '-b:a:0', '128k', '-ac:a:0', '2')
    } elseif ($mode -eq 'eac3') {
        $br = '320k'
        if ($channels -gt 2) { $br = '640k' }
        $ffargs += @('-c:a:0', 'eac3', '-b:a:0', $br)
    } else {
        Set-PreResult 'ERROR' $delayMs $lang $germanCount ('unsupported audio mode ' + $AudioMode + ' for normalization')
        return
    }
    $ffargs += @('-filter:a:0', 'aresample=async=1:first_pts=0', '-map_metadata', '0', '-map_chapters', '0', $FixedFile)
    if (Test-Path -LiteralPath $FixedFile) { Remove-Item -LiteralPath $FixedFile -Force -ErrorAction SilentlyContinue }
    $ffout = (& ffmpeg.exe @ffargs 2>&1 | Out-String)
    $rc = $LASTEXITCODE
    if ($rc -ne 0 -or -not (Test-Path -LiteralPath $FixedFile)) {
        if (Test-Path -LiteralPath $FixedFile) { Remove-Item -LiteralPath $FixedFile -Force -ErrorAction SilentlyContinue }
        Set-PreResult 'ERROR' $delayMs $lang $germanCount ('normalization ffmpeg failed rc ' + $rc)
        return
    }
    try {
        $fstreams = Get-StreamList $FixedFile
        $faudio = @($fstreams | Where-Object { $_.codec_type -eq 'audio' })
        $fpts = Get-FirstPts $FixedFile 'a:0'
        if (($fstreams.Count -ne $streams.Count) -or ($faudio.Count -ne $audio.Count) -or ($null -eq $fpts) -or ($fpts -gt 0.1)) {
            Remove-Item -LiteralPath $FixedFile -Force -ErrorAction SilentlyContinue
            Set-PreResult 'ERROR' $delayMs $lang $germanCount 'normalized temp file failed validation'
            return
        }
    } catch {
        if (Test-Path -LiteralPath $FixedFile) { Remove-Item -LiteralPath $FixedFile -Force -ErrorAction SilentlyContinue }
        Set-PreResult 'ERROR' $delayMs $lang $germanCount 'normalized temp file failed validation'
        return
    }
    Set-PreResult 'FIXED' $delayMs $lang $germanCount ('normalized first audio track with leading silence')
}
function Invoke-Verify {
    if (-not (Test-Path -LiteralPath $VideoFile)) { Set-VerifyResult 'ERROR' 'source file missing'; return }
    if (-not (Test-Path -LiteralPath $OutputFile)) { Set-VerifyResult 'ERROR' 'output file missing'; return }
    $srcStreams = Get-StreamList $VideoFile
    $outStreams = Get-StreamList $OutputFile
    $sa = @($srcStreams | Where-Object { $_.codec_type -eq 'audio' })
    $oa = @($outStreams | Where-Object { $_.codec_type -eq 'audio' })
    $tok = ('' + $AudioToken).Trim().ToLowerInvariant()
    $expected = @($sa)
    if ($tok -eq 'copy1') {
        $expected = @()
        if ($sa.Count -ge 1) { $expected = @($sa[0]) }
    } elseif ($tok -eq 'copy2') {
        $expected = @()
        if ($sa.Count -ge 2) { $expected = @($sa[1]) }
    } elseif ($tok -eq 'copy12') {
        $expected = @()
        if ($sa.Count -ge 1) { $expected += $sa[0] }
        if ($sa.Count -ge 2) { $expected += $sa[1] }
    } elseif ($tok -eq 'copy23') {
        $expected = @()
        if ($sa.Count -ge 2) { $expected += $sa[1] }
        if ($sa.Count -ge 3) { $expected += $sa[2] }
    }
    if ($expected.Count -ne $oa.Count) {
        Set-VerifyResult 'FAIL' ('audio track count source=' + $expected.Count + ' output=' + $oa.Count)
        return
    }
    $srcLangs = @()
    foreach ($s in $expected) { $srcLangs += (Canon-Lang (Get-Lang $s)) }
    $outLangs = @()
    foreach ($s in $oa) { $outLangs += (Canon-Lang (Get-Lang $s)) }
    if (($srcLangs -join ',') -ne ($outLangs -join ',')) {
        Set-VerifyResult 'FAIL' ('audio languages differ source=' + ($srcLangs -join ',') + ' output=' + ($outLangs -join ','))
        return
    }
    if ($SkipDuration -ne '1') {
        $sd = Get-Duration $VideoFile
        $od = Get-Duration $OutputFile
        if ($null -ne $sd -and $null -ne $od -and $sd -gt 0 -and $od -gt 0) {
            $tol = [math]::Max(5.0, ($sd * 0.002))
            if ([math]::Abs($od - $sd) -gt $tol) {
                Set-VerifyResult 'FAIL' ('duration differs source=' + [math]::Round($sd, 1) + 's output=' + [math]::Round($od, 1) + 's')
                return
            }
        }
    }
    Set-VerifyResult 'OK' ''
}

try {
    if ($Action -eq 'pre') {
        Invoke-Precheck
    } else {
        Invoke-Verify
    }
} catch {
    if ($Action -eq 'pre') {
        Set-PreResult 'ERROR' 0 '' 0 ('audio precheck exception: ' + $_.Exception.Message)
    } else {
        Set-VerifyResult 'ERROR' ('audio verification exception: ' + $_.Exception.Message)
    }
}
Save-Result
exit 0
#PS_AUDIO_PRECHECK_END#
