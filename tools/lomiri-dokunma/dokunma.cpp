// Padroid: X11'den gelen işaretçiyi Lomiri'ye tek parmak dokunma olarak verir.
// LD_PRELOAD ile yalnız lomiri sürecine yüklenir. qtmir, takılı fare görmezse işaretçi
// olaylarını atar; burada araya girip aynı olayı dokunmatik ekrandan gelmiş gibi iletiriz.
#include <QTouchDevice>
#include <qpa/qwindowsysteminterface.h>
#include <cstdlib>
#include <cstring>
#include <dlfcn.h>

struct MirPointerEvent;
enum MirPointerAxis { eksenX = 0, eksenY = 1 };
enum MirPointerButton { anaDugme = 1 };
namespace miral { namespace toolkit {
float mir_pointer_event_axis_value(const MirPointerEvent *, MirPointerAxis);
bool mir_pointer_event_button_state(const MirPointerEvent *, MirPointerButton);
} }
using Wsi = QWindowSystemInterface;

// qtmir ekran ölçeğini GRID_UNIT_PX/8 sayar, sonra uygulama pencerelerini ölçeklenmemiş pikselle
// boyutlandırır; 1'den büyük ölçekte pencereler ekrandan taşar, kesirli ölçekte kabuk çöker.
// Bu yüzden yalnız qtmir 8 (ölçek 1) görür. Kabuk ve uygulamalar gerçek değeri kullanır.
__attribute__((visibility("default")))
QByteArray qgetenv(const char *ad) {
    if (!qstrcmp(ad, "GRID_UNIT_PX")) {
        Dl_info b;
        if (dladdr(__builtin_return_address(0), &b) && b.dli_fname && strstr(b.dli_fname, "qtmir"))
            return QByteArrayLiteral("8");
    }
    return QByteArray(getenv(ad));
}

// Kabuk da birimini qtmir'in bildirdiği ölçekten hesaplar; ona gerçek değeri ver.
class QScreen;
class NativeInterface {
public:
    void *nativeResourceForScreen(const QByteArray &, QScreen *);
};

__attribute__((visibility("default")))
void *NativeInterface::nativeResourceForScreen(const QByteArray &ad, QScreen *ekran) {
    static float olcek = [] { const char *g = getenv("GRID_UNIT_PX"); return g ? float(atof(g)) / 8 : 0.f; }();
    if (olcek > 0 && ad == "scale") return &olcek;
    using Asil = void *(*)(NativeInterface *, const QByteArray &, QScreen *);
    static const auto asil = reinterpret_cast<Asil>(
        dlsym(RTLD_NEXT, "_ZN15NativeInterface23nativeResourceForScreenERK10QByteArrayP7QScreen"));
    return asil ? asil(this, ad, ekran) : nullptr;
}

static QTouchDevice *aygit() {
    static QTouchDevice *a = [] {
        auto *d = new QTouchDevice;
        d->setName("padroid");
        d->setType(QTouchDevice::TouchScreen);
        d->setCapabilities(QTouchDevice::Position | QTouchDevice::Area | QTouchDevice::Pressure);
        d->setMaximumTouchPoints(1);
        Wsi::registerTouchDevice(d);
        return d;
    }();
    return a;
}

class QtEventFeeder {
public:
    void dispatchPointer(const MirPointerEvent *);
};

__attribute__((visibility("default")))
void QtEventFeeder::dispatchPointer(const MirPointerEvent *olay) {
    using namespace miral::toolkit;
    static bool basili = false;  // yalnız Mir'in giriş iş parçacığından çağrılır
    const bool simdi = mir_pointer_event_button_state(olay, anaDugme);
    if (!simdi && !basili) return;  // havada gezinmenin parmakta karşılığı yok
    Wsi::TouchPoint p;
    p.id = 1;
    p.state = simdi ? (basili ? Qt::TouchPointMoved : Qt::TouchPointPressed) : Qt::TouchPointReleased;
    p.pressure = simdi ? 1 : 0;
    p.area = QRectF(0, 0, 8, 8);
    p.area.moveCenter(QPointF(mir_pointer_event_axis_value(olay, eksenX), mir_pointer_event_axis_value(olay, eksenY)));
    basili = simdi;
    Wsi::handleTouchEvent<Wsi::AsynchronousDelivery>(nullptr, aygit(), {p});
}
