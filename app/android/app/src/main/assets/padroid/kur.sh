#!/bin/bash
# Padroid: Debian 13 içine Lomiri (Ubuntu Phone arayüzü) kurar. Yarıda kalırsa yeniden çalıştırılabilir.
# "PADROID <yüzde> <ileti>" satırlarını uygulama ilerleme çubuğuna çevirir.
set -e
export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8
adim() { echo "PADROID $*"; }
. /etc/os-release
[ "$VERSION_ID" = 13 ] || { echo "Debian 13 gerekiyor, bulunan: $PRETTY_NAME"; exit 3; }

adim 5 "Paket listesi alınıyor..."
# PRoot'ta hizmet başlatılamaz; paketlerin denemesi kurulumu bozmasın.
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; chmod 755 /usr/sbin/policy-rc.d
APT="apt-get -y -o APT::Sandbox::User=root -o Acquire::Retries=5 -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
dpkg --configure -a || true
$APT update

PAKETLER="locales tzdata dbus dbus-daemon accountsservice python3-dbus python3-gi libglib2.0-bin x11-utils procps
  lomiri mir-platform-graphics-x mir-platform-rendering-egl-generic qtwayland5 libgl1-mesa-dri libegl-mesa0
  lomiri-keyboard lomiri-keyboard-turkish lomiri-keyboard-english lomiri-keyboard-emoji lomiri-url-dispatcher suru-icon-theme fonts-noto-core fonts-noto-mono fonts-dejavu-core fonts-noto-color-emoji
  ayatana-indicator-datetime lomiri-indicator-datetime ayatana-indicator-sound ayatana-indicator-power ayatana-indicator-session ayatana-indicator-display ayatana-indicator-messages
  lomiri-terminal-app lomiri-system-settings lomiri-calculator-app lomiri-clock-app lomiri-calendar-app lomiri-gallery-app lomiri-filemanager-app lomiri-music-app morph-browser"
VAR=
for p in $PAKETLER; do
  apt-cache show "$p" >/dev/null 2>&1 && VAR="$VAR $p" || echo "atlandı (depoda yok): $p"
done
adim 15 "Lomiri paketleri indiriliyor..."
$APT install --no-install-recommends --download-only $VAR
adim 55 "Lomiri kuruluyor..."
$APT install --no-install-recommends $VAR

adim 92 "Türkçe ayarlanıyor..."
sed -i 's/^# *\(tr_TR.UTF-8 UTF-8\)/\1/; s/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
locale-gen
$APT clean
command -v lomiri >/dev/null
adim 100 "Ubuntu Phone hazır"
