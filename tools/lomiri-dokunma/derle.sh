Q=/usr/include/x86_64-linux-gnu/qt5; V=$(ls $Q/QtGui | grep ^5); F="-std=c++17 -O2 -s -fPIC -shared -fvisibility=hidden -Wall -I$Q -I$Q/QtCore -I$Q/QtGui -I$Q/QtGui/$V -I$Q/QtGui/$V/QtGui -I$Q/QtCore/$V -I$Q/QtCore/$V/QtCore"
g++ $F -o /k/dokunma-x86_64.so /k/dokunma.cpp -lQt5Gui -lQt5Core
aarch64-linux-gnu-g++ $F -L/arm/usr/lib/aarch64-linux-gnu -Wl,--allow-shlib-undefined -Wl,-z,max-page-size=16384 -o /k/dokunma-aarch64.so /k/dokunma.cpp -l:libQt5Gui.so.5 -l:libQt5Core.so.5
ls -la /k/*.so; aarch64-linux-gnu-nm -DC /k/dokunma-aarch64.so | grep handle; aarch64-linux-gnu-readelf -d /k/dokunma-aarch64.so | grep NEEDED
