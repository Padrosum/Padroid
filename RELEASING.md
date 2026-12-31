# Sürüm çıkarma

Uygulama açılırken (en çok 6 saatte bir) `Padrosum/Padroid`'in son sürümüne bakar. Taslakları ve ön sürümleri görmez.

1. `app/pubspec.yaml` içinde `version:` satırının iki parçasını da artır: `0.2.0+2`.
2. `docs/surumler/0.2.0.md` dosyasına kısa notları yaz. Uygulamadaki güncelleme penceresinde bunlar görünür.
3. `main`'e gönder.
4. GitHub'da Actions → Derle → Run workflow → "Taslak sürüm hazırla". Komutla: `gh workflow run derle.yml -R Padrosum/Padroid -f surum=true`
5. Releases sayfasındaki taslağı aç, APK'yı telefonda dene, "Publish release" de. `v0.2.0` etiketi o anda oluşur.

İş akışı ikili dosyaların özetini, uygulama kimliğini, sürüm adını ve imzayı denetler; yayındaki bir sürümün üstüne yazmaz.

## İmza anahtarı

Bütün sürümler aynı anahtarla imzalanmalı, yoksa Android güncellemeyi reddeder. Anahtar depoya konmaz, yedeği saklanmalıdır. Actions şu gizli değerleri kullanır:

- `PADROID_KEYSTORE_BASE64`
- `PADROID_KEYSTORE_PASSWORD`
- `PADROID_KEY_ALIAS`
- `PADROID_KEY_PASSWORD`

Yerelde `app/android/key.properties` (git dışında) ya da `DROIDDESK_KEYSTORE`, `DROIDDESK_KEYSTORE_PASSWORD`, `DROIDDESK_KEY_ALIAS`, `DROIDDESK_KEY_PASSWORD` ortam değişkenleri kullanılır. Anahtar yoksa APK deneme anahtarıyla imzalanır ve yayındaki sürümü güncelleyemez.

Açık lisans maddeleri: [COMPLIANCE.md](COMPLIANCE.md).
