#!/usr/bin/env python3
"""Saat göstergesi dilimi org.freedesktop.timedate1'e sorar; systemd olmadığından burada yanıtlanır."""
import dbus, dbus.service, dbus.mainloop.glib
from gi.repository import GLib

AD = "org.freedesktop.timedate1"
OZ = "org.freedesktop.DBus.Properties"

class Saat(dbus.service.Object):
    @dbus.service.method(OZ, in_signature="ss", out_signature="v")
    def Get(self, arayuz, ad):
        return self.GetAll(arayuz)[ad]
    @dbus.service.method(OZ, in_signature="s", out_signature="a{sv}")
    def GetAll(self, arayuz):
        return {"Timezone": open("/etc/timezone").read().strip(), "NTP": True, "CanNTP": False,
                "NTPSynchronized": True, "LocalRTC": False}

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
veri = dbus.SystemBus()
adi = dbus.service.BusName(AD, veri, do_not_queue=True)
Saat(veri, "/org/freedesktop/timedate1")
GLib.MainLoop().run()
