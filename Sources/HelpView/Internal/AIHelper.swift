import Foundation
import os
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Errors thrown by AIHelper operations
enum AIHelperError: LocalizedError {
    case aiUnavailable
    case sessionNotInitialized
    case generationFailed(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .aiUnavailable:
            return "Apple Intelligence is not available"
        case .sessionNotInitialized:
            return "Session not initialized. Call configure(with:) first."
        case .generationFailed(let underlying):
            return "Failed to generate response: \(underlying.localizedDescription)"
        }
    }
}

@MainActor
@Observable
class AIHelper {
    private static let logger = Logger(subsystem: "com.helpview", category: "AIHelper")

    var isAppleIntelligenceAvailable: Bool { unavailabilityReason == nil }

    /// Why HelpView is using keyword search instead of Apple Intelligence, or nil when AI can be used.
    var unavailabilityReason: String? {
        guard HelpViewConfiguration.isAIEnabled else { return "HelpViewConfiguration.isAIEnabled is false" }
        guard !modelFailedToRun else { return "the model failed to run" }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available: return nil
            case .unavailable(.deviceNotEligible): return "this device doesn't support Apple Intelligence"
            case .unavailable(.appleIntelligenceNotEnabled): return "Apple Intelligence is turned off in Settings"
            case .unavailable(.modelNotReady): return "the system reports that its model isn't ready"
            case .unavailable(let reason): return "the model is unavailable (\(reason))"
            }
        }
        #endif
        return "it needs iOS 26, macOS 26 or visionOS 26"
    }

    /// The system can report the model as available and still be unable to run it, for example
    /// when its files are damaged. Set when that happens, so people aren't offered AI that
    /// can't answer. Configuring again clears it.
    private var modelFailedToRun = false

    private var faqs: [FAQ] = []
    private var appContext: String?

    /// Maximum number of full FAQ Q+A entries to include in the prompt per query.
    /// Apple's on-device SystemLanguageModel has a ~4096-token context window,
    /// so we retrieve only the most relevant FAQs instead of stuffing all of them.
    private static let maxRelevantFAQs = 6

    /// Hard cap on `details` characters per included FAQ — protects against a single
    /// pathologically long FAQ blowing the context window.
    private static let maxDetailsCharacters = 1200

    /// Hard cap on app context characters to protect the context window.
    private static let maxAppContextCharacters = 600

    func configure(with faqs: [FAQ], appContext: String? = nil) {
        self.faqs = faqs
        modelFailedToRun = false
        if let reason = unavailabilityReason {
            Self.logger.notice("Using keyword search instead of Apple Intelligence: \(reason, privacy: .public)")
        }
        if let appContext, !appContext.isEmpty {
            self.appContext = appContext.count > Self.maxAppContextCharacters
                ? String(appContext.prefix(Self.maxAppContextCharacters)) + "…"
                : appContext
        } else {
            self.appContext = nil
        }
    }

    /// Builds a per-query system prompt containing only the FAQs most relevant
    /// to the user's query, plus the titles of all FAQs so the model can still
    /// suggest related entries from the full set.
    private func buildSystemPrompt(for userQuery: String) -> String {
        let relevant = Array(searchFAQs(query: userQuery).prefix(Self.maxRelevantFAQs))

        let faqContext = relevant.map { faq in
            let trimmed = faq.details.count > Self.maxDetailsCharacters
                ? String(faq.details.prefix(Self.maxDetailsCharacters)) + "…"
                : faq.details
            return "Q: \(faq.title)\nA: \(trimmed)"
        }.joined(separator: "\n\n")

        let allTitles = faqs.map { "- \($0.title)" }.joined(separator: "\n")

        let appContextSection: String
        if let appContext {
            appContextSection = """
            About this app (use this to interpret what the user is asking about):
            \(appContext)


            """
        } else {
            appContextSection = ""
        }

        return """
        You are an FAQ assistant for this app. The user is asking a question about this app, and you must answer using ONLY the FAQ information provided below.

        \(appContextSection)HOW TO ANSWER:
        - Interpret the user's question in the context of this app, even if it is vague, short, or phrased informally (e.g. "it's not working", "how do I…", "broken", a single noun like "widget"). Map it to the most likely FAQ topic from the relevant FAQs below and answer from that.
        - Build the answer ONLY from the FAQ information below. Do not use outside knowledge or invent details.
        - If multiple FAQs partly apply, combine them concisely.
        - Always include 2-4 related FAQ titles drawn from the full title list, choosing ones most relevant to the user's question (not random ones).

        WHEN TO REFUSE:
        - Only refuse if the question is clearly unrelated to this app (e.g. general knowledge, other products, off-topic chit-chat).
        - When refusing, respond with: "I can only answer questions about the topics covered in our FAQs." — and still suggest the 2-4 most relevant related FAQ titles.

        Most relevant FAQs (use these to answer):
        \(faqContext)

        All available FAQ titles (use these for the related suggestions field):
        \(allTitles)
        """
    }

    /// Generates AI response using Apple's Foundation Models.
    /// Creates a fresh session per query to prevent conversation history accumulation.
    func generateResponse(for userQuery: String) async throws -> (answer: String, relatedFAQs: [FAQ]) {
        guard isAppleIntelligenceAvailable else {
            throw AIHelperError.aiUnavailable
        }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            guard !faqs.isEmpty else {
                assertionFailure("AIHelper.faqs is empty. Call configure(with:) first.")
                throw AIHelperError.sessionNotInitialized
            }

            let systemPrompt = buildSystemPrompt(for: userQuery)

            // Create a fresh session per query to avoid conversation history
            // accumulating and degrading response quality over time.
            let session = LanguageModelSession {
                systemPrompt
            }

            do {
                let response = try await session.respond(
                    to: userQuery,
                    generating: HelpResponse.self
                )

                // Find the actual FAQ objects that match the related titles
                var relatedFAQs = response.content.relatedFAQs.compactMap { relatedTitle in
                    faqs.first { faq in
                        faq.title.lowercased().contains(relatedTitle.lowercased()) ||
                        relatedTitle.lowercased().contains(faq.title.lowercased())
                    }
                }

                // Model's related-FAQ picks are unreliable, especially when it returns
                // a refusal answer. Top up with deterministic search matches so the
                // user always sees the most relevant FAQs in the related panel.
                if relatedFAQs.count < 4 {
                    let searchMatches = searchFAQs(query: userQuery)
                    for faq in searchMatches where !relatedFAQs.contains(where: { $0.id == faq.id }) {
                        relatedFAQs.append(faq)
                        if relatedFAQs.count >= 4 { break }
                    }
                }

                return (response.content.answer, relatedFAQs)
            } catch let error as AIHelperError {
                throw error
            } catch {
                recordFailure(error)
                throw AIHelperError.generationFailed(underlying: error)
            }
        }
        #endif

        throw AIHelperError.aiUnavailable
    }

    /// Logs why the model couldn't answer, and stops offering AI if it can't run at all.
    func recordFailure(_ error: Error) {
        guard !(error is CancellationError) else { return }
        let nsError = error as NSError
        // The full error may quote the user's question, so it stays private in the log.
        Self.logger.error("Apple Intelligence couldn't answer: \(nsError.localizedDescription, privacy: .public) [\(nsError.domain, privacy: .public) \(nsError.code, privacy: .public)] \(String(reflecting: error), privacy: .private)")
        if Self.meansModelCannotRun(error) { modelFailedToRun = true }
    }

    /// Whether an error means the model can't run at all, rather than that it couldn't answer one question.
    static func meansModelCannotRun(_ error: Error) -> Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *),
           case LanguageModelSession.GenerationError.assetsUnavailable = error {
            return true
        }
        #endif
        // Matched by name because these types only exist in the iOS 27 SDK. Code -1 is how
        // Foundation Models passes on system failures it has no error case for.
        let nsError = error as NSError
        return nsError.domain == "FoundationModels.SystemLanguageModel.Error"
            || (nsError.domain.hasPrefix("FoundationModels.") && nsError.code == -1)
    }

    /// English stop words filtered out of queries before scoring.
    /// Without this, words like "how" / "do" / "make" dominate scores on
    /// short questions and bury the FAQ that actually answers the question.
    private static let stopWords: Set<String> = [
        "a", "an", "and", "are", "as", "at", "be", "by", "can", "do", "does",
        "for", "from", "how", "i", "if", "in", "is", "it", "its", "make",
        "me", "my", "of", "on", "or", "should", "the", "to", "want", "was",
        "what", "when", "where", "which", "who", "why", "will", "with",
        "you", "your"
    ]

    private static func tokenize(_ query: String) -> [String] {
        query.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 2 && !stopWords.contains($0) }
    }

    /// Performs text-based search when AI is not available.
    /// Title matches are weighted ~3x detail matches so the FAQ whose
    /// question best matches the query rises to the top.
    func searchFAQs(query: String) -> [FAQ] {
        guard !query.isEmpty else { return faqs }

        let searchTerms = Self.tokenize(query)
        guard !searchTerms.isEmpty else { return faqs }

        let scored = faqs.map { faq -> (faq: FAQ, score: Int) in
            let title = faq.title.lowercased()
            let details = faq.details.lowercased()
            let score = searchTerms.reduce(0) { total, term in
                total + title.ranges(of: term).count * 3
                      + details.ranges(of: term).count
            }
            return (faq, score)
        }

        return scored
            .filter { $0.score > 0 }
            .sorted { $0.score > $1.score }
            .map { $0.faq }
    }
}
