# SettleGuard

SettleGuard is a macOS prototype for settlement reconciliation analysts. It helps compare three settlement sources:

- Bank statement exports
- Card network settlement exports
- Internal Marqeta ledger exports

The app is designed around exception investigation: upload source files, run reconciliation, review unmatched or partially matched records, and see recommended next actions for each issue.

## What It Does

SettleGuard focuses on analyst workflows for card settlement and ACH movement review:

- Imports normalized Excel, CSV, or PDF-style exports for the three source systems.
- Summarizes matched records, open exceptions, net exposure, and high-risk issues.
- Separates exception investigation from normal matched record review.
- Shows source evidence for each exception.
- Groups component-level variances separately from cash settlement checks, so a bank drawdown is not confused with a fee, interchange, refund, or dispute component.
- Provides recommended resolutions such as:
  - `Book Adjustment`
  - `Contact Bank`
  - `Wait / Carry Forward`
  - `Investigate Ledger`
  - `Dispute Workflow`
  - `Reverse Funding Entry`
  - `Link Reversal`
  - `Manual Review`

## Current Scope

This is a v1 prototype. It uses generated mock workbooks and a mock analyzer so product behavior, UI, and settlement logic can be reviewed before connecting to production data sources.

The app does not currently parse proprietary Visa, Mastercard, bank, or Marqeta production file formats. Instead, it uses normalized analyst-export style files that model the business meaning of those sources.

## Mock Data

Mock workbooks live in:

```text
SettleGuardTests/Fixtures/MockData/
```

Included files:

- `bank_statement.xlsx`
- `network_settlement.xlsx`
- `marqeta_ledger.xlsx`

The fixture data covers:

- Fully matched card settlement
- Bank T+1 timing
- Weekend posting timing
- Missing bank drawdown
- Missing internal ledger detail
- Fee variance
- Missing refund ledger
- Chargeback/dispute lifecycle mismatch
- ACH funding timing
- ACH refund settlement
- ACH return codes such as `R01` and `R10`
- ACH duplicate reversal
- ACH refund pending effective date
- ACH trace mismatch

For more detail, see:

```text
SettleGuardTests/Fixtures/MockData/README.md
```

## ACH Matching Logic

ACH is handled as a separate rail from card settlement. The intended matching priority is:

1. Match by `ach_trace_number`.
2. Fall back to `reference`.
3. Use weak matching on amount, date window, direction, and account.
4. Treat expected timing differences as carry-forward items until the configured window expires.
5. Link returns and reversals back to the original transfer whenever the trace or reference allows it.

The app is intended to support analyst review. It does not provide legal, compliance, or final operational advice for ACH return handling.

## Project Structure

```text
SettleGuard/
  Assets.xcassets/              App icon and app assets
  ContentView.swift             Main SwiftUI UI
  MockSettlementAnalyzer.swift  Mock reconciliation engine and scenario data
  SettlementModels.swift        Domain models
  SettleGuardApp.swift          macOS app entry point

SettleGuardTests/
  Fixtures/MockData/            Generated Excel fixture files

Tools/
  generate_mock_data.mjs        Generates the mock Excel workbooks
```

## Requirements

- macOS
- Xcode
- SwiftUI/macOS target support

The project is a native macOS SwiftUI app.

## Running The App

Open the project in Xcode:

```text
SettleGuard.xcodeproj
```

Then select the `SettleGuard` scheme and run it on `My Mac`.

From the app:

1. Open `Import & Overview`.
2. Upload the three mock workbooks from `SettleGuardTests/Fixtures/MockData/`.
3. Click `Analyze`.
4. Review summary metrics, open exceptions, investigation details, and recommendations.

## Regenerating Mock Workbooks

Run:

```bash
node Tools/generate_mock_data.mjs
```

This rewrites the Excel fixture files under:

```text
SettleGuardTests/Fixtures/MockData/
```

## Build Verification

Command-line build:

```bash
xcodebuild -project SettleGuard.xcodeproj -scheme SettleGuard -destination 'platform=macOS' build
```

## Notes

- The app icon is a custom generated icon inspired by enterprise fintech visual language.
- The mock data is intentionally synthetic and should not be treated as production settlement data.
- Recommendation logic is product/prototype logic for analyst workflow design, not a final accounting policy engine.
