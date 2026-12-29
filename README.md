# HelpView

A SwiftUI framework for adding AI-powered FAQ documentation to iOS, macOS and visionOS apps using Apple Intelligence.

![HelpView Demo](Demo.gif)

## Overview

HelpView provides an easy-to-integrate help system that leverages Apple's Foundation Models (Apple Intelligence) to provide intelligent, context-aware answers to user questions. When Apple Intelligence is unavailable, it automatically falls back to traditional text-based search.

## Features

- 🤖 **AI-Powered Search**: Uses Apple Intelligence to understand natural language queries
- 📱 **SwiftUI Native**: Built entirely in SwiftUI for iOS, macOS and visionOS apps
- 🔄 **Automatic Fallback**: Gracefully degrades to text search when AI is unavailable
- 📝 **Markdown Support**: Rich text formatting in FAQ answers
- 📦 **Zero Dependencies**: Pure Swift Package with no external dependencies

## Requirements

- iOS 17+ / macOS 14+ / visionOS 26+
- Xcode 26+ (Swift 6.2+)
- Apple Intelligence (optional, for AI features - requires iOS 26+/macOS 26+/visionOS 26+ and compatible hardware)

## Installation

### Swift Package Manager

Add HelpView to your project via Xcode:

1. In Xcode, select **File → Add Package Dependencies...**
2. Enter the repository URL: `https://github.com/hayek/HelpView`
3. Select the version or branch
4. Add to your target

Or add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/hayek/HelpView", from: "1.0.0")
]
```

## Quick Start

### 1. Create Your FAQ Data

Create a JSON file (e.g., `app_help.json`) and add it to your app bundle:

```json
{
  "faqs": [
    {
      "title": "How do I get started?",
      "details": "Welcome! To get started, simply **tap** the button below...",
      "topic": "Getting Started"
    },
    {
      "title": "How do I export my data?",
      "details": "You can export your data by going to **Settings → Export**...",
      "topic": "Data Management"
    }
  ]
}
```

### 2. Integrate HelpView

HelpView provides two public APIs for different integration needs:

**Option A: `HelpViewButton` - Button with Sheet Presentation** (Quickest)

Use when you want a ready-to-use help button that presents FAQs in a modal sheet:

```swift
import SwiftUI
import HelpView

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Your app content")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        HelpViewButton(named: "app_help")
                    }
                }
        }
    }
}
```

**Option B: `HelpContentView` - Embeddable Content View** (More Control)

Use when you want to embed help content directly in your navigation hierarchy:

```swift
import SwiftUI
import HelpView

struct ContentView: View {
    var body: some View {
        NavigationStack {
            List {
                NavigationLink("Help & Support") {
                    HelpContentView(named: "app_help")
                }
            }
        }
    }
}
```

**Option B - Alternative Uses:**

```swift
// In a TabView
TabView {
    ContentView()
        .tabItem { Label("Home", systemImage: "house") }

    HelpContentView(named: "app_help")
        .tabItem { Label("Help", systemImage: "questionmark.circle") }
}

