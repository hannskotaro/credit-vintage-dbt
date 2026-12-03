with contract_rollup as (
    select
        assignment_batch_id,
        count(*) as observed_contracts,
        round(sum(principal_amount), 2) as observed_pv,
        round(sum(open_principal_balance), 2) as open_principal_balance,
        round(100.0 * sum(case when is_over_30 then open_principal_balance else 0 end) / sum(principal_amount), 2) as assigned_over30_balance_pct
    from {{ ref('int_contract_risk_snapshot') }}
    where assignment_batch_id is not null
    group by 1
)

select
    a.assignment_batch_id,
    a.assigned_at,
    a.vehicle_type,
    a.declared_contracts,
    coalesce(r.observed_contracts, 0) as observed_contracts,
    a.declared_contracts - coalesce(r.observed_contracts, 0) as contract_count_diff,
    a.declared_pv,
    coalesce(r.observed_pv, 0) as observed_pv,
    round(a.declared_pv - coalesce(r.observed_pv, 0), 2) as pv_diff,
    a.declared_agio,
    a.purchase_price,
    round(a.purchase_price - a.declared_pv - a.declared_agio, 2) as settlement_diff,
    coalesce(r.open_principal_balance, 0) as open_principal_balance,
    coalesce(r.assigned_over30_balance_pct, 0) as assigned_over30_balance_pct
from {{ ref('stg_assignments') }} a
left join contract_rollup r on a.assignment_batch_id = r.assignment_batch_id
order by a.assigned_at
