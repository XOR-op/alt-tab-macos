# AltTab for AeroSpace

A fork of [AltTab](https://github.com/lwouis/alt-tab-macos) with
[AeroSpace](https://github.com/nikitabobko/AeroSpace) workspace integration.

## Features

- Display AeroSpace workspace names with consistent colors.
- Sort windows by AeroSpace workspace.
- Preserve the previous thumbnail when macOS 26 returns a tiny placeholder capture.
- Enable compiler optimizations for Debug builds.

Older versions are available in their respective branches.

## Installation

### Prerequisites

- Xcode
- AeroSpace installed with its CLI available at `/opt/homebrew/bin/aerospace`

### Build from source

1. Generate a local self-signed certificate if you don't already have a valid one.

   ```sh
   ./scripts/codesign/setup_local.sh
   ```

2. Generate `config/local.xcconfig` using the current Git branch name as the
   application version.

   ```sh
   ./scripts/generate_local_xcconfig_from_branch.sh
   ```

   AppCenter is disabled unless `APPCENTER_SECRET` is provided.

3. Build the application.

   ```sh
   bash ai/build.sh
   ```

4. Move `DerivedData/Build/Products/Debug/AltTab.app` to `/Applications`.

## Configuration

### Show workspace labels

In AltTab 11.12.0, workspace labels are hidden by default.

Go to **Settings → Appearance → Customize more…** and disable
**Hide Space number labels**.

### Sort by workspace

Go to **Settings → Controls**, select your shortcut, then choose
**Ordering & Grouping → Order windows by → Space Order**.

## Original README

<div align="center">

<a href="https://alt-tab.app/"><img src="docs/readme/main.svg" alt="AltTab — Find the right window. Keep your flow. See every window, even within the same app. Pick up where you left off. Download free for Mac." width="900"/></a>

<a href="https://jb.gg/OpenSource"><img src="docs/readme/sponsor.svg" alt="Supported by JetBrains" width="900"/></a>

</div>
