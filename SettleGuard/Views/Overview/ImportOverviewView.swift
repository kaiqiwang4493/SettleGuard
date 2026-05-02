//
//  ImportOverviewView.swift
//  SettleGuard
//

import SwiftUI

struct ImportOverviewView: View {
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

struct FileDropPanel: View {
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

struct EmptyAnalysisState: View {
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

struct MetricStrip: View {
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

struct ExceptionPreviewTable: View {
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

struct TableHeader: View {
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

struct ExceptionTableRow: View {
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
