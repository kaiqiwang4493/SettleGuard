//
//  SettlementModels.swift
//  SettleGuard
//

import Foundation
import SwiftUI

enum SourceKind: String, CaseIterable, Identifiable {
    case bank = "Bank Statement"
    case network = "Card Network"
    case ledger = "Marqeta Ledger"

    var id: String { rawValue }

    var shortName: String {
        switch self {
        case .bank: "Bank"
        case .network: "Network"
        case .ledger: "Marqeta"
        }
    }

    var systemImage: String {
        switch self {
        case .bank: "building.columns"
        case .network: "creditcard"
        case .ledger: "list.bullet.rectangle"
        }
    }
}

enum WorkflowStage: String, CaseIterable, Identifiable {
    case importFiles = "Import"
    case mapFields = "Map Fields"
    case analyze = "Analyze"
    case review = "Review Exceptions"
    case close = "Close Run"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .importFiles: "tray.and.arrow.down"
        case .mapFields: "arrow.triangle.2.circlepath"
        case .analyze: "chart.bar.xaxis"
        case .review: "exclamationmark.triangle"
        case .close: "checkmark.seal"
        }
    }
}

enum ReconciliationTab: String, CaseIterable, Identifiable {
    case overview = "Import & Overview"
    case investigation = "Investigation"
    case recommendations = "Recommendation Board"

    var id: String { rawValue }
}

enum InvestigationTab: String, CaseIterable, Identifiable {
    case exceptions = "Exceptions"
    case normal = "Normal"

    var id: String { rawValue }
}

enum Severity: String, CaseIterable, Identifiable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .low: .settleTeal
        case .medium: .settleAmber
        case .high: .settleRed
        }
    }
}

enum RecommendationAction: String, CaseIterable, Identifiable {
    case noAction = "No Action"
    case wait = "Wait / Carry Forward"
    case bookAdjustment = "Book Adjustment"
    case contactBank = "Contact Bank"
    case contactNetwork = "Contact Network"
    case investigate = "Investigate Ledger"
    case dispute = "Dispute Workflow"
    case reverseFunding = "Reverse Funding Entry"
    case linkReversal = "Link Reversal"
    case manualReview = "Manual Review"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .noAction: .settleTeal
        case .wait: .settleBlue
        case .bookAdjustment: .settleAmber
        case .contactBank, .contactNetwork: .settleRed
        case .investigate, .dispute, .reverseFunding, .linkReversal, .manualReview: .settleInk
        }
    }
}

struct UploadedFile: Identifiable, Equatable {
    let id = UUID()
    let source: SourceKind
    var fileName: String?
    var url: URL?
    var rows: Int
    var dateRange: String
    var currency: String
    var status: String

    var isLoaded: Bool { fileName != nil }

    static func placeholder(for source: SourceKind) -> UploadedFile {
        UploadedFile(
            source: source,
            fileName: nil,
            url: nil,
            rows: 0,
            dateRange: "Not loaded",
            currency: "USD",
            status: "Waiting for file"
        )
    }
}

struct SummaryMetric: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let detail: String
    let tint: Color
}

struct EvidenceLine: Identifiable {
    let id = UUID()
    let group: String
    let source: SourceKind
    let title: String
    let amount: Decimal?
    let date: String
    let reference: String
    let status: String
}

struct ReconciliationException: Identifiable {
    let id = UUID()
    let reference: String
    let reason: String
    let amount: Decimal
    let currency: String
    let date: String
    let rail: String
    let network: String
    let severity: Severity
    let recommendation: RecommendationAction
    let confidence: Int
    let rationale: String
    let analystNote: String
    let evidence: [EvidenceLine]
}

struct MatchedRecord: Identifiable {
    let id = UUID()
    let date: String
    let rail: String
    let network: String
    let reference: String
    let bankAmount: Decimal
    let networkAmount: Decimal?
    let ledgerAmount: Decimal
    let matchType: String
    let confidence: Int
    let analystNote: String
    let evidence: [EvidenceLine]
}

struct RecommendationGroup: Identifiable {
    let id = UUID()
    let action: RecommendationAction
    let exceptions: [ReconciliationException]
}

struct ReconciliationRun {
    let name: String
    let dateRange: String
    let generatedAt: Date
    let metrics: [SummaryMetric]
    let exceptions: [ReconciliationException]
    let matchedRecords: [MatchedRecord]

    var openAmount: Decimal {
        exceptions
            .filter { $0.recommendation != .noAction }
            .map(\.amount)
            .reduce(Decimal.zero) { $0 + abs($1) }
    }

    var highRiskCount: Int {
        exceptions.filter { $0.severity == .high }.count
    }

    var matchedAmount: Decimal {
        matchedRecords.map { abs($0.bankAmount) }.reduce(Decimal.zero) { $0 + $1 }
    }
}

extension Decimal {
    var currencyString: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 2
        return formatter.string(from: self as NSDecimalNumber) ?? "$0.00"
    }
}

extension Color {
    static let settleBackground = Color(red: 0.965, green: 0.973, blue: 0.965)
    static let settleSurface = Color(red: 0.992, green: 0.992, blue: 0.984)
    static let settleInk = Color(red: 0.082, green: 0.122, blue: 0.141)
    static let settleMuted = Color(red: 0.345, green: 0.416, blue: 0.435)
    static let settleLine = Color(red: 0.824, green: 0.851, blue: 0.843)
    static let settleTeal = Color(red: 0.035, green: 0.455, blue: 0.412)
    static let settleBlue = Color(red: 0.169, green: 0.361, blue: 0.557)
    static let settleAmber = Color(red: 0.773, green: 0.486, blue: 0.114)
    static let settleRed = Color(red: 0.725, green: 0.188, blue: 0.157)
}
