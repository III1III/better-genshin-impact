# BetterGI macOS companion (prototype)

The Windows BetterGI desktop app is built on WPF and Windows-specific capture/input
libraries, so it cannot be made into a macOS app by changing its target framework.
This prototype starts a separate native SwiftUI companion and uses macOS APIs for
capturing a selected PlayCover window and sending keyboard events to the focused app.

## Current scope

- Select a visible PlayCover/game window and inspect a live capture preview.
- Request Screen Recording and Accessibility permissions explicitly.
- Opt in to automatic pickup and dialogue advancing independently.
- Use Vision OCR heuristics to recognize a lone `F` prompt toward the right side of
  the game window, or multiple text lines near the bottom of the window.
- Send a specially marked `F` event through UnideskInput's pickup automation
  channel, or `Space` for dialogue, only when the user has started automation and
  the relevant feature is enabled.

This is a proof of concept, not feature parity with BetterGI. The heuristics need
validation against real PlayCover captures and can miss prompts or misclassify
unrelated text. Keep the game focused and supervise automation. Third-party game
automation or plugins may violate game terms and carry account risk.

## Build on macOS

Requires macOS 14 or later and Swift 5.9 or later. Package the executable as an
application bundle before granting privacy permissions:

```sh
cd macOS/BetterGICompanion
bash Scripts/package-app.sh
open dist/BetterGICompanion.app
```

In the app, grant Screen Recording and Accessibility permissions, refresh the
window list, select the PlayCover game window, enable the desired automation, and
start it. If permissions were changed in System Settings, quit and reopen the app
when macOS requests it. In UnideskInput's keyboard settings, leave keyboard input
enabled; its automation channel accepts marked `F` events independently of the
selected GameController/AppKit input source.

UnideskInput is a separate PlayCover plugin. Install and configure it using its
own instructions; this companion does not bundle or modify the plugin.
The local package uses an ad-hoc signature. A distributed build should use a
stable Developer ID signing identity so macOS can retain its privacy grants.
