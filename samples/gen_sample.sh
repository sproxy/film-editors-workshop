\
    #!/usr/bin/env bash
    set -euo pipefail

    # Generate synthetic media inside the workbench container so host doesn't need ffmpeg
    INBOX="./volumes/media/inbox"
    mkdir -p "$INBOX"

    # 1) Create a slate (1080p) with drawtext
    docker compose run --rm workbench bash -lc '
    set -e
    mkdir -p /media/inbox
    ffmpeg -y -f lavfi -t 2 -i color=c=black:s=1920x1080:r=23.976 \
      -vf "drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf:text='\''FILM EDITORS WORKSHOP'\''\:x=(w-tw)/2:y=(h/2-80):fontsize=72:fontcolor=white, \
           drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf:text='\''Sample Reel 001'\''\:x=(w-tw)/2:y=(h/2+20):fontsize=36:fontcolor=white, \
           drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf:text='\''fps: 23.976 | audio: 1kHz | tc: 01:00:00:00'\''\:x=(w-tw)/2:y=(h/2+80):fontsize=32:fontcolor=white" \
      -c:v libx264 -crf 18 -preset veryfast -pix_fmt yuv420p /media/inbox/slate_2s.mp4
    '

    # 2) Create 8s SMPTE bars + 1kHz tone
    docker compose run --rm workbench bash -lc '
    set -e
    ffmpeg -y -f lavfi -t 8 -i "smptebars=size=1920x1080:rate=23.976" \
      -f lavfi -t 8 -i "sine=frequency=1000:sample_rate=48000" \
      -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p \
      -c:a aac -b:a 192k /media/inbox/bars_8s.mp4
    '

    # 3) Concatenate slate + bars -> sample_10s.mp4
    docker compose run --rm workbench bash -lc '
    set -e
    printf "file '\''/media/inbox/slate_2s.mp4'\''\nfile '\''/media/inbox/bars_8s.mp4'\''\n" > /media/inbox/concat.txt
    ffmpeg -y -f concat -safe 0 -i /media/inbox/concat.txt \
      -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p \
      -c:a aac -b:a 192k /media/inbox/sample_10s.mp4
    rm -f /media/inbox/concat.txt /media/inbox/slate_2s.mp4 /media/inbox/bars_8s.mp4
    '

    # 4) Burn simple running time on sample_10s
    docker compose run --rm workbench bash -lc '
    set -e
    ffmpeg -y -i /media/inbox/sample_10s.mp4 \
      -vf "drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf:text='\''%{pts\\:hms}'\''\: x=w-tw-50: y=h-th-50: box=1: boxcolor=black@0.5: boxborderw=10: fontsize=48" \
      -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p \
      -c:a copy /media/inbox/sample_10s_tc.mp4
    mv /media/inbox/sample_10s_tc.mp4 /media/inbox/sample_10s.mp4
    '

    # 5) Tiny 4s alt clip (720p, 440Hz tone)
    docker compose run --rm workbench bash -lc '
    set -e
    ffmpeg -y -f lavfi -t 4 -i "testsrc=size=1280x720:rate=23.976" \
      -f lavfi -t 4 -i "sine=frequency=440:sample_rate=48000" \
      -c:v libx264 -preset veryfast -crf 20 -pix_fmt yuv420p \
      -c:a aac -b:a 128k /media/inbox/sample_4s.mp4
    '

    # 6) Drop a dummy SRT for comparison testing
    cp ./samples/sample.srt "$INBOX/sample_10s.srt"

    echo "✅ Samples generated in $INBOX"
