# Lastikciyiz "Siparisten kapiniza" Reels kurgusu (25 sn, 1080x1920)
param(
  [Parameter(Mandatory=$true)][string]$Telefon,
  [Parameter(Mandatory=$true)][string]$Depo,
  [Parameter(Mandatory=$true)][string]$Van,
  [Parameter(Mandatory=$true)][string]$Teslim,
  [Parameter(Mandatory=$true)][string]$Ses,
  [Parameter(Mandatory=$true)][string]$Cikti,
  [double]$TelefonBas=0.5, [double]$DepoBas=1.0, [double]$VanBas=1.0, [double]$TeslimBas=2.0
)
$ErrorActionPreference='Stop'
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$raw='https://raw.githubusercontent.com/lastikciyizresmi-sys/lastikciyiz-medya/gorsel50-2026-12/video_siparis/'
foreach($f in 'logo_overlay.png','etiket_1.png','etiket_2.png','etiket_3.png','etiket_4.png','kapanis_karti.png','muzik_hizmetler_25s.wav'){
  if(-not (Test-Path "$dir\$f")){ Invoke-WebRequest -UseBasicParsing "$raw$f" -OutFile "$dir\$f" }
}
# --- Seslendirme: cumle aralarini bul, 5 parcaya bol ---
$log = & ffmpeg -hide_banner -i $Ses -af "silencedetect=noise=-38dB:d=0.22" -f null - 2>&1 | Out-String
$dur = [double](& ffprobe -v error -show_entries format=duration -of csv=p=0 $Ses)
$gaps=@()
[regex]::Matches($log,'silence_start: ([\d\.]+)[\s\S]*?silence_end: ([\d\.]+)') | ForEach-Object {
  $s=[double]$_.Groups[1].Value; $e=[double]$_.Groups[2].Value
  if($s -gt 0.15 -and $e -lt ($dur-0.1)){ $gaps += ,@($s,$e) }
}
# en uzun 4 bosluk = 4 cumle sonu
$cut = $gaps | Sort-Object { -($_[1]-$_[0]) } | Select-Object -First 4 | Sort-Object { $_[0] }
$parts=@(); $prev=0.0
foreach($g in $cut){ $parts += ,@($prev, $g[0]+0.05); $prev=[Math]::Max($g[1]-0.08,0) }
$parts += ,@($prev,$dur)
$yer=@(0.35,4.45,9.15,14.35,20.15)
if($parts.Count -ne 5){ Write-Host "UYARI: 5 cumle bulunamadi ($($parts.Count)); ses 0.4 sn'den tek parça"; $parts=@(,@(0,$dur)); $yer=@(0.4) }
$af=''; $labels=''
for($i=0;$i -lt $parts.Count;$i++){
  $a=$parts[$i][0]; $b=$parts[$i][1]; $ms=[int]($yer[$i]*1000)
  $af += "[10:a]atrim=start=$($a.ToString([cultureinfo]::InvariantCulture)):end=$($b.ToString([cultureinfo]::InvariantCulture)),asetpts=PTS-STARTPTS,adelay=$ms|$ms[v$i];"
  $labels += "[v$i]"
  Write-Host ("Cumle {0}: {1:N2}-{2:N2} sn -> videoda {3} sn" -f ($i+1),$a,$b,$yer[$i])
}
$af += "$($labels)amix=inputs=$($parts.Count):normalize=0,volume=1.0,apad=whole_dur=25[vo];"
$af += "[11:a]atrim=0:25,volume=0.16,afade=t=out:st=23.3:d=1.7[mu];[vo][mu]amix=inputs=2:normalize=0,alimiter=limit=0.95[aout]"
# --- Goruntu ---
$n='scale=1080:1920:force_original_aspect_ratio=increase:flags=lanczos,crop=1080:1920,fps=30,setsar=1,format=yuv420p'
$ic=[cultureinfo]::InvariantCulture
$vf = "[0:v]trim=start=$($TelefonBas.ToString($ic)):duration=4.5,setpts=PTS-STARTPTS,$n[c1];"
$vf += "[1:v]trim=start=$($DepoBas.ToString($ic)):duration=5,setpts=PTS-STARTPTS,$n[c2];"
$vf += "[2:v]trim=start=$($VanBas.ToString($ic)):duration=5.5,setpts=PTS-STARTPTS,$n[c3];"
$vf += "[3:v]trim=start=$($TeslimBas.ToString($ic)):duration=6,setpts=PTS-STARTPTS,$n[c4];"
$vf += "[4:v]trim=duration=5.2,setpts=PTS-STARTPTS,$n,fade=t=in:st=0:d=0.01[c5];"
$vf += "[c1][c2]xfade=transition=fade:duration=0.3:offset=4.2[x1];[x1][c3]xfade=transition=fade:duration=0.3:offset=8.9[x2];[x2][c4]xfade=transition=fade:duration=0.3:offset=14.1[x3];[x3][c5]xfade=transition=fade:duration=0.3:offset=19.8[x4];"
$vf += "[x4][5:v]overlay=0:0:enable='lt(t,19.8)'[o0];"
$vf += "[o0][6:v]overlay=0:0:enable='between(t,0.4,4.0)'[o1];[o1][7:v]overlay=0:0:enable='between(t,4.5,8.7)'[o2];[o2][8:v]overlay=0:0:enable='between(t,9.2,13.9)'[o3];[o3][9:v]overlay=0:0:enable='between(t,14.4,19.6)',trim=duration=25,format=yuv420p[vout];"
$fc = $vf + $af
& ffmpeg -y -hide_banner -loglevel error `
  -i $Telefon -i $Depo -i $Van -i $Teslim `
  -loop 1 -framerate 30 -t 6 -i "$dir\kapanis_karti.png" `
  -loop 1 -framerate 30 -t 25 -i "$dir\logo_overlay.png" `
  -loop 1 -framerate 30 -t 25 -i "$dir\etiket_1.png" -loop 1 -framerate 30 -t 25 -i "$dir\etiket_2.png" `
  -loop 1 -framerate 30 -t 25 -i "$dir\etiket_3.png" -loop 1 -framerate 30 -t 25 -i "$dir\etiket_4.png" `
  -i $Ses -i "$dir\muzik_hizmetler_25s.wav" `
  -filter_complex $fc -map "[vout]" -map "[aout]" -t 25 `
  -c:v libx264 -preset slow -b:v 8M -maxrate 10M -bufsize 16M -profile:v high -pix_fmt yuv420p `
  -c:a aac -b:a 192k -ar 48000 -movflags +faststart $Cikti
if($LASTEXITCODE -ne 0){ throw "ffmpeg hata verdi" }
& ffprobe -v error -show_entries format=duration,size -of compact $Cikti
