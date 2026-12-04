# Goboi

Çocuğun kategorilere göre soru çözüp elmas kazandığı ve elmasları ebeveynlerin yerine getirdiği ödüllere harcadığı, aile içi bir Android uygulaması.

Proje dokümanı: https://claude.ai/artifact/2fQftJbtvwGCL4JhNMCP4b

## Yapı

| Klasör | İçerik |
| --- | --- |
| `apps/goboi` | Çocuk uygulaması (`com.goboi.cocuk`) |
| `apps/goboi_ebeveyn` | Ebeveyn uygulaması, yönetici ve izleyici rolleri (`com.goboi.ebeveyn`) |
| `packages/goboi_core` | Ortak modeller ve kurallar: elmas hesabı, günlük seri, efektli metin |
| `worker` | Cloudflare Worker: bildirim postacısı (Spark planında sunucu yerine) |
| `firebase` | Firestore güvenlik kuralları (taslak) |
| `.github/workflows` | Test + iki APK'nın GitHub'da derlenmesi |

Dart pub workspace kullanılır; kökte bir kez `flutter pub get` yeterlidir.

## Geliştirme

```sh
flutter pub get
flutter analyze
cd packages/goboi_core && dart test
```

Telefonda çalıştırmak (`flutter run`) için bilgisayarda JDK 17 gerekir. APK'lar GitHub Actions'ta da derlenir: her `main` push'unda çalışmanın **Artifacts** bölümünden `goboi.apk` ve `goboi-ebeveyn.apk` indirilir.

## İmza anahtarı

Güncellemelerin eski sürümün üzerine kurulabilmesi için tüm sürümler aynı anahtarla imzalanmalıdır. Anahtar GitHub Secrets'ta tutulur:

- `GOBOI_KEYSTORE_BASE64` (jks dosyasının base64 hali)
- `GOBOI_KEYSTORE_PASSWORD`, `GOBOI_KEY_ALIAS`, `GOBOI_KEY_PASSWORD`

Yerelde `apps/<uygulama>/android/key.properties` kullanılabilir (git'e girmez).

## Worker

```sh
cd worker
npm install
npx wrangler secret put SERVICE_ACCOUNT_JSON   # Firebase servis hesabı JSON'u
npx wrangler deploy
```
