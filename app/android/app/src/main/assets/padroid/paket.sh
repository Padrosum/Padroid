#!/bin/bash
# Padroid mağazası: paketleri Ubuntu Phone'un Debian'ına kurar.
# paket.sh kur|kaldir <paket...> | ara <ifade> | guncellenecek [yenile] | guncelle
set -e
export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8
APT="apt-get -y -o APT::Sandbox::User=root -o Acquire::Retries=3 -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
is=$1; shift
case $is in
  kur)
    dpkg --configure -a || true
    # Eski liste, depodan kalkmış sürümleri istetir.
    [ -n "$(find /var/lib/apt/lists -maxdepth 1 -name '*Packages*' -mtime -1 2>/dev/null | head -1)" ] || $APT update
    $APT --no-install-recommends install "$@" || { $APT update; $APT --fix-broken install; $APT --no-install-recommends install "$@"; }
    $APT clean ;;
  kaldir)
    if apt-get -s remove "$@" | grep -q '^Remv lomiri '; then echo "Bu paket Ubuntu Phone için gerekli"; exit 4; fi
    $APT remove "$@" ;;
  ara) apt-cache search --names-only "$1" ;;
  guncellenecek)
    [ "$1" != yenile ] || $APT update >/dev/null 2>&1 || true
    apt list --upgradable 2>/dev/null ;;
  guncelle) dpkg --configure -a || true; $APT upgrade; $APT clean ;;
esac
