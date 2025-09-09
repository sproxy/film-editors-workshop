FROM ubuntu:22.04
RUN apt-get update && apt-get install -y ffmpeg && rm -rf /var/lib/apt/lists/*
WORKDIR /media
COPY proxy.sh /usr/local/bin/proxy.sh
RUN chmod +x /usr/local/bin/proxy.sh
ENTRYPOINT ["/usr/local/bin/proxy.sh"]
