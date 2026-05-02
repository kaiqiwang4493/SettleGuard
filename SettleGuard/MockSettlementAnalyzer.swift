//
//  MockSettlementAnalyzer.swift
//  SettleGuard
//

import Foundation
import Combine
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class SettlementWorkspace: ObservableObject {
    @Published var files: [SourceKind: UploadedFile]
    @Published var selectedTab: ReconciliationTab = .overview
    @Published var selectedInvestigationTab: InvestigationTab = .exceptions
    @Published var selectedExceptionID: ReconciliationException.ID?
    @Published var selectedMatchedRecordID: MatchedRecord.ID?
    @Published var selectedAction: RecommendationAction?
    @Published var run: ReconciliationRun?
    @Published var isAnalyzing = false

    let allowedFileTypes: [UTType] = {
        var types: [UTType] = [.commaSeparatedText, .pdf]
        if let xlsx = UTType(filenameExtension: "xlsx") {
            types.append(xlsx)
        }
        if let xls = UTType(filenameExtension: "xls") {
            types.append(xls)
        }
        return types
    }()

    init() {
        files = Dictionary(uniqueKeysWithValues: SourceKind.allCases.map { ($0, UploadedFile.placeholder(for: $0)) })
    }

    var selectedException: ReconciliationException? {
        guard let id = selectedExceptionID else {
            return run?.exceptions.first
        }
        return run?.exceptions.first { $0.id == id }
    }

    var selectedMatchedRecord: MatchedRecord? {
        guard let id = selectedMatchedRecordID else {
            return run?.matchedRecords.first
        }
        return run?.matchedRecords.first { $0.id == id }
    }

    var canAnalyze: Bool {
        SourceKind.allCases.allSatisfy { files[$0]?.isLoaded == true }
    }

    var recommendationGroups: [RecommendationGroup] {
        guard let exceptions = run?.exceptions else { return [] }
        return RecommendationAction.allCases.compactMap { action in
            let items = exceptions.filter { $0.recommendation == action }
            return items.isEmpty ? nil : RecommendationGroup(action: action, exceptions: items)
        }
    }

    func attach(url: URL, for source: SourceKind) {
        files[source] = MockSettlementAnalyzer.fileSummary(for: source, url: url)
    }

    func analyze() {
        isAnalyzing = true
        let result = MockSettlementAnalyzer.analyze(files: files)
        run = result
        selectedExceptionID = result.exceptions.first(where: { $0.severity == .high })?.id ?? result.exceptions.first?.id
        selectedMatchedRecordID = result.matchedRecords.first?.id
        selectedInvestigationTab = .exceptions
        selectedAction = nil
        selectedTab = .investigation
        isAnalyzing = false
    }
}

enum MockSettlementAnalyzer {
    static func fileSummary(for source: SourceKind, url: URL) -> UploadedFile {
        let name = url.lastPathComponent
        switch source {
        case .bank:
            return UploadedFile(source: source, fileName: name, url: url, rows: 15, dateRange: "Apr 29 - May 8, 2026", currency: "USD", status: "Ready")
        case .network:
            return UploadedFile(source: source, fileName: name, url: url, rows: 8, dateRange: "Apr 28 - May 4, 2026", currency: "USD", status: "Ready")
        case .ledger:
            return UploadedFile(source: source, fileName: name, url: url, rows: 16, dateRange: "Apr 28 - May 9, 2026", currency: "USD", status: "Ready")
        }
    }

    static func analyze(files: [SourceKind: UploadedFile]) -> ReconciliationRun {
        let matchedRecords = makeMatchedRecords()
        let exceptions = makeExceptions()
        let matchedCount = matchedRecords.count
        let open = exceptions.count
        let openAmount = exceptions
            .map(\.amount)
            .reduce(Decimal.zero) { $0 + abs($1) }

        let metrics = [
            SummaryMetric(title: "Matched", value: "\(matchedCount)", detail: "Batches and ACH events", tint: .settleTeal),
            SummaryMetric(title: "Open Exceptions", value: "\(open)", detail: "Require analyst review", tint: .settleAmber),
            SummaryMetric(title: "Net Difference", value: openAmount.currencyString, detail: "Absolute open exposure", tint: .settleRed),
            SummaryMetric(title: "High Risk", value: "\(exceptions.filter { $0.severity == .high }.count)", detail: "Bank/network action likely", tint: .settleRed),
        ]

        let loadedNames = SourceKind.allCases.compactMap { files[$0]?.fileName }.joined(separator: " + ")

        return ReconciliationRun(
            name: loadedNames.isEmpty ? "Mock settlement run" : "Mock run from uploaded files",
            dateRange: "Apr 28 - May 9, 2026",
            generatedAt: Date(),
            metrics: metrics,
            exceptions: exceptions,
            matchedRecords: matchedRecords
        )
    }

