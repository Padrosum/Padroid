#!/usr/bin/env python3
"""lomiri-app-launch uygulamaları systemd'ye açtırır. Padroid'de systemd yoktur;
bu küçük hizmet onun kullanılan bölümünü oturum veriyolunda üstlenir."""
import os, re, signal, subprocess, sys
import dbus, dbus.service, dbus.mainloop.glib
from gi.repository import GLib

AD, KOK = "org.freedesktop.systemd1", "/org/freedesktop/systemd1"
BIRIM = AD + ".Unit"; HIZMET = AD + ".Service"; YON = AD + ".Manager"; OZ = "org.freedesktop.DBus.Properties"

def yol(ad):
    return KOK + "/unit/" + "".join(c if c.isalnum() and c.isascii() else "_%02x" % b for c in ad for b in (c.encode() if not (c.isalnum() and c.isascii()) else b"\0"))

class Birim(dbus.service.Object):
    def __init__(self, veri, ad, surec):
        super().__init__(veri, yol(ad)); self.ad, self.surec = ad, surec
    def hepsi(self, arayuz):
        if arayuz == HIZMET:
            return {"MainPID": dbus.UInt32(self.surec.pid), "ExecMainPID": dbus.UInt32(self.surec.pid),
                    "ControlGroup": "/padroid/" + self.ad, "Result": "success"}
        return {"Id": self.ad, "ActiveState": "active", "SubState": "running", "LoadState": "loaded"}
    @dbus.service.method(OZ, in_signature="ss", out_signature="v")
    def Get(self, arayuz, ad):
        return self.hepsi(arayuz)[ad]
    @dbus.service.method(OZ, in_signature="s", out_signature="a{sv}")
    def GetAll(self, arayuz):
        return self.hepsi(arayuz)

class Yonetici(dbus.service.Object):
    def __init__(self, veri):
        super().__init__(veri, KOK); self.veri, self.birimler, self.no, self.cevre = veri, {}, 0, {}
    def is_yolu(self):
        self.no += 1
        return dbus.ObjectPath(f"{KOK}/job/{self.no}")

    @dbus.service.method(YON)
    def Subscribe(self): pass
    @dbus.service.method(YON)
    def Unsubscribe(self): pass
    @dbus.service.method(YON, in_signature="as")
    def SetEnvironment(self, cevre):
        self.cevre.update(str(s).split("=", 1) for s in cevre if "=" in s)
    @dbus.service.method(YON, in_signature="asas")
    def UnsetAndSetEnvironment(self, sil, cevre):
        for s in sil: self.cevre.pop(str(s), None)
        self.SetEnvironment(cevre)
    @dbus.service.method(YON, in_signature="s")
    def ResetFailedUnit(self, ad): pass
    @dbus.service.method(YON, in_signature="ss", out_signature="o")
    def StartUnit(self, ad, kip): return self.is_yolu()

    @dbus.service.method(YON, in_signature="ssa(sv)a(sa(sv))", out_signature="o")
    def StartTransientUnit(self, ad, kip, ozellikler, yan):
        ad, oz = str(ad), {str(a): b for a, b in ozellikler}
        if ad in self.birimler:
            raise dbus.DBusException("var", name=AD + ".UnitExists")
        cevre = {**os.environ, **self.cevre, **dict(str(s).split("=", 1) for s in oz.get("Environment", []) if "=" in s)}
        komut = [str(p) for p in oz["ExecStart"][0][1]]
        print("aç:", ad, komut, flush=True)
        try:
            surec = subprocess.Popen(komut, env=cevre, cwd=str(oz.get("WorkingDirectory") or "") or os.path.expanduser("~"), start_new_session=True)
        except OSError as e:
            raise dbus.DBusException(str(e), name="org.freedesktop.DBus.Error.Failed")
        b = self.birimler[ad] = Birim(self.veri, ad, surec)
        i = self.is_yolu()
        GLib.idle_add(lambda: (self.UnitNew(ad, yol(ad)), self.JobRemoved(self.no, i, ad, "done"), False)[-1])
        GLib.child_watch_add(GLib.PRIORITY_DEFAULT, surec.pid, lambda *_: self.bitti(ad))
        return i
    def bitti(self, ad):
        b = self.birimler.pop(ad, None)
        if b:
            print("kapandı:", ad, flush=True); self.UnitRemoved(ad, yol(ad)); b.remove_from_connection()
    @dbus.service.method(YON, in_signature="s", out_signature="o")
    def GetUnit(self, ad):
        if str(ad) not in self.birimler: raise dbus.DBusException("yok", name=AD + ".NoSuchUnit")
        return dbus.ObjectPath(yol(str(ad)))
    @dbus.service.method(YON, in_signature="ss", out_signature="o")
    def StopUnit(self, ad, kip):
        self.KillUnit(ad, "all", signal.SIGTERM); return self.is_yolu()
    @dbus.service.method(YON, in_signature="ssi")
    def KillUnit(self, ad, kim, sinyal):
        b = self.birimler.get(str(ad))
        if not b: raise dbus.DBusException("yok", name=AD + ".NoSuchUnit")
        try: os.killpg(b.surec.pid, int(sinyal))
        except ProcessLookupError: pass
    @dbus.service.method(YON, out_signature="a(ssssssouso)")
    def ListUnits(self):
        return dbus.Array([(a, a, "loaded", "active", "running", "", dbus.ObjectPath(yol(a)), dbus.UInt32(0), "", dbus.ObjectPath("/")) for a in self.birimler], signature="(ssssssouso)")

    @dbus.service.signal(YON, signature="so")
    def UnitNew(self, ad, yol): pass
    @dbus.service.signal(YON, signature="so")
    def UnitRemoved(self, ad, yol): pass
    @dbus.service.signal(YON, signature="uoss")
    def JobRemoved(self, no, yol, ad, sonuc): pass

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
veri = dbus.SessionBus()
adi = dbus.service.BusName(AD, veri, do_not_queue=True)
Yonetici(veri)
GLib.MainLoop().run()
