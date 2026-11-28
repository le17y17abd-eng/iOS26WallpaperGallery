# iOS26WallpaperGallery

A rootless jailbreak tweak prototype for iPhone 7 running iOS 15.8.8 with Dopamine.

## Current prototype
- Long-press the Lock Screen to open a temporary wallpaper-gallery preview.
- Browse three built-in gradient mockups.
- Close the preview; it is removed when the Lock Screen controller disappears.
- No wallpaper files or system wallpaper settings are changed in this prototype.

This is an iOS 15 interface experiment inspired by newer iOS wallpaper flows. It does not install iOS 26 or provide Face ID.

## Build
This project uses Theos and the rootless package scheme:

```sh
make package THEOS_PACKAGE_SCHEME=rootless
```

Test on a device with a compatible rootless jailbreak. Keep a way to disable/remove the package if SpringBoard behaves unexpectedly.