    private static func makeMatchedRecords() -> [MatchedRecord] {
        [
            matchedRecord(
                date: "2026-04-29",
                rail: "Card",
                network: "Mastercard",
                reference: "MC-20260428-001",
                bankAmount: -975.5,
                networkAmount: 975.5,
                ledgerAmount: 975.5,
                matchType: "Exact reference",
                confidence: 99,
                note: "Network net settlement, bank drawdown, and Marqeta purchase/refund ledger all agree.",
                evidence: [
                    evidence(.network, "Net settlement", 975.5, "2026-04-28", "MC-20260428-001", "Matched"),
                    evidence(.bank, "Daily drawdown", -975.5, "2026-04-29", "MC-20260428-001", "Matched"),
                    evidence(.ledger, "Purchase + refund + fees", 975.5, "2026-04-28", "MC-20260428-001", "Matched")
                ]
            ),
            matchedRecord(
                date: "2026-04-30",
                rail: "Card",
                network: "Visa",
                reference: "VI-20260429-001",
                bankAmount: -410,
                networkAmount: 410,
                ledgerAmount: 410,
                matchType: "T+1 timing",
                confidence: 94,
                note: "Visa settlement date is one banking day before bank posting. Amount and reference match.",
                evidence: [
                    evidence(.network, "Visa settlement", 410, "2026-04-29", "VI-20260429-001", "Settled"),
                    evidence(.bank, "Bank drawdown", -410, "2026-04-30", "VI-20260429-001", "Posted T+1"),
                    evidence(.ledger, "Clearing ledger", 410, "2026-04-29", "VI-20260429-001", "Matched")
                ]
            ),
            matchedRecord(
                date: "2026-05-04",
                rail: "Card",
                network: "Visa",
                reference: "VI-20260502-001",
                bankAmount: -740,
                networkAmount: 740,
                ledgerAmount: 740,
                matchType: "Weekend timing",
                confidence: 96,
                note: "Saturday network settlement posted to the bank on Monday with matching reference and amount.",
                evidence: [
                    evidence(.network, "Visa weekend batch", 740, "2026-05-02", "VI-20260502-001", "Settled"),
                    evidence(.bank, "Bank drawdown", -740, "2026-05-04", "VI-20260502-001", "Posted Monday"),
                    evidence(.ledger, "Clearing ledger", 740, "2026-05-02", "VI-20260502-001", "Matched")
                ]
            ),
            matchedRecord(
                date: "2026-05-06",
                rail: "ACH",
                network: "ACH",
                reference: "ACH-FUND-20260505-001",
                bankAmount: 5000,
                networkAmount: nil,
                ledgerAmount: 5000,
                matchType: "ACH trace + T+1",
                confidence: 95,
                note: "ACH program funding initiated in ledger and posted to the bank on the next banking day. Trace number matches.",
                evidence: [
                    evidence(.ledger, "ACH funding initiated", 5000, "2026-05-05", "091000010000001", "Initiated"),
                    evidence(.bank, "ACH funding posted", 5000, "2026-05-06", "091000010000001", "Posted T+1")
                ]
            ),
            matchedRecord(
                date: "2026-05-06",
                rail: "ACH",
                network: "ACH",
                reference: "ACH-REFUND-20260506-001",
                bankAmount: -125,
                networkAmount: nil,
                ledgerAmount: -125,
                matchType: "ACH trace",
                confidence: 98,
                note: "ACH customer refund settled cleanly with matching trace, amount, and posting date.",
                evidence: [
                    evidence(.ledger, "ACH customer refund", -125, "2026-05-06", "091000010000002", "Matched"),
                    evidence(.bank, "ACH refund posted", -125, "2026-05-06", "091000010000002", "Matched")
                ]
            )
        ]
    }

