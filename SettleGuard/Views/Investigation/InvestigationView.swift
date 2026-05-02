//
//  InvestigationView.swift
//  SettleGuard
//

import SwiftUI

struct InvestigationView: View {
    @ObservedObject var workspace: SettlementWorkspace

    var body: some View {
        if workspace.run == nil {
            NoRunView()
        } else {
            VStack(spacing: 0) {
                InvestigationHeader(workspace: workspace)
                Divider()
                switch workspace.selectedInvestigationTab {
                case .exceptions:
                    ExceptionsInvestigationPane(workspace: workspace)
                case .normal:
                    NormalInvestigationPane(workspace: workspace)
                }
            }
        }
    }
}

struct InvestigationHeader: View {
    @ObservedObject var workspace: SettlementWorkspace

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Investigation")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(Color.settleInk)
                    .lineLimit(1)
                Text("Review unresolved exceptions or inspect normal matched records.")
                    .font(.callout)
                    .foregroundStyle(Color.settleMuted)
                    .lineLimit(1)
            }
            .layoutPriority(1)

            Spacer()

            Picker("Investigation View", selection: $workspace.selectedInvestigationTab) {
                Text("Exceptions \(workspace.run?.exceptions.count ?? 0)").tag(InvestigationTab.exceptions)
                Text("Normal \(workspace.run?.matchedRecords.count ?? 0)").tag(InvestigationTab.normal)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 260)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Color.settleBackground)
    }
}

struct ExceptionsInvestigationPane: View {
    @ObservedObject var workspace: SettlementWorkspace

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ExceptionQueue(workspace: workspace)
                    .frame(width: 300)
                Divider()
                EvidenceTimeline(exception: workspace.selectedException)
                    .frame(width: 560)
                Divider()
                ResolutionInspector(exception: workspace.selectedException)
                    .frame(width: 360)
            }
            .frame(minWidth: 1220, maxHeight: .infinity)
        }
    }
}

struct ExceptionQueue: View {
    @ObservedObject var workspace: SettlementWorkspace

    var grouped: [(String, [ReconciliationException])] {
        let exceptions = workspace.run?.exceptions ?? []
        let reasons = Array(Set(exceptions.map(\.reason))).sorted()
        return reasons.map { reason in
            (reason, exceptions.filter { $0.reason == reason })
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Exception Queue")
                .font(.headline)
                .padding(.horizontal, 14)
                .padding(.top, 14)

            List(selection: $workspace.selectedExceptionID) {
                ForEach(grouped, id: \.0) { reason, items in
                    Section(reason) {
                        ForEach(items) { item in
                            ExceptionQueueRow(exception: item)
                                .tag(item.id)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
        }
        .background(Color.settleSurface)
    }
}

struct ExceptionQueueRow: View {
    let exception: ReconciliationException

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(exception.reference)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                SeverityDot(severity: exception.severity)
            }
            HStack {
                Text(exception.amount.currencyString)
                Spacer()
                Text(exception.rail)
            }
            .font(.caption)
            .foregroundStyle(Color.settleMuted)
        }
        .padding(.vertical, 4)
    }
}

struct EvidenceTimeline: View {
    let exception: ReconciliationException?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let exception {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(exception.reason)
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(Color.settleInk)
                            Spacer()
                            StatusPill(text: exception.severity.rawValue, color: exception.severity.color)
                        }
                        Text("\(exception.reference) | \(exception.network) | \(exception.date)")
                            .font(.callout)
                            .foregroundStyle(Color.settleMuted)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(groupedEvidence(for: exception), id: \.title) { group in
                            EvidenceGroupSection(title: group.title, lines: group.lines)
                        }
                    }

                    CandidateMatchTable(exception: exception)
                }
            }
            .padding(20)
        }
        .background(Color.settleBackground)
        .textSelection(.enabled)
    }

    private func groupedEvidence(for exception: ReconciliationException) -> [(title: String, lines: [EvidenceLine])] {
        exception.evidence.reduce(into: []) { groups, line in
            if let index = groups.firstIndex(where: { $0.title == line.group }) {
                groups[index].lines.append(line)
            } else {
                groups.append((title: line.group, lines: [line]))
            }
        }
    }
}

struct EvidenceGroupSection: View {
    let title: String
    let lines: [EvidenceLine]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if title != "Source Evidence" {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.settleMuted)
            }

            VStack(spacing: 10) {
                ForEach(lines) { line in
                    EvidenceCard(line: line)
                }
            }
        }
    }
}

