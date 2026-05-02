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

#Preview {
    ContentView()
}

