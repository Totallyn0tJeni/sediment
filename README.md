# Sediment

A journal that forgets. Each memory you write becomes a layer of rock, and its letters wear away for good.
Dig one up later, brush off the stone, and rebuild it from what survived.

## Rules

- **Vowels go first.** Consonants, capitals and the first letters of words last longest.
- **Being buried protects.** A layer at the surface wears about six times faster than a very deep one.
- **Looking costs.** Digging a memory up without restoring it adds three days of wear.
- **Restoring is not recovering.** Surviving letters that fit your version stay, in bone. The rest is set in
  slanted blue plaster. Survivors that don't fit are lost.
- **Fragments surface.** The Home Screen widget shows a few words from a memory at least a week old, a different one
  each day. Its letters keep wearing away too. Tap it to dig there.
- **The original is gone.** Crumbled letters are erased from the app's file, so it can't tell you if you're right.
  Older device backups may still hold them.

Everything stays on the device. There are no accounts, network calls or notifications.

## Run it

Needs a Mac with Xcode 16 or later. Runs on iOS and iPadOS 17 or later.

1. Open `Sediment.xcodeproj`.
2. Choose an iPhone simulator and press Run.
3. To use a real device, select the project, open Build Settings and change `APP_ID` to an identifier of your own.
   Then pick your team under Signing & Capabilities for both Sediment and SedimentWidget.

Debug builds have a "Let 30 days pass" button, so you can watch things decay without waiting.

## Layout

- `Shared/Core`: the rules, with no user interface. Tested with `swift test` on macOS or Linux.
- `Shared`: drawing used by both the app and the widget.
- `Sediment/Views`: the SwiftUI screens.
- `SedimentWidget`: the Home Screen widget. The app hands it a few words at a time, never the whole journal.
- `Sediment/GroundStore.swift`: connects the two and saves changes.
- `SedimentUITests`: uses the app in a simulator, from burying a memory to restoring it.

Every push runs all the tests on an iPhone and an iPad simulator. Screenshots of each step are attached to the
run under the repository's Actions tab.
