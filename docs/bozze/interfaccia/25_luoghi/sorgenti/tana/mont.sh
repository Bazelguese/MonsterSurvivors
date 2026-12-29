f(){ echo "[$1:v]format=rgba,fade=in:st=$2:d=0.22:alpha=1,fade=out:st=$3:d=0.18:alpha=1[$4]"; }
ffmpeg -v error -y -ss 7.97 -t 16.75 -i film.avi -loop 1 -framerate 30 -t 17 -i ovA.png -loop 1 -framerate 30 -t 17 -i ovB.png -loop 1 -framerate 30 -t 17 -i ovA.png -filter_complex "$(f 1 3.0 7.65 a);$(f 2 9.0 13.65 b);$(f 3 14.95 15.6 c);[0:v][a]overlay[x];[x][b]overlay[y];[y][c]overlay,format=yuv420p" -an -c:v libx264 -crf 20 -preset fast tana_bozza.mp4
ffmpeg -v error -y -ss 6 -i tana_bozza.mp4 -frames:v 1 -q:v 2 bozza_A.jpg; ffmpeg -v error -y -ss 12 -i tana_bozza.mp4 -frames:v 1 -q:v 2 bozza_B.jpg
ffmpeg -v error -y -i tana_bozza.mp4 -vf "select='not(mod(n,8))*(between(n,60,100)+between(n,230,280)+between(n,410,500))',scale=480:-1,tile=4x6" -vsync 0 -frames:v 1 cs.png