// With programmatic navigation
NavigationStack {
    Button("Get Help") {
        showHelp = true
    }
    .navigationDestination(isPresented: $showHelp) {
        HelpContentView(named: "app_help")
    }
}
```

### 3. Run Your App

That's it! HelpView will automatically:
- Detect if Apple Intelligence is available
- Provide AI-powered answers when possible
- Fall back to text search otherwise

## API Reference

### `HelpViewButton`

A ready-to-use help button that presents FAQ documentation in a sheet.

```swift
public struct HelpViewButton: View {
    public init(
        named filename: String,
        bundle: Bundle = .main,
        localization: String = "Localizable",
        appContext: String? = nil
    )
}
```

**Parameters:**
- `named`: The FAQ filename, without extension
- `bundle`: The bundle holding the FAQ file and its translations (default: `.main`)
- `localization`: The `.xcstrings` filename for translations (default: `"Localizable"`)
- `appContext`: A short description of your app, so the AI can make sense of vague questions like "it's not working" (the first 600 characters are used)

**Features:**
- Displays a question mark button
- Automatically presents help in a modal sheet
- Includes a close button
- Perfect for toolbar placement

**When to use:** Quick integration, toolbar buttons, or when you want modal presentation.

### `HelpContentView`

An embeddable help content view for custom navigation flows.

```swift
public struct HelpContentView: View {
    public init(
        named filename: String,
        bundle: Bundle = .main,
        localization: String = "Localizable",
        appContext: String? = nil,
        initialTopic: String? = nil
    )
}
```

**Parameters:**
- `named`: The FAQ filename, without extension
- `bundle`: The bundle holding the FAQ file and its translations (default: `.main`)
- `localization`: The `.xcstrings` filename for translations (default: `"Localizable"`)
- `appContext`: A short description of your app, so the AI can make sense of vague questions like "it's not working" (the first 600 characters are used)
- `initialTopic`: A topic to open scrolled to, written exactly as in the FAQ file. Works in every language; unknown topics are ignored

**Features:**
- No modal presentation wrapper
- Includes navigation title but no "Done" button
- Full control over navigation flow
- Can be embedded anywhere in your view hierarchy

**When to use:** Custom navigation flows, tab bars, NavigationLinks, or when you need more control over presentation.

### `HelpViewConfiguration`

App-wide settings. Set them before showing any HelpView UI.

```swift
HelpViewConfiguration.isAIEnabled = false
```

- `isAIEnabled`: Whether HelpView may use Apple Intelligence (default: `true`). When `false`, search uses keyword matching only. Use it where AI-generated content needs regulatory approval, such as the China mainland App Store.

### Opening Help at a Topic

Link straight to the relevant section, for example from an error screen:

```swift
HelpContentView(named: "app_help", initialTopic: "Troubleshooting")
```

## Documentation

- [Setup Instructions](SETUP_INSTRUCTIONS.md) - Detailed integration guide
- [AI Features](AI_FEATURES.md) - How Apple Intelligence integration works
- [Plist Support](PLIST_SUPPORT.md) - Using plist format for FAQ data

## FAQ Data Format

### JSON Format (Recommended)

```json
{
  "topics": ["Getting Started", "Data Management"],
  "faqs": [
    {
      "title": "Question text",
      "details": "Answer with **Markdown** support",
      "topic": "Optional Category Name"
    }
  ]
}
```

### Plist Format

See [PLIST_SUPPORT.md](PLIST_SUPPORT.md) for details on using plist files.

### Important Notes

- `topics` is optional and sets the order of the sections; topics not listed follow alphabetically
- The `id` field is auto-generated; don't include it in your JSON/plist
- FAQs without a `topic` are grouped under "General"
- Markdown is fully supported in the `details` field
- File must be added to your app target's "Copy Bundle Resources"

## Localization

HelpView supports full localization of FAQ content using Xcode String Catalogs (`.xcstrings`).

### How It Works

1. **Add stable keys** to your FAQ entries (optional - FAQs without keys display their inline English text):

```json
{
  "faqs": [
    {
      "key": "getting-started",
      "title": "How do I get started?",
      "details": "Welcome! To get started...",
      "topic": "Getting Started"
    }
  ]
}
```

2. **Create translations** in your `.xcstrings` file using these key patterns:
   - `faq.{key}.title` - The FAQ question
   - `faq.{key}.details` - The FAQ answer
   - `topic.{slugified-topic}` - Topic names (e.g., `topic.getting-started`)

3. **Use default or custom localization file**:

```swift
// Uses default Localizable.xcstrings
HelpViewButton(named: "app_help")

// Uses custom HelpStrings.xcstrings
HelpViewButton(named: "app_help", localization: "HelpStrings")
```

### Key Benefits

- **Readable JSON**: English text stays inline in your FAQ file
- **Stable keys**: Changing English text doesn't break translations
- **Automatic fallback**: Missing translations fall back to inline English
- **Optional**: FAQs without `key` field work normally (just not localized)

### Example Localization Keys

For an FAQ with `"key": "export-data"` and `"topic": "Data Management"`:

| Key | English | Spanish |
|-----|---------|---------|
| `faq.export-data.title` | How do I export? | ¿Cómo exporto? |
| `faq.export-data.details` | Go to Settings... | Ir a Ajustes... |
| `topic.data-management` | Data Management | Gestión de datos |

### SDK UI Strings

HelpView's built-in UI strings are pre-translated into 31 languages. No action required.

## How It Works

HelpView uses Apple's Foundation Models framework to provide intelligent responses:

1. **Availability Check**: Detects if Apple Intelligence is available on the device
2. **Context Selection**: Picks the FAQs most relevant to the question and gives them to the AI, along with every FAQ title
3. **Natural Language Processing**: Understands user questions in natural language
4. **Structured Responses**: Returns typed responses with relevant FAQ suggestions
5. **Privacy First**: All processing happens on-device, no network required

When Apple Intelligence is unavailable, HelpView falls back to text-based search across FAQ titles and content.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.
