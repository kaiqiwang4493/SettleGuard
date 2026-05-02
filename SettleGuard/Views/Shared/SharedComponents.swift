//
//  SharedComponents.swift
//  SettleGuard
//

import SwiftUI

struct SeverityDot: View {
    let severity: Severity

    var body: some View {
        Circle()
            .fill(severity.color)
            .frame(width: 8, height: 8)
            .accessibilityLabel(severity.rawValue)
    }
}

struct StatusPill: View {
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

struct NoRunView: View {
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
