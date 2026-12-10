FROM golang:1.24-alpine AS build
WORKDIR /src
COPY go.mod main.go index.html ./
RUN CGO_ENABLED=0 go build -ldflags="-s -w" -o /downloader .

FROM alpine:edge
# yt-dlp breaks whenever YouTube changes: rebuild without cache (or pull a
# fresh published image) to get a current version.
RUN apk add --no-cache ca-certificates ffmpeg rsgain yt-dlp
COPY --from=build /downloader /usr/local/bin/downloader
ENV MUSIC_DIR=/music YTDLP_PATH=/usr/bin/yt-dlp
EXPOSE 5000
ENTRYPOINT ["/usr/local/bin/downloader"]
