select
    origination_cohort,
    product,
    funding_vehicle,
    count(*) as contracts_count,
    round(avg(mob), 1) as avg_mob,
    round(sum(principal_amount), 2) as originated_principal,
    round(sum(open_principal_balance), 2) as open_principal,
    round(100.0 * sum(case when is_over_15 then 1 else 0 end) / count(*), 2) as over_15_contracts_pct,
    round(100.0 * sum(case when is_over_30 then 1 else 0 end) / count(*), 2) as over_30_contracts_pct,
    round(100.0 * sum(case when is_over_90 then 1 else 0 end) / count(*), 2) as over_90_contracts_pct,
    round(100.0 * sum(case when is_over_30 then open_principal_balance else 0 end) / sum(principal_amount), 2) as over_30_balance_pct,
    round(100.0 * sum(case when is_over_90 then open_principal_balance else 0 end) / sum(principal_amount), 2) as over_90_balance_pct,
    round(100.0 * sum(fpd_30_flag) / count(*), 2) as fpd_30_pct
from {{ ref('int_contract_risk_snapshot') }}
group by 1, 2, 3
order by 1, 2, 3
