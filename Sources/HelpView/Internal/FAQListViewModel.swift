import SwiftUI

@MainActor
@Observable
class FAQListViewModel {
    var expandedFAQs: Set<UUID> = []
    var searchQuery: String = "" {
        didSet {
            // Deleting the text ends the search, just like the clear button.
            if searchQuery.isEmpty && !oldValue.isEmpty { resetResults() }
        }
    }
    var aiResponse: String = ""
    var relatedFAQs: [FAQ] = []
    var isLoadingAI: Bool = false

    var topics: [Topic] = []
    var filteredTopics: [Topic] = []
    var topicOrder: [String]?
    var localization: String = "Localizable"

    /// Topic section the list should scroll to next. The list resets it to nil once it has scrolled.
    var scrollTarget: Topic.ID?

    private let aiHelper = AIHelper()
    private var currentSearchTask: Task<Void, Never>?

    var isAppleIntelligenceAvailable: Bool { aiHelper.isAppleIntelligenceAvailable }

    func configure(with faqs: [FAQ], topicOrder: [String]? = nil, localization: String = "Localizable", appContext: String? = nil) {
        self.topicOrder = topicOrder
        self.localization = localization
        self.topics = FAQLoader.organizeIntoTopics(faqs, topicOrder: topicOrder, localization: localization)
        self.filteredTopics = topics
        aiHelper.configure(with: faqs, appContext: appContext)
    }

    func toggleFAQ(_ faqID: UUID) {
        if expandedFAQs.contains(faqID) {
            expandedFAQs.remove(faqID)
        } else {
            expandedFAQs.insert(faqID)
        }
    }

    func isFAQExpanded(_ faqID: UUID) -> Bool {
        expandedFAQs.contains(faqID)
    }

    func performSearch() async {
        guard !searchQuery.isEmpty else {
            resetResults()
            return
        }

        // Cancel any in-flight search
        currentSearchTask?.cancel()

        // Collapse all FAQs when starting a new search
        expandedFAQs = []

        // If AI is available, use it
        if aiHelper.isAppleIntelligenceAvailable {
            isLoadingAI = true
            aiResponse = "" // Clear previous response
            relatedFAQs = [] // Clear previous related FAQs

            let queryAtStart = searchQuery

            let task = Task {
                do {
                    let result = try await aiHelper.generateResponse(for: queryAtStart)

                    // Verify this search is still current before applying results
                    guard !Task.isCancelled, queryAtStart == searchQuery else { return }

                    aiResponse = result.answer
                    relatedFAQs = result.relatedFAQs
                    // Also update filteredTopics with related FAQs for state consistency
                    filteredTopics = FAQLoader.organizeIntoTopics(result.relatedFAQs, topicOrder: topicOrder, localization: localization)
                    isLoadingAI = false
                } catch {
                    guard !Task.isCancelled, queryAtStart == searchQuery else { return }
                    // AI failed — fall back to text-based search so the user still gets results
                    aiResponse = ""
                    relatedFAQs = []
                    let searchResults = aiHelper.searchFAQs(query: queryAtStart)
                    filteredTopics = FAQLoader.organizeIntoTopics(searchResults, topicOrder: topicOrder, localization: localization)
                    isLoadingAI = false
                }
            }
            currentSearchTask = task
            await task.value
        } else {
            // Use search instead
            let searchResults = aiHelper.searchFAQs(query: searchQuery)
            filteredTopics = FAQLoader.organizeIntoTopics(searchResults, topicOrder: topicOrder, localization: localization)
        }
    }

    /// Requests a scroll to the section for `rawTopic`, the untranslated topic name from the FAQ file.
    ///
    /// Topic titles are localized at load time, so `localize` must map the raw name the same way.
    /// An active search is cleared first so the section is actually on screen. Unknown topics are ignored.
    func scrollToTopic(named rawTopic: String, localize: (String) -> String) {
        let localized = localize(rawTopic)
        guard let topic = topics.first(where: { $0.title == localized || $0.title == rawTopic }) else { return }
        if !searchQuery.isEmpty || filteredTopics.count != topics.count {
            clearSearch()
        }
        scrollTarget = topic.id
    }

    func clearSearch() {
        searchQuery = ""
        resetResults()
    }

    /// Cancels any running search and shows every topic again, collapsed.
    private func resetResults() {
        currentSearchTask?.cancel()
        aiResponse = ""
        relatedFAQs = []
        expandedFAQs = []
        isLoadingAI = false
        filteredTopics = topics
    }
}
