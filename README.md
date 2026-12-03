# Credit Vintage & FIDC Reconciliation (dbt Core + DuckDB)

Projeto de Analytics Engineering em `dbt Core` e `DuckDB` para apuração de safras de crédito (*cohorts*, `Over 15/30/90` e `FPD 30`) e conciliação contrato a contrato de cessões para FIDCs e debêntures, rodando 100% localmente sobre dados sintéticos determinísticos.

## Arquitetura e linhagem

```text
seeds (raw)
 ├── raw_contracts.csv       ──▶ stg_contracts (view) ──┐
 ├── raw_installments.csv    ──▶ stg_installments (view)┼──▶ int_contract_risk_snapshot (ephemeral)
 └── raw_assignments.csv     ──▶ stg_assignments (view) ┘        │
                                                                 ├──▶ mart_vintage_credit_curves (table)
                                                                 └──▶ mart_fidc_assignment_recon (table)
```

- **Dados sintéticos (`generate_seeds.py`):** 480 contratos (`CONSIGNADO_CLT`, `SAQUE_FGTS`, `VEICULOS`), 5.436 parcelas em 12 safras mensais (`2025-01` a `2025-12`) e 4 lotes de cessão (`FIDC` e `DEBENTURE`).
- **Macro (`macros/dpd_bucket.sql`):** classifica dias de atraso em aberto (`open_dpd`) nas faixas `00_current`, `01_1_15`, `02_16_30`, `03_31_90` e `04_90_plus` para data-base parametrizada via `var('as_of_date')` (padrão `2026-06-30`).
- **Qualidade e testes (`dbt build` = 27 execuções sem erros nem warnings):**
  - Testes de schema (`unique`, `not_null`, `accepted_values`, `relationships` de parcelas para contratos).
  - `tests/assert_vintage_over90_le_over30.sql`: garante consistência monotônica (`over_90 <= over_30`) em quantidade e saldo em todas as safras.
  - `tests/assert_assignment_reconciliation_balances.sql`: garante batimento de contagem de contratos, valor presente (`pv_diff = 0`) e liquidação financeira (`purchase_price - declared_pv - declared_agio = 0`) por lote cedido.
- **CI (`.github/workflows/ci.yml`):** executa `dbt build --profiles-dir .` automaticamente em todo push ou pull request para `main`.

## Amostra de saída (`dbt build` em `as_of_date = 2026-06-30`)

### Conciliação por lote de cessão (`mart_fidc_assignment_recon`)

| Lote | Veículo | Contratos | PV Declarado | Diff PV | Ágio | Saldo Over 30 (%) |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: |
| `BATCH-FIDC-2025Q1` | FIDC | 84 | R$ 1.335.285,78 | 0,00 | R$ 42.729,14 | 9,26% |
| `BATCH-FIDC-2025Q2` | FIDC | 90 | R$ 1.344.939,26 | 0,00 | R$ 39.003,24 | 10,07% |
| `BATCH-DEB-2025Q3` | DEBENTURE | 88 | R$ 1.329.297,06 | 0,00 | R$ 33.232,43 | 2,57% |
| `BATCH-FIDC-2025Q4` | FIDC | 90 | R$ 1.436.000,45 | 0,00 | R$ 40.208,01 | 6,02% |

### Resumo das safras por produto (`mart_vintage_credit_curves`)

| Produto | Contratos | Originação Total | Over 30 Médio | Over 90 Médio | FPD 30 Médio |
| :--- | ---: | ---: | ---: | ---: | ---: |
| `CONSIGNADO_CLT` | 156 | R$ 2.252.001,82 | 9,96% | 9,96% | 2,86% |
| `SAQUE_FGTS` | 162 | R$ 2.530.893,24 | 3,11% | 3,11% | 0,00% |
| `VEICULOS` | 162 | R$ 2.669.568,07 | 6,63% | 6,31% | 0,92% |

## Como executar localmente

```bash
pip install dbt-duckdb
dbt build --profiles-dir .
```

Para simular outra data-base de corte:

```bash
dbt build --profiles-dir . --vars '{"as_of_date": "2026-03-31"}'
```

Para regerar os CSVs sintéticos em `seeds/`:

```bash
python generate_seeds.py
```
