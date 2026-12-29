# Setup

## 1. Add the package

In Xcode, choose **File → Add Package Dependencies...** and enter `https://github.com/hayek/HelpView`.

**Requirements:** iOS 17+, macOS 14+ or visionOS 26+, built with Xcode 26 or later. No other dependencies.

## 2. Add your FAQ file

Create `app_help.json`:

```json
{
  "topics": ["Getting Started", "Account"],
  "faqs": [
    {
      "title": "How do I get started?",
      "details": "Tap **New** to create your first project.",
      "topic": "Getting Started"
    }
  ]
}
```

Add it to your app target and check that it appears under **Build Phases → Copy Bundle Resources**. HelpView shows an empty list if the file isn't in the bundle or can't be decoded, and logs the reason under the `com.helpview` subsystem.

Prefer plist? See [PLIST_SUPPORT.md](PLIST_SUPPORT.md).

## 3. Show it

As a button that opens help in a sheet:

```swift
import HelpView

.toolbar {
    ToolbarItem(placement: .primaryAction) {
        HelpViewButton(named: "app_help")
    }
}
```

Or inside your own navigation:

```swift
NavigationLink("Help & Support") {
    HelpContentView(named: "app_help")
}
```

The [README](README.md#api-reference) lists every parameter.

## 4. Try it

- On a device with Apple Intelligence, ask a question in your own words. See [AI_FEATURES.md](AI_FEATURES.md).
- Anywhere else, search matches keywords in your questions and answers.
- To see the keyword search on a device that has Apple Intelligence, set `HelpViewConfiguration.isAIEnabled = false` at launch.
