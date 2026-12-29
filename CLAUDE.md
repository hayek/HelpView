# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

HelpView is a Swift Package: a SwiftUI framework for adding AI-powered FAQ documentation to iOS, macOS and visionOS apps using Apple's Foundation Models (Apple Intelligence). The repository root is the package; there is no example app.

## Architecture

### HelpView Framework Components

**Public API:**
- `HelpViewButton.swift` - Button with sheet presentation: displays a question mark button that presents FAQs in a sheet
- `HelpContentView.swift` - Embeddable content view: the help interface itself for custom navigation flows
- `HelpViewConfiguration.swift` - App-wide settings (`isAIEnabled`)

**Core Logic (`Internal/`):**
- `Models.swift` - Contains `FAQ`, `Topic`, `FAQCollection`, and `HelpResponse` (with `@Generable` macro for Foundation Models)
- `FAQLoader.swift` - Handles loading/parsing of FAQ data from JSON or plist files
- `AIHelper.swift` - Manages Apple Intelligence integration via `SystemLanguageModel` and `LanguageModelSession`
- `FAQListViewModel.swift` - View model managing FAQ state and user interactions
- `Localization.swift` - Maps FAQ keys and topic names to `.xcstrings` translations
- `ViewComponents.swift` - Internal UI components for displaying FAQs and AI responses
- `AppleIntelligenceLoader.swift` - Loading animations

**AI Integration Flow:**
1. `AIHelper` detects Apple Intelligence availability via `SystemLanguageModel.default.availability`
2. Creates a new `LanguageModelSession` per question, with the most relevant FAQs in the system prompt
3. Uses `@Generable` struct (`HelpResponse`) to generate structured, typed responses
4. Falls back to text-based search when AI unavailable

## Building and Testing

```bash
swift build
swift test

# iOS and visionOS
xcodebuild build -scheme HelpView -destination 'generic/platform=iOS'
xcodebuild build -scheme HelpView -destination 'generic/platform=visionOS'
```

Tests are in `Tests/HelpViewTests/`. List each file in `Resources/` separately in `Package.swift`: copying the whole folder nests it where `Bundle.module` can't find the files.

Every string in `Sources/HelpView/Resources/Localizable.xcstrings` must be translated into all 31 languages; a test checks this.

## FAQ Data Format

HelpView supports both JSON and plist formats. Files must be in the app bundle.

**Structure:**
```json
{
  "topics": ["Optional Section Order"],
  "faqs": [
    {
      "title": "Question text",
      "details": "Answer with **Markdown** support",
      "topic": "Optional Topic Name"
    }
  ]
}
```

**Format Detection:** Loader tries `.json` first, then `.plist`. See `PLIST_SUPPORT.md` for plist-specific details.

## Key Technical Details

### Platform Requirements
- iOS 17+, macOS 14+, visionOS 26+ (base framework)
- iOS 26+, macOS 26+, visionOS 26+ (for Apple Intelligence features)
- Xcode 26+ (Swift 6.2+)
- Foundation Models framework (for AI features)

### Apple Intelligence Integration
- **Availability check**: `SystemLanguageModel.default.availability` returns `.available` on supported devices
- **Requirements**: A17 Pro/M1+ chip, Apple Intelligence enabled in Settings, language model downloaded
- **Privacy**: All processing is on-device, no network required
- **Fallback**: Automatically switches to text-based search when unavailable

### Important Implementation Notes
- `FAQ.id` is auto-generated via `init(from:)` custom decoder (never decoded from file)
- Empty strings in plist files are converted to `nil` for optional fields
- FAQs without a `topic` are grouped under "General"
- View uses `@Observable` macro (not `ObservableObject`)
- Markdown rendering via SwiftUI's `Text(.init(markdown))` initializer

## Project Structure

```
Package.swift
Sources/HelpView/
├── HelpViewButton.swift, HelpContentView.swift, HelpViewConfiguration.swift   # Public API
├── Internal/                       # Everything else
└── Resources/Localizable.xcstrings # Built-in UI strings
Tests/HelpViewTests/                # Test suite and its FAQ files
README.md, SETUP_INSTRUCTIONS.md, AI_FEATURES.md, PLIST_SUPPORT.md
```

## Adding HelpView to Other Projects

HelpView provides two public APIs for integration:

### 1. `HelpViewButton` - Button with Sheet Presentation (Quick Integration)
Use `HelpViewButton` for a ready-to-use question mark button that presents help in a sheet:

```swift
import HelpView

.toolbar {
    ToolbarItem(placement: .topBarTrailing) {
        HelpViewButton(named: "app_help")  // Filename without extension
    }
}
```

**Features:**
- Displays a question mark button
- Automatically presents help in a modal sheet
- Includes a close button
- Perfect for toolbar placement

### 2. `HelpContentView` - Embeddable Content View (Custom Navigation)
Use `HelpContentView` to embed the help interface directly in your navigation hierarchy:

```swift
import HelpView

// Push from a list
NavigationLink("Help & Support") {
    HelpContentView(named: "app_help")
}

// Or use with custom buttons
Button("Get Help") {
    // Navigate to help view
}
.navigationDestination(isPresented: $showHelp) {
    HelpContentView(named: "app_help")
}

// Or embed directly in a TabView
TabView {
    ContentView()
        .tabItem { Label("Home", systemImage: "house") }

    HelpContentView(named: "app_help")
        .tabItem { Label("Help", systemImage: "questionmark.circle") }
}
```

**Features:**
- No modal presentation wrapper
- Includes navigation title but no "Done" button
- Full control over navigation flow
- Can be embedded anywhere in your view hierarchy

Ensure the FAQ JSON/plist file is added to the target's "Copy Bundle Resources" build phase.
