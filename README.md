# GasUp

GasUp is a lightweight native macOS notch app that surfaces one maxim at a time in a calm, distraction-free panel.

It is intentionally small: a local-first reading surface for quick reflection, built with Swift and AppKit/SwiftUI-era macOS patterns rather than a web wrapper.

## Why This Exists

Quote and note tools often grow into libraries, feeds, and inboxes. GasUp takes the opposite path: one concise idea, presented quietly, with no cloud requirement and no extra workflow to manage.

## What It Does

- Shows a single quote-first maxim surface from the menu bar / notch
- Keeps the experience local and offline
- Uses a restrained macOS-native presentation tuned for quick reading

## Project Notes

- The app currently ships with a bundled local maxim library
- Readwise sync has been removed from the shipping path
- App icons are generated from `Scripts/generate_app_icon.swift`

## Tech Stack

- Swift
- macOS
- Xcode project build
- Local bundled content

## Run

```bash
xcodebuild -project GasUp.xcodeproj -scheme GasUp -configuration Debug -derivedDataPath .derivedData build
open .derivedData/Build/Products/Debug/GasUp.app
```

## Release Build

```bash
xcodebuild -project GasUp.xcodeproj -scheme GasUp -configuration Release -derivedDataPath .releaseData build
```

## Portfolio Note

This repo is a compact example of native Mac product craft: small surface area, local-first behavior, and a clear interaction model.