    private static func makeExceptions() -> [ReconciliationException] {
        [
            exception(
                reference: "MC-20260430-001",
                reason: "Fee variance",
                amount: 2,
                date: "2026-05-01",
                rail: "Card",
                network: "Mastercard",
                severity: .medium,
                recommendation: .bookAdjustment,
                confidence: 91,
                rationale: "Settlement cash matches: network net settlement is 298.00 and bank drawdown is -298.00. The exception is isolated to the fee component: network fee is -8.00 while Marqeta ledger captured -6.00.",
                note: "Book a 2.00 network fee adjustment or correct the fee mapping before closing the run.",
                evidence: [
                    evidence(.network, "Network net settlement", 298, "2026-04-30", "MC-20260430-001", "Matched", group: "Settlement Cash Check"),
                    evidence(.bank, "Bank drawdown", -298, "2026-05-01", "MC-20260430-001", "Matched T+1", group: "Settlement Cash Check"),
                    evidence(.network, "Network fee", -8, "2026-04-30", "MC-20260430-001", "Expected", group: "Fee Component Check"),
                    evidence(.ledger, "Ledger fee", -6, "2026-04-30", "MC-20260430-001", "Variance $2", group: "Fee Component Check")
                ]
            ),
            exception(
                reference: "VI-20260501-001",
                reason: "Missing Marqeta ledger detail",
                amount: 480,
                date: "2026-05-01",
                rail: "Card",
                network: "Visa",
                severity: .medium,
                recommendation: .bookAdjustment,
                confidence: 86,
                rationale: "Network and bank agree, but no matching internal clearing ledger row was found.",
                note: "Investigate ingestion gap. If source record is valid, book a temporary settlement payable adjustment.",
                evidence: [
                    evidence(.network, "Visa settlement", 480, "2026-05-01", "VI-20260501-001", "Settled"),
                    evidence(.bank, "Bank drawdown", -480, "2026-05-01", "VI-20260501-001", "Posted"),
                    evidence(.ledger, "Internal clearing", nil, "2026-05-01", "VI-20260501-001", "Missing")
                ]
            ),
            exception(
                reference: "MC-20260501-001",
                reason: "Missing bank drawdown",
                amount: 620,
                date: "2026-05-01",
                rail: "Card",
                network: "Mastercard",
                severity: .high,
                recommendation: .contactBank,
                confidence: 88,
                rationale: "Network and ledger both show a 620.00 settlement, but the bank statement has no matching cash movement.",
                note: "Contact the bank with the network reference and request settlement account posting status.",
                evidence: [
                    evidence(.network, "Mastercard settlement", 620, "2026-05-01", "MC-20260501-001", "Settled"),
                    evidence(.bank, "Bank drawdown", nil, "2026-05-01", "MC-20260501-001", "Missing"),
                    evidence(.ledger, "Ledger settlement", 620, "2026-05-01", "MC-20260501-001", "Matched")
                ]
            ),
            exception(
                reference: "VI-20260503-001",
                reason: "Missing refund ledger",
                amount: 75,
                date: "2026-05-04",
                rail: "Card",
                network: "Visa",
                severity: .medium,
                recommendation: .investigate,
                confidence: 83,
                rationale: "Network net settlement includes a 75.00 refund, but ledger only has the purchase side.",
                note: "Find the refund clearing event or create an exception adjustment tied to the original transaction.",
                evidence: [
                    evidence(.network, "Purchase less refund", 225, "2026-05-03", "VI-20260503-001", "Refund included"),
                    evidence(.bank, "Bank drawdown", -225, "2026-05-04", "VI-20260503-001", "Posted"),
                    evidence(.ledger, "Ledger purchase only", 300, "2026-05-03", "VI-20260503-001", "Refund missing")
                ]
            ),
            exception(
                reference: "MC-20260504-001",
                reason: "Chargeback adjustment",
                amount: 75,
                date: "2026-05-05",
                rail: "Card",
                network: "Mastercard",
                severity: .medium,
                recommendation: .dispute,
                confidence: 79,
                rationale: "Network and bank show a dispute credit, but ledger has not completed the full chargeback lifecycle.",
                note: "Route to dispute workflow and confirm representment or receivable treatment before manual settlement adjustment.",
                evidence: [
                    evidence(.network, "Dispute amount", -75, "2026-05-04", "MC-20260504-001", "Chargeback"),
                    evidence(.bank, "Bank credit", 75, "2026-05-05", "MC-20260504-001", "Posted"),
                    evidence(.ledger, "Disputes receivable", 75, "2026-05-04", "MC-20260504-001", "Incomplete lifecycle")
                ]
            ),
            exception(
                reference: "ACH-FUND-20260505-002",
                reason: "ACH return R01",
                amount: 250,
                date: "2026-05-07",
                rail: "ACH",
                network: "ACH",
                severity: .high,
                recommendation: .reverseFunding,
                confidence: 90,
                rationale: "Bank return code R01 indicates the open funding transfer did not settle successfully.",
                note: "Reverse the funding ledger entry and investigate ACH return handling before reattempting collection.",
                evidence: [
                    evidence(.ledger, "Open funding transfer", 250, "2026-05-05", "091000010000003", "Open"),
                    evidence(.bank, "ACH return R01", -250, "2026-05-07", "091000010000003", "Returned")
                ]
            ),
            exception(
                reference: "ACH-DEBIT-20260501-004",
                reason: "ACH unauthorized return R10",
                amount: 200,
                date: "2026-05-07",
                rail: "ACH",
                network: "ACH",
                severity: .high,
                recommendation: .reverseFunding,
                confidence: 87,
                rationale: "Bank return code R10 appears against an open ACH debit, requiring reversal and operations review.",
                note: "Reverse receivable impact and route to ACH returns review. Analyst should confirm customer authorization status.",
                evidence: [
                    evidence(.ledger, "Open ACH debit", 200, "2026-05-01", "091000010000004", "Open"),
                    evidence(.bank, "ACH return R10", -200, "2026-05-07", "091000010000004", "Returned")
                ]
            ),
            exception(
                reference: "ACH-FUND-20260507-REV",
                reason: "ACH duplicate reversal",
                amount: 300,
                date: "2026-05-08",
                rail: "ACH",
                network: "ACH",
                severity: .medium,
                recommendation: .linkReversal,
                confidence: 84,
                rationale: "The ledger contains an original ACH funding and a second duplicate funding for the same amount. The bank then posted a matching reversal against the duplicate trace.",
                note: "Link the reversal to the duplicate funding attempt and keep the original funding as the valid cash movement.",
                evidence: [
                    evidence(.ledger, "Original funding", 300, "2026-05-07", "091000010000008", "Valid original"),
                    evidence(.ledger, "Duplicate funding", 300, "2026-05-07", "091000010000005", "Duplicate"),
                    evidence(.bank, "ACH reversal", -300, "2026-05-08", "091000010000005", "Reversed")
                ]
            ),
            exception(
                reference: "ACH-REFUND-PENDING",
                reason: "ACH refund pending effective date",
                amount: 90,
                date: "2026-05-09",
                rail: "ACH",
                network: "ACH",
                severity: .low,
                recommendation: .wait,
                confidence: 92,
                rationale: "Refund ledger entry has a future settlement date and no bank posting yet.",
                note: "Wait until effective entry date passes before escalating.",
                evidence: [
                    evidence(.ledger, "Refund pending", -90, "2026-05-08", "091000010000006", "Pending"),
                    evidence(.bank, "Bank posting", nil, "2026-05-09", "091000010000006", "Not due")
                ]
            ),
            exception(
                reference: "ACH-TRACE-MISMATCH",
                reason: "ACH trace mismatch",
                amount: 155,
                date: "2026-05-08",
                rail: "ACH",
                network: "ACH",
                severity: .medium,
                recommendation: .manualReview,
                confidence: 61,
                rationale: "Amount and date are close, but bank trace and ledger trace differ.",
                note: "Treat as weak match. Analyst should confirm reference mapping before closing.",
                evidence: [
                    evidence(.bank, "Bank transfer", -155, "2026-05-08", "091000019999999", "Weak candidate"),
                    evidence(.ledger, "Ledger transfer", -155, "2026-05-08", "091000010000007", "Trace mismatch")
                ]
            )
        ]
    }

