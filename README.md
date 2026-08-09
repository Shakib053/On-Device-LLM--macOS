# MLX Chat (macOS)

A native SwiftUI implementation of the MLX Chat UX we designed together:
sidebar model browser, a first-run onboarding screen, a **2-model on-device
cap with a swap sheet**, a chat interface with simulated token streaming,
and a generation-settings drawer.

## Open it

1. Unzip, then double-click `MLXChat.xcodeproj` to open in Xcode 15+.
2. Select the **MLXChat** scheme and press **⌘R** to run.
3. No signing team is required to run locally — Xcode will offer
   "Sign to Run Locally" automatically. Requires macOS 13+ as a deployment
   target (uses `NavigationSplitView`-era SwiftUI APIs).

## What's implemented

- **Onboarding (`Views/OnboardingView.swift`)** — shown automatically when
  zero models are installed. Recommends a small first download.
- **Sidebar (`Views/SidebarView.swift`)** — search, "On This Mac" /
  "Available Models" sections, per-row download progress rings, a
  swap-icon affordance once at capacity, a 2-slot capacity indicator, and
  a storage-used footer.
- **2-model cap + swap sheet (`Models/ModelStore.swift`,
  `Views/SwapSheetView.swift`)** — `ModelStore.maxModels = 2`. Requesting
  a 3rd download opens a sheet asking which installed model to remove
  before the new one starts downloading.
- **Chat (`Views/ChatView.swift`)** — message bubbles, an empty "say
  hello" state, a composer, and a header with a live "silicon pulse"
  meter + tokens/sec stat that animate while a reply streams in.
- **Settings drawer (`Views/SettingsDrawerView.swift`)** — temperature,
  top-p, context length, and a system prompt field.

## Wiring up real MLX inference

Everything here is simulated (`Timer`-driven progress and word-by-word
streaming of canned replies) so the UX is fully clickable with zero
external dependencies. To make it real:

1. Add the **[mlx-swift-examples](https://github.com/ml-explore/mlx-swift-examples)**
   or **mlx-swift** package as a Swift Package dependency.
2. In `ModelStore.startDownload(_:)`, replace the `Timer` simulation with
   a real Hugging Face Hub download (mlx-swift-examples ships a
   `HubApi`/`ModelContainer` helper for this) and forward its progress
   callback into `models[idx].progress`.
3. In `ModelStore.send(_:)`, replace the canned-reply `Timer` with the
   real model's `AsyncStream<String>` token generator, appending each
   token to `chatHistories[id]?[msgIndex].text` as it arrives, and drive
   `tokensPerSecond`/`pulseLevels` from real timing instead of random
   values.

Everything downstream of that — the 2-model cap, swap sheet, sidebar,
chat UI, settings — stays exactly as-is.
