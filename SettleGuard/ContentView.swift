//
//  ContentView.swift
//  SettleGuard
//

import SwiftUI

struct ContentView: View {
    @StateObject private var workspace = SettlementWorkspace()
    @State private var importingSource: SourceKind?
    @State private var isFileImporterPresented = false

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $workspace.selectedTab, run: workspace.run)
        } detail: {
            VStack(spacing: 0) {
                TopToolbar(workspace: workspace)
                Divider()
                Group {
                    switch workspace.selectedTab {
                    case .overview:
                        ImportOverviewView(
                            workspace: workspace,
                            importingSource: $importingSource,
                            isFileImporterPresented: $isFileImporterPresented
                        )
                    case .investigation:
                        InvestigationView(workspace: workspace)
                    case .recommendations:
                        RecommendationBoardView(workspace: workspace)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.settleBackground)
            }
        }
        .navigationTitle("SettleGuard")
        .fileImporter(
            isPresented: $isFileImporterPresented,
            allowedContentTypes: workspace.allowedFileTypes,
            allowsMultipleSelection: false
        ) { result in
            guard let source = importingSource else { return }
            importingSource = nil
            if case let .success(urls) = result, let url = urls.first {
                workspace.attach(url: url, for: source)
            }
        }
    }
}

private struct SidebarView: View {
    @Binding var selection: ReconciliationTab
    let run: ReconciliationRun?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("SettleGuard")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.settleInk)
                Text("Settlement reconciliation")
                    .font(.caption)
                    .foregroundStyle(Color.settleMuted)
            }
            .padding(.horizontal, 14)
            .padding(.top, 18)

            List(selection: $selection) {
                Section("Workspace") {
                    ForEach(ReconciliationTab.allCases) { tab in
                        Label(tab.rawValue, systemImage: icon(for: tab))
                            .tag(tab)
                    }
                }

                Section("Run Stages") {
                    ForEach(WorkflowStage.allCases) { stage in
                        Label(stage.rawValue, systemImage: stage.systemImage)
                            .foregroundStyle(stage == .review && run != nil ? Color.settleRed : Color.settleMuted)
                    }
                }
            }
            .listStyle(.sidebar)

            if let run {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Active Run")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.settleMuted)
                    Text(run.dateRange)
                        .font(.callout.weight(.medium))
                    HStack {
                        Label("\(run.exceptions.count) exceptions", systemImage: "exclamationmark.triangle")
                        Spacer()
                        Text("\(run.highRiskCount) high")
                            .foregroundStyle(Color.settleRed)
                    }
                    .font(.caption)
                    .foregroundStyle(Color.settleMuted)
                }
                .padding(12)
                .background(Color.settleSurface)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
        }
        .background(Color.settleBackground)
        .navigationSplitViewColumnWidth(min: 220, ideal: 250)
    }

    private func icon(for tab: ReconciliationTab) -> String {
        switch tab {
        case .overview: "tray.and.arrow.down"
        case .investigation: "rectangle.split.3x1"
        case .recommendations: "checklist"
        }
    }
}

private struct TopToolbar: View {
    @ObservedObject var workspace: SettlementWorkspace

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(workspace.run?.name ?? "New settlement run")
                    .font(.headline)
                    .foregroundStyle(Color.settleInk)
                Text(workspace.run?.dateRange ?? "Load bank, network, and Marqeta files to begin")
                    .font(.caption)
                    .foregroundStyle(Color.settleMuted)
            }

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.settleSurface)
    }
}

