# LiquidGlass

A macOS screenshot analysis application powered by OpenAI Vision API.

## Features

- **Screenshot Capture**: Interactive region selection and full-screen capture
- **AI Analysis**: Powered by OpenAI GPT-4 Vision for intelligent image analysis
- **Global Hotkeys**: System-wide keyboard shortcuts (default: ⌘⇧X)
- **Floating Window**: Always-on-top results display with markdown formatting
- **Privacy-Focused**: Secure API key storage and automatic data cleanup
- **Native macOS**: Built with SwiftUI and AppKit for optimal performance

## Requirements

- macOS 13.0 or later
- Xcode 14.0 or later
- OpenAI API key with Vision API access

## Setup

1. Open `LiquidGlass.xcodeproj` in Xcode
2. Build and run the project (⌘+R)
3. Configure your OpenAI API key in Preferences → API
4. Grant screen recording permissions when prompted

## Usage

1. Press ⌘⇧X (or use menu bar) to start capture
2. Select screen region with crosshair tool
3. AI analyzes the screenshot and displays results
4. Copy, save, or share the analysis from the floating window

## Project Structure

- `LiquidGlass/` - Main application source
  - `Views/` - SwiftUI views and UI components
  - `Services/` - Core services (capture, AI, permissions)
  - `Models/` - Data models and error types
  - `Managers/` - Utility managers (window, keychain, logging)

## Privacy & Security

- API keys stored securely in macOS Keychain
- Screenshot data automatically deleted after processing
- No data sent to servers except OpenAI Vision API calls
- Full user control over data retention settings

---

Built with ❤️ for macOS