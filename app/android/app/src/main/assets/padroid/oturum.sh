#!/bin/bash
# Padroid: Lomiri (Ubuntu Phone arayüzü) oturumu. PRoot içindeki Debian'da, sahte root ile çalışır.
# systemd yoktur; onun yerine systemd1.py, göstergeler ve klavye buradan başlatılır.
K=/opt/padroid
export DISPLAY="${DISPLAY:-:0}" HOME=/root USER=root SHELL=/bin/bash LANG="${LANG:-C.UTF-8}"
export XDG_RUNTIME_DIR=/tmp/lomiri-run
rm -rf "$XDG_RUNTIME_DIR"; mkdir -p -m 700 "$XDG_RUNTIME_DIR"

# Kısa kenara 45 birim sığar (telefon düzeni).
read -r EN BOY < <(xdpyinfo | sed -n 's/^ *dimensions: *\([0-9]*\)x\([0-9]*\) .*/\1 \2/p' | head -1)
KISA=$(( EN < BOY ? EN : BOY ))
export GRID_UNIT_PX=$(( (KISA + 22) / 45 )); [ "$GRID_UNIT_PX" -ge 8 ] || GRID_UNIT_PX=8
export MIR_SERVER_X11_OUTPUT=${EN}x${BOY}
export MIR_SERVER_PLATFORM_DISPLAY_LIBS=mir:x11
echo "ekran ${EN}x${BOY}, birim $GRID_UNIT_PX"

export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe
unset MESA_LOADER_DRIVER_OVERRIDE VK_ICD_FILENAMES LIBGL_DRIVERS_PATH LD_PRELOAD
export QML_NO_TOUCH_COMPRESSION=1 QT_ENABLE_HIGHDPI_SCALING=0 QT_AUTO_SCREEN_SCALE_FACTOR=0 UITK_ICON_THEME=suru
export QT_IM_MODULE=maliit GTK_IM_MODULE=maliit MALIIT_FORCE_DBUS_CONNECTION=1 QT_WAYLAND_DISABLE_WINDOWDECORATION=1
export ALARM_BACKEND=memory LOMIRI_ORGANIZER_BACKEND=memory QTWEBENGINE_DISABLE_SANDBOX=1 NO_AT_BRIDGE=1
# Firefox'un kum havuzu PRoot'ta çalışmaz, sekmeler çöker.
export MOZ_DISABLE_CONTENT_SANDBOX=1 MOZ_DISABLE_GMP_SANDBOX=1 MOZ_DISABLE_RDD_SANDBOX=1 MOZ_DISABLE_SOCKET_PROCESS_SANDBOX=1
export MOZ_DISABLE_UTILITY_SANDBOX=1 MOZ_DISABLE_GPU_SANDBOX=1 MOZ_CRASHREPORTER_DISABLE=1
export WAYLAND_DISPLAY=wayland-0 XDG_CURRENT_DESKTOP=Lomiri XDG_SESSION_TYPE=wayland

if [ "$1" != ic ]; then
  # Lomiri aygıtı tanımazsa masaüstü sayar; uygulamalar pencerede açılır.
  sed -i '/^  default:/,/^  [a-z]*:$/{s/DeviceType: desktop/DeviceType: phone/;s/PrimaryOrientation: Landscape/PrimaryOrientation: Portrait/}' /etc/deviceinfo/default.yaml
  # Göstergeler TZ değişkenine değil sistem ayarına bakar.
  if [ -n "$TZ" ] && [ -f "/usr/share/zoneinfo/$TZ" ]; then
    ln -sf "/usr/share/zoneinfo/$TZ" /etc/localtime; echo "$TZ" > /etc/timezone
  fi
  mkdir -p /run/dbus; rm -f /run/dbus/pid /run/dbus/system_bus_socket
  dbus-daemon --system --nofork 2>/dev/null &
  for _ in $(seq 1 50); do [ -S /run/dbus/system_bus_socket ] && break; sleep 0.1; done
  python3 $K/saat.py &
  [ -x /usr/libexec/accounts-daemon ] && /usr/libexec/accounts-daemon >/dev/null 2>&1 &
  trap 'kill $(jobs -p) 2>/dev/null' EXIT TERM INT
  dbus-run-session --config-file=$K/oturum-bus.conf -- bash "$0" ic
  exit
fi

trap 'kill $(jobs -p) 2>/dev/null' EXIT TERM INT
adli() { gdbus call --session --dest org.freedesktop.DBus --object-path / --method org.freedesktop.DBus.NameHasOwner "$1" 2>/dev/null | grep -q true; }
# Telefon kipi: uygulamalar tam ekran, kenardan kaydırarak geçiş
gsettings set com.lomiri.Shell usage-mode Staged
# İlk açılışta Türkçe klavye; kullanıcının sonraki seçimine dokunulmaz.
if [ ! -e /root/.config/padroid-klavye ]; then
  gsettings set com.lomiri.keyboard.maliit enabled-languages "['tr', 'en', 'emoji']"
  gsettings set com.lomiri.keyboard.maliit active-language tr
  mkdir -p /root/.config; touch /root/.config/padroid-klavye
fi
# Uygulamalar Wayland'da açılır, Lomiri'nin kendisi değil.
QT_QPA_PLATFORM=wayland SDL_VIDEODRIVER=wayland MOZ_ENABLE_WAYLAND=1 python3 -u $K/systemd1.py &
for _ in $(seq 1 50); do
  adli org.freedesktop.systemd1 && break
  sleep 0.1
done
(
  # Uygulama 4 dakika bekler; kabuk gelmeden "hazır" denmez.
  for _ in $(seq 1 480); do [ -S "$XDG_RUNTIME_DIR/wayland-0" ] && break; sleep 0.25; done
  for _ in $(seq 1 480); do adli com.lomiri.Shell && { sleep 2; touch /tmp/lomiri-hazir; break; }; sleep 0.25; done
  export QT_QPA_PLATFORM=wayland
  maliit-server >/dev/null 2>&1 &
  U=$(ls /usr/lib/*/lomiri-url-dispatcher/lomiri-url-dispatcher 2>/dev/null | head -1)
  [ -n "$U" ] && { "${U%/*}/lomiri-update-directory" /usr/share/lomiri-url-dispatcher/urls/; "$U" & } >/dev/null 2>&1
  for g in /usr/libexec/{lomiri,ayatana}-indicator-{datetime,sound,power,session,display,messages}/*-service; do
    [ -x "$g" ] && "$g" >/dev/null 2>&1 &
  done
  wait
) &
LD_PRELOAD=$K/dokunma.so lomiri --mode=full-shell