struct EvidenceCard: View {
    let line: EvidenceLine

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: line.source.systemImage)
                .frame(width: 28, height: 28)
                .foregroundStyle(Color.settleBlue)
                .background(Color.settleBlue.opacity(0.09))
                .clipShape(RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 4) {
                Text(line.source.shortName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.settleMuted)
                Text(line.title)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(Color.settleInk)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(line.amount?.currencyString ?? "Missing")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(line.amount == nil ? Color.settleRed : Color.settleInk)
                Text(line.date)
                    .font(.caption)
                    .foregroundStyle(Color.settleMuted)
            }

            StatusPill(text: line.status, color: line.amount == nil ? .settleRed : .settleTeal)
        }
        .padding(12)
        .background(Color.settleSurface)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct CandidateMatchTable: View {
    let exception: ReconciliationException

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Source Comparison")
                .font(.headline)

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                GridRow {
                    Text("Check").fontWeight(.semibold)
                    Text("Source").fontWeight(.semibold)
                    Text("Reference").fontWeight(.semibold)
                    Text("Amount").fontWeight(.semibold)
                    Text("Status").fontWeight(.semibold)
                }
                .foregroundStyle(Color.settleMuted)
                .font(.caption)

                ForEach(exception.evidence) { line in
                    GridRow {
                        Text(line.group == "Source Evidence" ? "-" : line.group)
                        Text(line.source.shortName)
                        Text(line.reference)
                            .lineLimit(1)
                        Text(line.amount?.currencyString ?? "-")
                        Text(line.status)
                    }
                    .font(.caption)
                    .foregroundStyle(Color.settleInk)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.settleSurface)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

struct ResolutionInspector: View {
    let exception: ReconciliationException?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Recommended Resolution")
                .font(.headline)
                .padding(.top, 16)

            if let exception {
                StatusPill(text: exception.recommendation.rawValue, color: exception.recommendation.color)
                    .font(.callout)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Confidence")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.settleMuted)
                    ProgressView(value: Double(exception.confidence), total: 100)
                    Text("\(exception.confidence)%")
                        .font(.caption)
                        .foregroundStyle(Color.settleMuted)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Rationale")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.settleMuted)
                    Text(exception.rationale)
                        .font(.callout)
                        .foregroundStyle(Color.settleInk)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Analyst Note")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.settleMuted)
                    Text(exception.analystNote)
                        .font(.callout)
                        .foregroundStyle(Color.settleInk)
                }

                VStack(spacing: 8) {
                    resolutionButton("Create Journal Entry") {}
                        .disabled(exception.recommendation != .bookAdjustment && exception.recommendation != .reverseFunding)
                    resolutionButton("Contact Bank") {}
                        .disabled(exception.recommendation != .contactBank)
                    resolutionButton("Mark Timing Difference") {}
                        .disabled(exception.recommendation != .wait)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("Select an exception to see the recommended action.")
                    .foregroundStyle(Color.settleMuted)
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .background(Color.settleSurface)
        .textSelection(.enabled)
    }

    private func resolutionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .frame(width: 220)
        }
        .buttonStyle(.bordered)
    }
}

struct NormalInvestigationPane: View {
    @ObservedObject var workspace: SettlementWorkspace

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    NormalMetricStrip(run: workspace.run)
                    MatchedRecordsTable(workspace: workspace)
                }
                .padding(18)
                .frame(width: 850, alignment: .topLeading)
                .frame(maxHeight: .infinity, alignment: .topLeading)

                Divider()

                MatchEvidenceInspector(record: workspace.selectedMatchedRecord)
                    .frame(width: 370)
            }
            .frame(minWidth: 1220, maxHeight: .infinity)
        }
        .background(Color.settleBackground)
        .textSelection(.enabled)
    }
}

struct NormalMetricStrip: View {
    let run: ReconciliationRun?

    var timingMatches: Int {
        run?.matchedRecords.filter { $0.matchType.localizedCaseInsensitiveContains("timing") || $0.matchType.localizedCaseInsensitiveContains("T+1") }.count ?? 0
    }

    var cleanACH: Int {
        run?.matchedRecords.filter { $0.rail == "ACH" }.count ?? 0
    }

    var body: some View {
        HStack(spacing: 10) {
            normalMetric("Matched Batches", "\(run?.matchedRecords.count ?? 0)", "Clean source matches", .settleTeal)
            normalMetric("Matched Amount", run?.matchedAmount.currencyString ?? "$0.00", "Absolute bank amount", .settleBlue)
            normalMetric("Timing Matches", "\(timingMatches)", "Accepted date windows", .settleAmber)
            normalMetric("Clean ACH Events", "\(cleanACH)", "Trace matched", .settleTeal)
        }
    }

