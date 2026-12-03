"""Gera massa sintetica deterministica de contratos, parcelas e cessoes FIDC/Debentures."""

import csv
from datetime import date, timedelta
from pathlib import Path
import random

OUT_DIR = Path(__file__).with_name("seeds")


def add_months(d: date, months: int) -> date:
    y = d.year + (d.month - 1 + months) // 12
    m = (d.month - 1 + months) % 12 + 1
    day = min(d.day, [31, 29 if y % 4 == 0 and (y % 100 != 0 or y % 400 == 0) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1])
    return date(y, m, day)


def main(seed: int = 42, n_contracts: int = 480) -> None:
    rng = random.Random(seed)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    as_of = date(2026, 6, 30)

    products = [
        ("CONSIGNADO_CLT", 12, 0.021, 0.085),
        ("SAQUE_FGTS", 4, 0.018, 0.035),
        ("VEICULOS", 18, 0.019, 0.065),
    ]
    batches = [
        ("BATCH-FIDC-2025Q1", "FIDC", 0.032),
        ("BATCH-FIDC-2025Q2", "FIDC", 0.029),
        ("BATCH-DEB-2025Q3", "DEBENTURE", 0.025),
        ("BATCH-FIDC-2025Q4", "FIDC", 0.028),
    ]

    contracts, installments = [], []
    batch_stats = {b[0]: {"vehicle": b[1], "spread": b[2], "pv": 0.0, "n": 0} for b in batches}

    inst_id = 1
    for cid in range(1, n_contracts + 1):
        month_idx = (cid - 1) % 12 + 1
        orig_date = date(2025, month_idx, rng.randint(1, 25))
        product, term, monthly_rate, default_prob = rng.choice(products)
        principal = round(rng.uniform(2500.0, 28000.0), 2)
        credit_score = rng.randint(420, 920)

        # Safras com score menor tem maior probabilidade de atraso/FPD.
        adj_default = default_prob * (1.6 if credit_score < 600 else 0.75)
        will_default = rng.random() < adj_default
        default_start_k = rng.randint(1, min(4, term)) if will_default else term + 99

        quarter = (month_idx - 1) // 3
        is_assigned = rng.random() < 0.72
        batch_id = batches[quarter][0] if is_assigned else ""
        if is_assigned:
            batch_stats[batch_id]["pv"] += principal
            batch_stats[batch_id]["n"] += 1

        contracts.append([
            f"CTR-{cid:05d}",
            orig_date.isoformat(),
            product,
            term,
            f"{principal:.2f}",
            f"{monthly_rate:.4f}",
            credit_score,
            "ASSIGNED" if is_assigned else "ON_BALANCE",
            batch_id,
        ])

        inst_principal = round(principal / term, 2)
        for k in range(1, term + 1):
            due_date = add_months(orig_date, k)
            interest = round(principal * monthly_rate * 0.55, 2)
            due_amt = round(inst_principal + interest, 2)

            if k >= default_start_k:
                # Contrato entra em atraso a partir de default_start_k.
                paid_date = ""
                paid_amt = 0.0
                status = "OVERDUE" if due_date <= as_of else "OPEN"
            elif due_date <= as_of:
                delay = rng.choices([0, 3, 12, 22], weights=[0.78, 0.12, 0.06, 0.04])[0]
                p_date = due_date + timedelta(days=delay)
                if p_date <= as_of:
                    paid_date = p_date.isoformat()
                    paid_amt = due_amt
                    status = "PAID"
                else:
                    paid_date = ""
                    paid_amt = 0.0
                    status = "OVERDUE"
            else:
                paid_date = ""
                paid_amt = 0.0
                status = "OPEN"

            installments.append([
                f"INS-{inst_id:06d}",
                f"CTR-{cid:05d}",
                k,
                due_date.isoformat(),
                paid_date,
                f"{inst_principal:.2f}",
                f"{due_amt:.2f}",
                f"{paid_amt:.2f}",
                status,
            ])
            inst_id += 1

    assignments = []
    for i, (bid, info) in enumerate(batch_stats.items(), start=1):
        pv = round(info["pv"], 2)
        agio = round(pv * info["spread"], 2)
        purchase_price = round(pv + agio, 2)
        assignments.append([
            bid,
            date(2025, min(12, i * 3), 28).isoformat(),
            info["vehicle"],
            info["n"],
            f"{pv:.2f}",
            f"{agio:.2f}",
            f"{purchase_price:.2f}",
        ])

    with open(OUT_DIR / "raw_contracts.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["contract_id", "originated_at", "product", "term_months", "principal_amount", "monthly_rate", "credit_score", "funding_status", "assignment_batch_id"])
        w.writerows(contracts)

    with open(OUT_DIR / "raw_installments.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["installment_id", "contract_id", "installment_number", "due_date", "paid_date", "principal_due", "total_due", "paid_amount", "status"])
        w.writerows(installments)

    with open(OUT_DIR / "raw_assignments.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["assignment_batch_id", "assigned_at", "vehicle_type", "declared_contracts", "total_pv", "declared_agio", "purchase_price"])
        w.writerows(assignments)

    print(f"Seeds gerados: {len(contracts)} contratos, {len(installments)} parcelas, {len(assignments)} lotes")


if __name__ == "__main__":
    main()
