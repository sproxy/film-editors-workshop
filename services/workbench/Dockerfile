FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y         ffmpeg         mediainfo         exiftool         mkvtoolnix         gpac         imagemagick         hashdeep         rclone         jq         parallel         python3 python3-pip         fonts-dejavu         && rm -rf /var/lib/apt/lists/*

RUN pip3 install --no-cache-dir opentimelineio

WORKDIR /media
CMD ["/bin/bash"]
