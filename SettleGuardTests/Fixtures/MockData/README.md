# SettleGuard MockData

This fixture set contains normalized analyst-export workbooks for manual testing:

- `bank_statement.xlsx`
- `network_settlement.xlsx`
- `marqeta_ledger.xlsx`

The files intentionally use business-friendly columns instead of proprietary Visa or Mastercard raw file layouts. All data is USD and uses US card settlement plus ACH lifecycle examples.

## Card Settlement Scenarios

| Reference | Expected result | Recommended action |
| --- | --- | --- |
| `MC-20260428-001` | Fully matched Mastercard purchase/refund/net settlement. | No action |
| `VI-20260429-001` | Bank posted T+1 after network settlement. | Wait / Carry Forward |
| `MC-20260430-001` | Fee variance: network fee is `-8.00`, ledger fee is `-6.00`. | Book Adjustment |
| `VI-20260501-001` | Network and bank match, but Marqeta ledger detail is missing. | Investigate / Book Adjustment |
| `MC-20260501-001` | Network and ledger match, but no bank drawdown exists. | Contact Bank |
| `VI-20260502-001` | Weekend timing: network date is Saturday, bank posts Monday. | Wait / Carry Forward |
| `VI-20260503-001` | Network refund exists, ledger only has purchase. | Investigate Ledger |
| `MC-20260504-001` | Chargeback/dispute amount appears in network and bank; ledger has related dispute receivable but not a full settlement lifecycle. | Dispute Workflow |

## ACH Scenarios

| Trace / Reference | Expected result | Recommended action |
| --- | --- | --- |
| `091000010000001` | ACH program funding initiated in ledger on 2026-05-05, bank posts on 2026-05-06. | Wait / Carry Forward |
| `091000010000002` | ACH customer refund credit settled and matched. | No action |
| `091000010000003` | Bank return `R01` appears for an open funding transfer. | Reverse Funding Entry / Investigate ACH Return |
| `091000010000004` | Bank return `R10` appears for an open ACH debit. | Investigate Unauthorized ACH Return |
| `091000010000008` + `091000010000005` | Original ACH funding settles, a duplicate funding is identified, and the bank posts a reversal against the duplicate trace. | Link Reversal To Original Transfer |
| `091000010000006` | Ledger has ACH refund pending with future settlement date and no bank posting yet. | Wait Until Effective Date |
| `091000019999999` vs `091000010000007` | Amount/date are close, but ACH traces differ. | Manual Review |

## ACH Matching Rules To Exercise

1. Match ACH by `ach_trace_number` first.
2. If no trace match exists, match by `reference`.
3. If neither is available, use a weak match on amount, date window, direction, and account.
4. Keep ACH rail separate from card network settlement.
5. Treat normal posting delay as timing until the allowed window expires.
6. Link returns and reversals to the original transfer when the trace/reference allows it.