private struct ImportOverviewView: View {
    @ObservedObject var workspace: SettlementWorkspace
    @Binding var importingSource: SourceKind?
    @Binding var isFileImporterPresented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Import & Overview")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(Color.settleInk)
                    Text("Upload normalized Excel, CSV, or PDF exports for the three settlement sources.")
                        .font(.callout)
                        .foregroundStyle(Color.settleMuted)
                }
                Spacer()
                Button {
                    workspace.analyze()
                } label: {
                    Label("Analyze", systemImage: "chart.bar.xaxis")
                }
                .controlSize(.large)
                .buttonStyle(.borderedProminent)
                .disabled(!workspace.canAnalyze || workspace.isAnalyzing)
            }

            HStack(spacing: 14) {
                ForEach(SourceKind.allCases) { source in
                    FileDropPanel(file: workspace.files[source] ?? .placeholder(for: source)) {
                        importingSource = source
                        isFileImporterPresented = true
                    }
                }
            }

            if let run = workspace.run {
                MetricStrip(metrics: run.metrics)
                ExceptionPreviewTable(workspace: workspace)
            } else {
                EmptyAnalysisState()
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct FileDropPanel: View {
    let file: UploadedFile
    let onChoose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: file.source.systemImage)
                    .font(.title2)
                    .foregroundStyle(file.isLoaded ? Color.settleTeal : Color.settleMuted)
                Spacer()
                StatusPill(text: file.isLoaded ? "Loaded" : "Required", color: file.isLoaded ? .settleTeal : .settleAmber)
            }

            Text(file.source.rawValue)
                .font(.headline)
                .foregroundStyle(Color.settleInk)

            Text(file.fileName ?? "Choose .xlsx, .csv, or .pdf")
                .font(.callout)
                .foregroundStyle(file.isLoaded ? Color.settleInk : Color.settleMuted)
                .lineLimit(1)

            Divider()

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 7) {
                metadata("Rows", file.rows == 0 ? "-" : "\(file.rows)")
                metadata("Dates", file.dateRange)
                metadata("Currency", file.currency)
                metadata("Status", file.status)
            }

            Button {
                onChoose()
            } label: {
                Label(file.isLoaded ? "Replace File" : "Upload File", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.bordered)
            .padding(.top, 2)
            .padding(.bottom, 10)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 230, alignment: .topLeading)
        .background(Color.settleSurface)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func metadata(_ title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(Color.settleMuted)
            Text(value)
                .foregroundStyle(Color.settleInk)
                .lineLimit(1)
        }
        .font(.caption)
    }
}