    private func normalMetric(_ title: String, _ value: String, _ detail: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.settleMuted)
            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(color)
            Text(detail)
                .font(.caption)
                .foregroundStyle(Color.settleMuted)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.settleSurface)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct MatchedRecordsTable: View {
    @ObservedObject var workspace: SettlementWorkspace

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Matched Records")
                    .font(.headline)
                    .foregroundStyle(Color.settleInk)
                Spacer()
                StatusPill(text: "Normal", color: .settleTeal)
            }

            ScrollView(.horizontal) {
                VStack(spacing: 0) {
                    MatchedTableHeader()
                    ForEach(workspace.run?.matchedRecords ?? []) { record in
                        Button {
                            workspace.selectedMatchedRecordID = record.id
                        } label: {
                            MatchedTableRow(record: record, isSelected: workspace.selectedMatchedRecordID == record.id)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(minWidth: 930, alignment: .leading)
            }
            .background(Color.settleSurface)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

struct MatchedTableHeader: View {
    var body: some View {
        HStack {
            Text("Date").frame(width: 96, alignment: .leading)
            Text("Rail").frame(width: 58, alignment: .leading)
            Text("Network").frame(width: 96, alignment: .leading)
            Text("Reference").frame(width: 170, alignment: .leading)
            Text("Bank").frame(width: 96, alignment: .trailing)
            Text("Network").frame(width: 96, alignment: .trailing)
            Text("Ledger").frame(width: 96, alignment: .trailing)
            Text("Match Type").frame(width: 124, alignment: .leading)
            Text("Conf.").frame(width: 54, alignment: .trailing)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(Color.settleMuted)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.settleLine.opacity(0.35))
    }
}

struct MatchedTableRow: View {
    let record: MatchedRecord
    let isSelected: Bool

    var body: some View {
        HStack {
            Text(record.date).frame(width: 96, alignment: .leading)
            Text(record.rail).frame(width: 58, alignment: .leading)
            Text(record.network).frame(width: 96, alignment: .leading)
            Text(record.reference).frame(width: 170, alignment: .leading)
            Text(record.bankAmount.currencyString).frame(width: 96, alignment: .trailing)
            Text(record.networkAmount?.currencyString ?? "-").frame(width: 96, alignment: .trailing)
            Text(record.ledgerAmount.currencyString).frame(width: 96, alignment: .trailing)
            Text(record.matchType).frame(width: 124, alignment: .leading)
            Text("\(record.confidence)%").frame(width: 54, alignment: .trailing)
        }
        .font(.caption)
        .foregroundStyle(Color.settleInk)
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(isSelected ? Color.settleBlue.opacity(0.08) : Color.clear)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.settleLine).frame(height: 1)
        }
    }
}

struct MatchEvidenceInspector: View {
    let record: MatchedRecord?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Match Evidence")
                    .font(.headline)
                    .padding(.top, 16)

                if let record {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(record.reference)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Color.settleInk)
                        Text("\(record.rail) | \(record.network) | \(record.date)")
                            .font(.caption)
                            .foregroundStyle(Color.settleMuted)
                    }

                    HStack {
                        StatusPill(text: record.matchType, color: record.matchType.localizedCaseInsensitiveContains("timing") ? .settleAmber : .settleTeal)
                        StatusPill(text: "\(record.confidence)%", color: .settleBlue)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(record.evidence) { line in
                            EvidenceCard(line: line)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Match Rule Used")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.settleMuted)
                        Text(matchRuleDescription(for: record))
                            .font(.callout)
                            .foregroundStyle(Color.settleInk)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Analyst Note")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.settleMuted)
                        Text(record.analystNote)
                            .font(.callout)
                            .foregroundStyle(Color.settleInk)
                    }
                } else {
                    Text("Select a matched record to inspect the source evidence.")
                        .font(.callout)
                        .foregroundStyle(Color.settleMuted)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
        }
        .background(Color.settleSurface)
        .textSelection(.enabled)
    }

    private func matchRuleDescription(for record: MatchedRecord) -> String {
        if record.rail == "ACH" {
            return "ACH trace number first, then reference and date window. This record matched without requiring manual exception handling."
        }
        if record.matchType.localizedCaseInsensitiveContains("timing") || record.matchType.localizedCaseInsensitiveContains("T+1") {
            return "Reference and amount matched across sources; posting date fell inside the accepted banking-day window."
        }
        return "Exact reference and amount matched across bank, network, and Marqeta ledger sources."
    }
}