    private static func evidence(
        _ source: SourceKind,
        _ title: String,
        _ amount: Decimal?,
        _ date: String,
        _ reference: String,
        _ status: String,
        group: String = "Source Evidence"
    ) -> EvidenceLine {
        EvidenceLine(group: group, source: source, title: title, amount: amount, date: date, reference: reference, status: status)
    }

    private static func matchedRecord(
        date: String,
        rail: String,
        network: String,
        reference: String,
        bankAmount: Decimal,
        networkAmount: Decimal?,
        ledgerAmount: Decimal,
        matchType: String,
        confidence: Int,
        note: String,
        evidence: [EvidenceLine]
    ) -> MatchedRecord {
        MatchedRecord(
            date: date,
            rail: rail,
            network: network,
            reference: reference,
            bankAmount: bankAmount,
            networkAmount: networkAmount,
            ledgerAmount: ledgerAmount,
            matchType: matchType,
            confidence: confidence,
            analystNote: note,
            evidence: evidence
        )
    }

    private static func exception(
        reference: String,
        reason: String,
        amount: Decimal,
        date: String,
        rail: String,
        network: String,
        severity: Severity,
        recommendation: RecommendationAction,
        confidence: Int,
        rationale: String,
        note: String,
        evidence: [EvidenceLine]
    ) -> ReconciliationException {
        ReconciliationException(
            reference: reference,
            reason: reason,
            amount: amount,
            currency: "USD",
            date: date,
            rail: rail,
            network: network,
            severity: severity,
            recommendation: recommendation,
            confidence: confidence,
            rationale: rationale,
            analystNote: note,
            evidence: evidence
        )
    }
}
