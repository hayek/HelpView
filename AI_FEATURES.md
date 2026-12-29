# Apple Intelligence

HelpView answers questions with Apple's on-device model through the Foundation Models framework. It answers from your FAQ file only, and nothing leaves the device.

## When it's used

All of these must be true:

- iOS 26+, macOS 26+ or visionOS 26+
- The device supports Apple Intelligence, it's turned on in Settings, and the model has finished downloading
- `HelpViewConfiguration.isAIEnabled` is `true` (the default)

Otherwise HelpView uses keyword search. It also falls back to keyword search if the model fails to answer.

## How an answer is made

1. **Pick the relevant FAQs.** The on-device model has a small context window, so HelpView ranks your FAQs against the question and sends the best 6. Each answer is cut to 1,200 characters. The titles of all FAQs are included too, for suggesting related questions.
2. **Add your app context.** If you pass `appContext`, its first 600 characters help the model understand vague questions.
3. **Generate.** Each question gets a new session, so earlier questions don't affect the answer. The model returns a typed `HelpResponse` with an answer and related FAQ titles.
4. **Fill in related questions.** If the model names fewer than four, HelpView tops them up from its keyword ranking.

The model is told to decline questions that have nothing to do with your app.

## If AI isn't being used

HelpView logs the reason. In Xcode's console or the Console app, filter by the subsystem `com.helpview`:

- "Using keyword search instead of Apple Intelligence: …" appears when help opens and AI can't be used.
- "Apple Intelligence couldn't answer: …" appears when a question fails, with Apple's error.

If the model turns out not to run at all, HelpView switches to keyword search until help is opened again.

The iOS Simulator uses your Mac's model, so AI has to work on the Mac first.

## Turning it off

```swift
HelpViewConfiguration.isAIEnabled = false
```

Set this before showing any HelpView UI. Use it where AI-generated content needs regulatory approval, such as the China mainland App Store.

## Getting better answers

- Write titles the way people ask: "How do I export my data?" rather than "Export".
- Put the important part of each answer first, since long answers are cut.
- Use the words your users would use, because ranking matches words in titles and answers.
- Pass `appContext` with one or two sentences about what your app does.
