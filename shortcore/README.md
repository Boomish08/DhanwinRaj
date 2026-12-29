# Shortcore

Shortcore is a local-first Android app for customers to document suspected short
weighing at retail shops and prepare a complaint summary.

## Features

- Create and edit reports with manually entered shop, product and measurement details.
- Calculate suspected shortages for grams and kilograms.
- Attach photos from the camera or gallery and add observation notes.
- Search and filter reports; review report details and update status.
- Export a PDF complaint summary and share it with supported Android apps.
- Back up or restore reports and their evidence photos using a Shortcore JSON file.
- Store report data in local SQLite and photos in app-managed storage.

Shortcore starts with an empty report database. It does not include sample shops,
complaints or evidence. Reports and photos remain on the device unless the user
chooses to share or back them up.

## Download

[Download Shortcore 1.0.0 for Android](https://github.com/Boomish08/DhanwinRaj/raw/refs/tags/v1.0.0/shortcore/dist/shortcore-1.0.0.apk?download=1)

## Development

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Create a release APK with:

```powershell
flutter build apk --release
```
