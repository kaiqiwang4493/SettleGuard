//
//  RecommendationBoardView.swift
//  SettleGuard
//

import SwiftUI

struct RecommendationBoardView: View {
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

struct RecommendationColumn: View {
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

struct DetailDrawer: View {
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
