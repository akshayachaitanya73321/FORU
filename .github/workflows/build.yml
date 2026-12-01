name: Build APK
on: workflow_dispatch
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
      - run: flutter create --project-name love_notes --platforms android app_build
      - run: |
          cd app_build
          flutter pub add shared_preferences image_picker path_provider
          cp ../main.dart lib/main.dart
          flutter build apk --release
      - uses: actions/upload-artifact@v4
        with:
          name: love-notes-apk
          path: app_build/build/app/outputs/flutter-apk/app-release.apk
