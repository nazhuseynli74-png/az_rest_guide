# App Links Setup

Bu layihədə `garcon.app` üçün ilkin app link və universal link konfiqurasiyası əlavə olunub.

Hazır fayllar:

- `android/app/src/main/AndroidManifest.xml`
- `ios/Runner/Runner.entitlements`
- `web/.well-known/assetlinks.json`
- `web/.well-known/apple-app-site-association`

## Android

`assetlinks.json` içində bunu real release fingerprint ilə dəyiş:

- `REPLACE_WITH_YOUR_RELEASE_SHA256_FINGERPRINT`

Fingerprint almaq üçün nümunə:

```powershell
keytool -list -v -keystore <your-release-keystore> -alias <your-alias>
```

Hazır production package name:

- `app.garcon.guide`

## iOS

`apple-app-site-association` içində bunu real Team ID ilə dəyiş:

- `REPLACE_WITH_TEAM_ID.app.garcon.guide`

Xcode-da:

1. `Runner` target seç
2. `Signing & Capabilities`
3. `Associated Domains`
4. `applinks:garcon.app` göründüyünü təsdiqlə

## Domain

Bu iki fayl domain üzərində bu yollarda açıq olmalıdır:

- `https://garcon.app/.well-known/assetlinks.json`
- `https://garcon.app/.well-known/apple-app-site-association`

Content-Type tövsiyəsi:

- `assetlinks.json` -> `application/json`
- `apple-app-site-association` -> `application/json`

## Link formatları

Aktiv link formatları:

- `https://garcon.app/r/{restaurantId}`
- `https://garcon.app/top?city=all`

## Qeyd

Hazırda Flutter tərəfdə ilkin `Uri.base` route handling var. Android və iOS-da tam native universal/app link işləməsi üçün yuxarıdakı domain verification faylları real dəyərlərlə deploy olunmalıdır.

## Firebase qeyd

Package və bundle id artıq production adına keçirilib:

- Android: `app.garcon.guide`
- iOS: `app.garcon.guide`

Buna görə Firebase console-da bu id-lərlə yeni app qeydiyyatı və yeni config faylları lazımdır:

- Android üçün yeni `google-services.json`
- iOS üçün yeni `GoogleService-Info.plist`
