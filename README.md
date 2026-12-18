# Neon Underflow

A turn-based escape puzzle built in Flutter. Move through 100 sectors of a flooded station, recover the power cells and reach an exit before the water cuts off the route.

Swipe or tap a neighboring tile to move. The arrows also work, along with the arrow keys or WASD on a keyboard. The dashed blue outlines show where the flood will spread on the next turn. Use Undo to take back a move and Retry to start the sector over. Progress, best turn counts, and the vibration setting are saved on the device.

## Build

Use Flutter 3.41.9 or a compatible SDK with Dart 3.11.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

For a Google Play release, create an upload keystore, copy `android/key.properties.example` to `android/key.properties`, and fill in the local keystore values. The real `key.properties` and `.jks` files are ignored by Git. Then build with `flutter build appbundle --release`. The Play Console can manage the app-signing key while this upload key signs the bundle. Build iOS on macOS with Xcode and the publishing account's signing configuration.

See [Store-Listing.md](Store-Listing.md) for the store listing and pricing proposal.

## Firebase Remote Config

Create an integer parameter named `unlocked_sector_count` in Firebase Remote Config and publish it. The app defaults to 50 released sectors and clamps the value to the 100 sectors included in the app. Players still need to clear sectors in order. The app fetches the value at startup, checks for changes at most every 15 minutes, and uses the last fetched value or 50 when offline. Changing this limit does not require an app update; adding new sector content does.
