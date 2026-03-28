# GasUp

GasUp is a lightweight macOS notch app that surfaces one maxim at a time in a calm, distraction-free panel.

## What It Does

- shows a single quote-first maxim surface from the menu bar / notch
- keeps the experience local and offline
- uses a restrained macOS-native presentation tuned for quick reading

## Project Notes

- the app currently ships with a bundled local maxim library
- Readwise sync has been removed from the shipping path
- app icons are generated from `Scripts/generate_app_icon.swift`

## Run

```bash
xcodebuild -project GasUp.xcodeproj -scheme GasUp -configuration Debug -derivedDataPath .derivedData build
open .derivedData/Build/Products/Debug/GasUp.app
```

## Release Build

```bash
xcodebuild -project GasUp.xcodeproj -scheme GasUp -configuration Release -derivedDataPath .releaseData build
```
