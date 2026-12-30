FROM debian:trixie-slim
RUN apt-get update -qq && apt-get install -y --no-install-recommends g++ g++-aarch64-linux-gnu qtbase5-dev qtbase5-private-dev >/dev/null 2>&1
RUN mkdir /arm && cd /arm && dpkg --add-architecture arm64 && apt-get update -qq && apt-get download libqt5gui5t64:arm64 libqt5core5t64:arm64 && for f in *.deb; do dpkg-deb -x $f .; done
