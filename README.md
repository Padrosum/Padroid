<p align="center"><img src="docs/logo/padroid.svg" width="140" alt="Padroid"></p>

# Padroid

Android telefonda Linux. Türkçe, root gerektirmez. İlk açılışta hangi arayüzü istediğini seçersin:

| Arayüz | Ne | Boş alan |
|---|---|---|
| **Xfce masaüstü** | Pencereli, bilgisayar gibi bir masaüstü | en az 2 GB |
| **Ubuntu Phone** (deneysel) | Lomiri: kenardan kaydırmalı, telefona göre bir kabuk | en az 4 GB |

İkisini birden kurup ana ekrandan aralarında geçebilirsin.

## Kurulum

ARM64 bir telefon ve internet yeter. APK'yı [Releases](https://github.com/Padrosum/Padroid/releases) sayfasından indirip yükle, arayüzü seç, "Kur" de. Paketler telefona o sırada iner.

Android bazı telefonlarda arka plandaki süreçleri kapatır. Oturum kendiliğinden kapanıyorsa Geliştirici Seçenekleri'nden alt süreç kısıtlamasını kaldır.

## Ubuntu Phone nasıl çalışıyor

Lomiri, PRoot içindeki Debian 13'ten gelir ve uygulamanın kendi X sunucusuna çizer. Telefonda systemd olmadığı için gereken küçük parçalar bu depodadır:

- `app/android/app/src/main/assets/padroid/kur.sh`: paketleri kurar
- `…/oturum.sh`: oturumu, göstergeleri ve ekran klavyesini başlatır
- `…/systemd1.py`: uygulama başlatma için systemd'nin kullanılan bölümünü üstlenir
- `…/saat.py`: saat dilimini göstergeye bildirir
- `…/paket.sh`: mağazadan seçilen uygulamaları Debian'a kurar
- `tools/lomiri-dokunma/`: X11 işaretçisini Lomiri'ye dokunma olarak verir (`dokunma.so`)

PRoot'ta Firefox'un kum havuzu çalışmadığı için kapalıdır; önemli hesaplar için Android tarayıcısını kullan.

Çizim yazılımla yapılır (llvmpipe), ekran kartı kullanılmaz. Telefon görüşmesi, SMS ve mobil veri Android'de kalır. Root'lu telefonda bu seçenek kapalıdır.

## Derleme

```bash
cd app && flutter build apk --release
```

`dokunma.so`:

```bash
cd tools/lomiri-dokunma
docker build -t lomiri-dokunma . && docker run --rm -v "$PWD":/k lomiri-dokunma sh /k/derle.sh
```

Sürüm çıkarma: [RELEASING.md](RELEASING.md).

## Özgün proje ve lisans

Padroid, [orailnoor](https://github.com/orailnoor)'un [DroidDesk](https://github.com/orailnoor/DroidDesk) projesinin değiştirilmiş bir çatalıdır; işin temeli onundur. Özgün belgesi: [docs/README-DroidDesk.md](docs/README-DroidDesk.md).

Lisans [GPL-3.0](LICENSE). Bkz. [NOTICE](NOTICE.md), [üçüncü taraf yazılımlar](THIRD_PARTY_NOTICES.md), [uyum durumu](COMPLIANCE.md). Uyum listesinde özgün projeden kalan açık maddeler vardır.

Bağımsız bir projedir; DroidDesk, Termux, Debian, UBports, Canonical ya da Ubuntu ile resmî bir bağı yoktur. "Ubuntu" adı yalnızca arayüzü tanıtmak için geçer.
