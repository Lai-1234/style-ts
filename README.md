# StyleTS

StyleTS is a local wardrobe journal for CSS3344 Lab 04. Create an account, pick an aesthetic, and save outfits with a photo, title, and optional notes. Each wardrobe is filtered by aesthetic. The full-screen photo viewer supports zoom and asks before deleting an outfit.

## Run the app

Use Flutter 3.47.8 or newer with Dart 3.13.7 or newer. Android requires API 24 or higher and a camera-capable phone or emulator. Start your Android device before running the app.

```text
flutter pub get
flutter devices
flutter run -d <android-device-id>
```

On Windows, `flutter run -d windows` uses SQLite through FFI and opens a local file picker for outfit photos. The Windows build requires Visual Studio with the **Desktop development with C++** workload.

## Storage and theme

Android stores users and outfits in the app-private `styles.db` file. Camera photos are kept as JPEG bytes in `outfits.image`. Passwords are stored as salted hashes. The theme toggle in the wardrobe header writes `app_theme_mode` through Flutter Secure Storage, backed by Android Keystore on Android. StyleTS reads the saved preference when the app starts.

## Test

```text
flutter analyze
flutter test -j 1 -r expanded
```

The suite covers login and registration, aesthetic persistence, outfit isolation and image byte round trips, and screen layouts at phone and desktop sizes.
