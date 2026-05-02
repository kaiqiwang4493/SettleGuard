//
//  SidebarView.swift
//  SettleGuard
//

import SwiftUI

struct SidebarView: View {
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

struct TopToolbar: View {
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
