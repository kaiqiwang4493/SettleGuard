import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const artifactToolPath = require.resolve("@oai/artifact-tool", {
  paths: ["/Users/kaiqiwang/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules"],
});
const { SpreadsheetFile, Workbook } = await import(artifactToolPath);

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, "..");
const outputDir = path.join(repoRoot, "SettleGuardTests", "Fixtures", "MockData");

const workbooks = [
  {
    fileName: "bank_statement.xlsx",
    sheetName: "Bank Statement",
    title: "SettleGuard Mock Bank Statement",
    note: "Bank-posted cash movements for card settlement and ACH lifecycle testing.",
    headers: [
      "bank_line_id",
      "posting_date",
      "value_date",
      "account",
      "amount",
      "currency",
      "direction",
      "rail",
      "description",
      "reference",
      "ach_trace_number",
      "ach_return_code",
    ],
    rows: [
      ["B001", "2026-04-29", "2026-04-29", "SG-SETTLE-001", -975.5, "USD", "debit", "Card", "Mastercard daily settlement drawdown", "MC-20260428-001", "", ""],
      ["B002", "2026-04-30", "2026-04-30", "SG-SETTLE-001", -410, "USD", "debit", "Card", "Visa daily settlement drawdown posted T+1", "VI-20260429-001", "", ""],
      ["B003", "2026-05-01", "2026-05-01", "SG-SETTLE-001", -298, "USD", "debit", "Card", "Mastercard settlement with fee variance", "MC-20260430-001", "", ""],
      ["B004", "2026-05-01", "2026-05-01", "SG-SETTLE-001", -480, "USD", "debit", "Card", "Visa settlement missing ledger detail", "VI-20260501-001", "", ""],
      ["B005", "2026-05-04", "2026-05-04", "SG-SETTLE-001", -740, "USD", "debit", "Card", "Visa weekend settlement batch", "VI-20260502-001", "", ""],
      ["B006", "2026-05-04", "2026-05-04", "SG-SETTLE-001", -225, "USD", "debit", "Card", "Visa settlement missing refund ledger", "VI-20260503-001", "", ""],
      ["B007", "2026-05-05", "2026-05-05", "SG-SETTLE-001", 75, "USD", "credit", "Card", "Mastercard chargeback settlement credit", "MC-20260504-001", "", ""],
      ["B008", "2026-05-06", "2026-05-06", "SG-FUNDING-001", 5000, "USD", "credit", "ACH", "ACH program funding posted T+1", "ACH-FUND-20260505-001", "091000010000001", ""],
      ["B009", "2026-05-06", "2026-05-06", "SG-FUNDING-001", -125, "USD", "debit", "ACH", "ACH customer refund credit settled", "ACH-REFUND-20260506-001", "091000010000002", ""],
      ["B010", "2026-05-07", "2026-05-07", "SG-FUNDING-001", -250, "USD", "debit", "ACH", "ACH funding return insufficient funds", "ACH-FUND-20260505-002", "091000010000003", "R01"],
      ["B011", "2026-05-07", "2026-05-07", "SG-FUNDING-001", -200, "USD", "debit", "ACH", "ACH debit unauthorized return", "ACH-DEBIT-20260501-004", "091000010000004", "R10"],
      ["B012", "2026-05-08", "2026-05-08", "SG-FUNDING-001", 300, "USD", "credit", "ACH", "ACH original funding settled", "ACH-FUND-20260507-ORIG", "091000010000008", ""],
      ["B013", "2026-05-08", "2026-05-08", "SG-FUNDING-001", -300, "USD", "debit", "ACH", "ACH duplicate transfer reversal", "ACH-FUND-20260507-REV", "091000010000005", ""],
      ["B014", "2026-05-08", "2026-05-08", "SG-FUNDING-001", -155, "USD", "debit", "ACH", "ACH trace mismatch candidate", "ACH-TRACE-MISMATCH-BANK", "091000019999999", ""],
      ["B015", "2026-05-08", "2026-05-08", "SG-SETTLE-001", 42, "USD", "credit", "Manual", "Manual adjustment booked by bank", "BANK-MANUAL-ADJ-001", "", ""],
    ],
  },
  {
    fileName: "network_settlement.xlsx",
    sheetName: "Network Settlement",
    title: "SettleGuard Mock Network Settlement",
    note: "Visa and Mastercard normalized daily settlement summaries.",
    headers: [
      "network_line_id",
      "network",
      "settlement_date",
      "bin",
      "gross_purchase",
      "gross_refund",
      "interchange",
      "network_fee",
      "dispute_amount",
      "net_settlement",
      "currency",
      "reference",
    ],
    rows: [
      ["N001", "Mastercard", "2026-04-28", "543210", 1000, -50, 18, -7.5, 0, 975.5, "USD", "MC-20260428-001"],
      ["N002", "Visa", "2026-04-29", "412345", 420, 0, 0, -10, 0, 410, "USD", "VI-20260429-001"],
      ["N003", "Mastercard", "2026-04-30", "543210", 300, 0, 6, -8, 0, 298, "USD", "MC-20260430-001"],
      ["N004", "Visa", "2026-05-01", "412345", 480, 0, 0, 0, 0, 480, "USD", "VI-20260501-001"],
      ["N005", "Mastercard", "2026-05-01", "543210", 610, 0, 12, -2, 0, 620, "USD", "MC-20260501-001"],
      ["N006", "Visa", "2026-05-02", "412345", 750, 0, 0, -10, 0, 740, "USD", "VI-20260502-001"],
      ["N007", "Visa", "2026-05-03", "412345", 300, -75, 0, 0, 0, 225, "USD", "VI-20260503-001"],
      ["N008", "Mastercard", "2026-05-04", "543210", 0, 0, 0, 0, -75, -75, "USD", "MC-20260504-001"],
    ],
  },
  {
    fileName: "marqeta_ledger.xlsx",
    sheetName: "Marqeta Ledger",
    title: "SettleGuard Mock Marqeta Ledger",
    note: "Internal ledger export with card clearing, fees, disputes, ACH funding, returns, and reversals.",
    headers: [
      "ledger_id",
      "transaction_token",
      "network",
      "settlement_date",
      "post_date",
      "type",
      "amount",
      "interchange",
      "fee",
      "currency",
      "merchant",
      "network_reference",
      "auth_code",
      "ach_trace_number",
      "ledger_account",
    ],
    rows: [
      ["L001", "tx_1001", "Mastercard", "2026-04-28", "2026-04-28", "purchase", 1000, 18, -7.5, "USD", "Target", "MC-20260428-001", "A12345", "", "Card Settlement Payable"],
      ["L002", "tx_1002", "Mastercard", "2026-04-28", "2026-04-28", "refund", -50, 0, 0, "USD", "Target", "MC-20260428-001", "A12346", "", "Card Settlement Payable"],
      ["L003", "tx_2001", "Visa", "2026-04-29", "2026-04-29", "purchase", 420, 0, -10, "USD", "Shell", "VI-20260429-001", "V88888", "", "Card Settlement Payable"],
      ["L004", "tx_3001", "Mastercard", "2026-04-30", "2026-04-30", "purchase", 300, 6, -6, "USD", "Uber", "MC-20260430-001", "M77777", "", "Card Settlement Payable"],
      ["L005", "tx_5001", "Mastercard", "2026-05-01", "2026-05-01", "purchase", 610, 12, -2, "USD", "Costco", "MC-20260501-001", "M50001", "", "Card Settlement Payable"],
      ["L006", "tx_6001", "Visa", "2026-05-02", "2026-05-02", "purchase", 750, 0, -10, "USD", "Delta", "VI-20260502-001", "V60001", "", "Card Settlement Payable"],
      ["L007", "tx_7001", "Visa", "2026-05-03", "2026-05-03", "purchase", 300, 0, 0, "USD", "Apple", "VI-20260503-001", "V70001", "", "Card Settlement Payable"],
      ["L008", "tx_8001", "Mastercard", "2026-05-04", "2026-05-04", "purchase", 75, 0, 0, "USD", "Hotel", "MC-20260504-001", "M80001", "", "Disputes Receivable"],
      ["L009", "ach_9001", "", "2026-05-06", "2026-05-05", "ach_funding", 5000, 0, 0, "USD", "Program Funding", "", "", "091000010000001", "Program Cash"],
      ["L010", "ach_9002", "", "2026-05-06", "2026-05-06", "ach_refund", -125, 0, 0, "USD", "Customer Refund", "", "", "091000010000002", "Customer Refund Payable"],
      ["L011", "ach_9003", "", "2026-05-05", "2026-05-05", "ach_funding_open", 250, 0, 0, "USD", "Program Funding", "", "", "091000010000003", "Program Cash"],
      ["L012", "ach_9004", "", "2026-05-01", "2026-05-01", "ach_debit_open", 200, 0, 0, "USD", "Customer Debit", "", "", "091000010000004", "Customer Receivable"],
      ["L013", "ach_9005_orig", "", "2026-05-07", "2026-05-07", "ach_funding_original", 300, 0, 0, "USD", "Program Funding", "", "", "091000010000008", "Program Cash"],
      ["L014", "ach_9005_dup", "", "2026-05-07", "2026-05-07", "ach_funding_duplicate", 300, 0, 0, "USD", "Program Funding", "", "", "091000010000005", "Program Cash"],
      ["L015", "ach_9006", "", "2026-05-09", "2026-05-08", "ach_refund_pending", -90, 0, 0, "USD", "Customer Refund Pending", "", "", "091000010000006", "Customer Refund Payable"],
      ["L016", "ach_9007", "", "2026-05-08", "2026-05-08", "ach_transfer", -155, 0, 0, "USD", "Trace Mismatch Candidate", "", "", "091000010000007", "Program Cash"],
    ],
  },
];

