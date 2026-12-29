# Shortcore

Shortcore is a Flutter Android app for customers to document suspected short
weighing at retail shops and prepare a clear complaint summary.

## App process

1. Start with an empty workspace; reports are created only from details entered
   by the customer.
2. Create a report and enter the shop name, address, area, city, purchase date,
   and optional receipt number.
3. Enter the product name and expected and measured weights in grams or
   kilograms. Shortcore calculates a suspected shortage and percentage; an
   equal or higher measured weight is not shown as a shortage.
4. Optionally attach customer photos and add notes about the package, receipt,
   or weighing process.
5. Review and edit the complaint summary, then save it as Draft, Ready to share,
   or Shared.
6. Search and filter reports, open their details, edit them, or export a PDF
   summary with attached evidence using Android's share sheet.
7. Use Settings to choose the preferred unit, back up and restore local reports
   and photos, or delete local data.

Reports and photos are stored on the device. Nothing is shared unless the
customer chooses to export or back it up. Complaint wording describes a
*suspected* discrepancy, not an official finding.

## Android download

[Download Shortcore 1.0.0 APK](https://github.com/Boomish08/DhanwinRaj/raw/refs/tags/v1.0.0/shortcore/dist/shortcore-1.0.0.apk?download=1)

## Build and verify

From the `shortcore` directory:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The release build is written to
`shortcore/build/app/outputs/flutter-apk/app-release.apk`.
