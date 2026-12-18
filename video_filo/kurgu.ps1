# Lastikciyiz "Filonuz icin %2 ek iskonto" Reels kurgusu (20 sn, 1080x1920)
param(
  [Parameter(Mandatory=$true)][string]$Kamyon,
  [Parameter(Mandatory=$true)][string]$Traktor,
  [Parameter(Mandatory=$true)][string]$Forklift,
  [Parameter(Mandatory=$true)][string]$Ofis,
  [Parameter(Mandatory=$true)][string]$Ses,
  [Parameter(Mandatory=$true)][string]$Cikti
)
$ErrorActionPreference='Stop'
if(Test-Path $Cikti){ throw "Cikti zaten var, uzerine yazilmaz: $Cikti" }
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$raw='https://raw.githubusercontent.com/lastikciyizresmi-sys/lastikciyiz-medya/gorsel50-2026-12/'
foreach($f in 'logo_overlay.png','etiket_1.png','etiket_2.png','etiket_3.png','etiket_4.png','kapanis_karti.png'){
  if(-not (Test-Path "$dir\$f")){ Invoke-WebRequest -UseBasicParsing "${raw}video_filo/$f" -OutFile "$dir\$f" }
}
if(-not (Test-Path "$dir\muzik_hizmetler_25s.wav")){ Invoke-WebRequest -UseBasicParsing "${raw}video_siparis/muzik_hizmetler_25s.wav" -OutFile "$dir\muzik_hizmetler_25s.wav" }
$ic=[cultureinfo]::InvariantCulture
# --- Seslendirme: 5 cumle (Koda sesinde olculen araliklar) ---
$parts=@(@(0.0,2.21),@(2.45,6.83),@(7.07,9.75),@(10.19,14.17),@(14.61,16.2))
$yer=@(0.3,2.7,7.2,10.2,14.8)
$af=''; $labels=''
for($i=0;$i -lt 5;$i++){
  $ms=[int]($yer[$i]*1000)
  $af += "[10:a]atrim=start=$($parts[$i][0].ToString($ic)):end=$($parts[$i][1].ToString($ic)),asetpts=PTS-STARTPTS,adelay=$ms|$ms[v$i];"
  $labels += "[v$i]"
}
$af += "$($labels)amix=inputs=5:normalize=0,volume=1.0,apad=whole_dur=20[vo];"
$af += "[11:a]atrim=0:20,volume=0.16,afade=t=out:st=18.3:d=1.7[mu];[vo][mu]amix=inputs=2:normalize=0,alimiter=limit=0.95[aout]"
# --- Goruntu ---
$n='scale=1080:1920:force_original_aspect_ratio=increase:flags=lanczos,crop=1080:1920,fps=30,setsar=1,format=yuv420p'
$vf = "[0:v]trim=start=0:duration=4.0,setpts=PTS-STARTPTS,$n[c1];"
$vf += "[1:v]trim=start=0.2:duration=3.6,setpts=PTS-STARTPTS,$n[c2];"
$vf += "[2:v]trim=start=0.2:duration=3.6,setpts=PTS-STARTPTS,$n[c3];"
$vf += "[3:v]trim=start=0:duration=4.0,setpts=PTS-STARTPTS,$n[c4];"
$vf += "[4:v]trim=duration=6,setpts=PTS-STARTPTS,$n[c5];"
$vf += "[c1][c2]xfade=transition=fade:duration=0.3:offset=3.7[x1];[x1][c3]xfade=transition=fade:duration=0.3:offset=7.0[x2];[x2][c4]xfade=transition=fade:duration=0.3:offset=10.3[x3];[x3][c5]xfade=transition=fade:duration=0.3:offset=14.0[x4];"
$vf += "[x4][5:v]overlay=0:0:enable='lt(t,14.0)'[o0];"
$vf += "[o0][6:v]overlay=0:0:enable='between(t,0.4,3.5)'[o1];[o1][7:v]overlay=0:0:enable='between(t,3.9,6.8)'[o2];[o2][8:v]overlay=0:0:enable='between(t,7.2,10.1)'[o3];[o3][9:v]overlay=0:0:enable='between(t,10.5,13.8)',trim=duration=20,format=yuv420p[vout];"
$fc = $vf + $af
& ffmpeg -y -hide_banner -loglevel error `
  -i $Kamyon -i $Traktor -i $Forklift -i $Ofis `
  -loop 1 -framerate 30 -t 6 -i "$dir\kapanis_karti.png" `
  -loop 1 -framerate 30 -t 20 -i "$dir\logo_overlay.png" `
  -loop 1 -framerate 30 -t 20 -i "$dir\etiket_1.png" -loop 1 -framerate 30 -t 20 -i "$dir\etiket_2.png" `
  -loop 1 -framerate 30 -t 20 -i "$dir\etiket_3.png" -loop 1 -framerate 30 -t 20 -i "$dir\etiket_4.png" `
  -i $Ses -i "$dir\muzik_hizmetler_25s.wav" `
  -filter_complex $fc -map "[vout]" -map "[aout]" -t 20 `
  -c:v libx264 -preset slow -b:v 8M -maxrate 10M -bufsize 16M -profile:v high -pix_fmt yuv420p `
  -c:a aac -b:a 192k -ar 48000 -movflags +faststart $Cikti
if($LASTEXITCODE -ne 0){ throw "ffmpeg hata verdi" }
& ffprobe -v error -show_entries format=duration,size -of compact $Cikti