private struct EmptyAnalysisState: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 42))
                .foregroundStyle(Color.settleMuted)
            Text("Analysis results will appear here")
                .font(.headline)
            Text("Use the generated mock workbooks to exercise card settlement, ACH timing, returns, reversals, and trace mismatches.")
                .font(.callout)
                .foregroundStyle(Color.settleMuted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 560)
        }
        .frame(maxWidth: .infinity, minHeight: 260)
        .background(Color.settleSurface)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct MetricStrip: View {
    let metrics: [SummaryMetric]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(metrics) { metric in
                VStack(alignment: .leading, spacing: 6) {
                    Text(metric.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.settleMuted)
                    Text(metric.value)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(metric.tint)
                    Text(metric.detail)
                        .font(.caption)
                        .foregroundStyle(Color.settleMuted)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.settleSurface)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

private struct InvestigationView: View {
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

private struct InvestigationHeader: View {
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

private struct ExceptionsInvestigationPane: View {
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

private struct ExceptionQueue: View {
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

private struct ExceptionQueueRow: View {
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

private struct EvidenceTimeline: View {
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

private struct EvidenceGroupSection: View {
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

private struct EvidenceCard: View {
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

private struct CandidateMatchTable: View {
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

private struct ResolutionInspector: View {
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

private struct NormalInvestigationPane: View {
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

private struct NormalMetricStrip: View {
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

private struct MatchedRecordsTable: View {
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

private struct MatchedTableHeader: View {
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

private struct MatchedTableRow: View {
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

private struct MatchEvidenceInspector: View {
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

private struct RecommendationBoardView: View {
    @ObservedObject var workspace: SettlementWorkspace

    var body: some View {
        if workspace.run == nil {
            NoRunView()
        } else {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Recommendation Board")
                            .font(.system(size: 26, weight: .semibold))
                        Text("Resolve exceptions by action type before closing the run.")
                            .font(.callout)
                            .foregroundStyle(Color.settleMuted)
                    }
                    Spacer()
                    if let run = workspace.run {
                        StatusPill(text: "\(run.openAmount.currencyString) open", color: .settleRed)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)

                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(workspace.recommendationGroups) { group in
                            RecommendationColumn(group: group, selectedID: $workspace.selectedExceptionID)
                                .frame(width: 280)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                }

                if let selected = workspace.selectedException {
                    DetailDrawer(exception: selected)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 18)
                }
            }
            .background(Color.settleBackground)
            .textSelection(.enabled)
        }
    }
}

private struct RecommendationColumn: View {
    let group: RecommendationGroup
    @Binding var selectedID: ReconciliationException.ID?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(group.action.rawValue)
                    .font(.headline)
                    .foregroundStyle(group.action.color)
                Spacer()
                Text("\(group.exceptions.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.settleMuted)
            }

            ForEach(group.exceptions) { exception in
                Button {
                    selectedID = exception.id
                } label: {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Text(exception.reference)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                            Spacer()
                            SeverityDot(severity: exception.severity)
                        }
                        Text(exception.reason)
                            .font(.callout.weight(.medium))
                            .multilineTextAlignment(.leading)
                            .foregroundStyle(Color.settleInk)
                        HStack {
                            Text(exception.amount.currencyString)
                            Spacer()
                            Text("\(exception.confidence)%")
                        }
                        .font(.caption)
                        .foregroundStyle(Color.settleMuted)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(selectedID == exception.id ? Color.settleBlue.opacity(0.08) : Color.settleSurface)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(selectedID == exception.id ? Color.settleBlue : Color.settleLine))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(Color.settleSurface.opacity(0.65))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct DetailDrawer: View {
    let exception: ReconciliationException

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Selected Exception")
                    .font(.headline)
                Spacer()
                StatusPill(text: exception.recommendation.rawValue, color: exception.recommendation.color)
            }

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(exception.reference)
                        .font(.title3.weight(.semibold))
                    Text(exception.rationale)
                        .font(.callout)
                        .foregroundStyle(Color.settleMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Generated Analyst Note")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.settleMuted)
                    Text(exception.analystNote)
                        .font(.callout)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .background(Color.settleSurface)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .textSelection(.enabled)
    }
}

private struct ExceptionPreviewTable: View {
    @ObservedObject var workspace: SettlementWorkspace

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Open Exceptions")
                .font(.headline)

            VStack(spacing: 0) {
                TableHeader()
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(workspace.run?.exceptions ?? []) { exception in
                            Button {
                                workspace.selectedExceptionID = exception.id
                                workspace.selectedInvestigationTab = .exceptions
                                workspace.selectedTab = .investigation
                            } label: {
                                ExceptionTableRow(exception: exception)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 360)
            }
            .background(Color.settleSurface)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.settleLine))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct TableHeader: View {
    var body: some View {
        HStack(spacing: 14) {
            Text("Date").frame(width: 110, alignment: .leading)
            Text("Reference").frame(maxWidth: .infinity, alignment: .leading)
            Text("Amount").frame(width: 110, alignment: .trailing)
            Text("Reason").frame(maxWidth: .infinity, alignment: .leading)
            Text("Recommendation").frame(maxWidth: .infinity, alignment: .leading)
            Text("Risk").frame(width: 100, alignment: .leading)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(Color.settleMuted)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.settleLine.opacity(0.35))
        .frame(maxWidth: .infinity)
    }
}

private struct ExceptionTableRow: View {
    let exception: ReconciliationException

    var body: some View {
        HStack(spacing: 14) {
            Text(exception.date).frame(width: 110, alignment: .leading)
            Text(exception.reference).frame(maxWidth: .infinity, alignment: .leading)
            Text(exception.amount.currencyString).frame(width: 110, alignment: .trailing)
            Text(exception.reason).frame(maxWidth: .infinity, alignment: .leading)
            Text(exception.recommendation.rawValue).frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                SeverityDot(severity: exception.severity)
                Text(exception.severity.rawValue)
            }
            .frame(width: 100, alignment: .leading)
        }
        .font(.caption)
        .foregroundStyle(Color.settleInk)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.settleLine).frame(height: 1)
        }
    }
}

private struct SeverityDot: View {
    let severity: Severity

    var body: some View {
        Circle()
            .fill(severity.color)
            .frame(width: 8, height: 8)
            .accessibilityLabel(severity.rawValue)
    }
}

private struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

private struct NoRunView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray.and.arrow.down")
                .font(.system(size: 42))
                .foregroundStyle(Color.settleMuted)
            Text("No analysis run yet")
                .font(.headline)
            Text("Upload the three files on the overview page and run analysis.")
                .font(.callout)
                .foregroundStyle(Color.settleMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.settleBackground)
        .textSelection(.enabled)
    }
}

#Preview {
    ContentView()
}
