import Foundation

/// App-wide settings for HelpView.
@MainActor
public enum HelpViewConfiguration {
    /// Whether HelpView may use Apple Intelligence (on-device Foundation Models) to answer
    /// search queries. Defaults to `true`.
    ///
    /// Set it to `false` before showing any HelpView UI to turn off every AI-generated answer.
    /// Search then uses plain keyword matching over the FAQ. Use this where AI-generated content
    /// needs regulatory approval, e.g. the China mainland App Store storefront.
    public static var isAIEnabled: Bool = true
}
