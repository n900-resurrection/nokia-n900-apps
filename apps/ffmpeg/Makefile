# ffmpeg 9.0 (minimal build for the N900: MP4/Matroska/WebM input, H.264/AAC decoding, remux) for Maemo 5. Targets and conventions: ../../mk/app.mk
override APP     := ffmpeg
VERSION ?= 9.0.2
RUN_CMD := /usr/bin/ffmpeg -hide_banner -version | head -1
REV     ?= 1maemo3
# The community repository n900.h4ck1ng.me has an ffmpeg 0.5 from 2009 with the epoch 4: apt would call it newer than ours without a higher one.
EPOCH   := 5
include ../../mk/app.mk