function colName(index) {
  let name = "";
  let n = index + 1;
  while (n > 0) {
    const mod = (n - 1) % 26;
    name = String.fromCharCode(65 + mod) + name;
    n = Math.floor((n - mod) / 26);
  }
  return name;
}

async function buildWorkbook(config) {
  const workbook = Workbook.create();
  const sheet = workbook.worksheets.add(config.sheetName);
  const width = config.headers.length;
  const lastCol = colName(width - 1);
  const lastRow = config.rows.length + 4;

  sheet.getRange(`A1:${lastCol}1`).values = [[config.title, ...Array(width - 1).fill(null)]];
  sheet.getRange(`A2:${lastCol}2`).values = [[config.note, ...Array(width - 1).fill(null)]];
  sheet.getRange(`A4:${lastCol}4`).values = [config.headers];
  sheet.getRange(`A5:${lastCol}${lastRow}`).values = config.rows;

  sheet.getRange(`A1:${lastCol}1`).format = {
    font: { bold: true, size: 16, color: "#172126" },
    fill: { color: "#F3F7F5" },
  };
  sheet.getRange(`A2:${lastCol}2`).format = {
    font: { italic: true, color: "#53656B" },
    fill: { color: "#F3F7F5" },
  };
  sheet.getRange(`A4:${lastCol}4`).format = {
    font: { bold: true, color: "#FFFFFF" },
    fill: { color: "#274C5E" },
  };
  sheet.getRange(`A5:${lastCol}${lastRow}`).format = {
    font: { color: "#172126" },
  };

  for (let i = 0; i < width; i += 1) {
    const col = colName(i);
    sheet.getRange(`${col}:${col}`).columnWidthPx = Math.min(240, Math.max(92, config.headers[i].length * 9 + 32));
  }

  const output = await SpreadsheetFile.exportXlsx(workbook);
  await output.save(path.join(outputDir, config.fileName));
}

await fs.mkdir(outputDir, { recursive: true });
for (const config of workbooks) {
  await buildWorkbook(config);
}
