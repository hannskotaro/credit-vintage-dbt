with inst_agg as (
    select
        contract_id,
        max(open_dpd) as max_open_dpd,
        max(max_dpd_observed) as max_ever_dpd,
        sum(case when status != 'PAID' then principal_due else 0 end) as open_principal_balance,
        sum(case when status = 'PAID' then principal_due else 0 end) as paid_principal_balance,
        max(case when installment_number = 1 and is_ever_over30 then 1 else 0 end) as fpd_30_flag
    from {{ ref('stg_installments') }}
    group by 1
)

select
    c.contract_id,
    c.origination_cohort,
    c.product,
    c.term_months,
    c.principal_amount,
    c.score_band,
    c.funding_status,
    coalesce(a.vehicle_type, 'CARTEIRA_PROPRIA') as funding_vehicle,
    c.assignment_batch_id,
    date_diff('month', c.origination_cohort, cast('{{ var("as_of_date") }}' as date)) as mob,
    coalesce(i.max_open_dpd, 0) as max_open_dpd,
    coalesce(i.max_ever_dpd, 0) as max_ever_dpd,
    coalesce(i.open_principal_balance, 0) as open_principal_balance,
    coalesce(i.paid_principal_balance, 0) as paid_principal_balance,
    coalesce(i.fpd_30_flag, 0) as fpd_30_flag,
    coalesce(i.max_open_dpd, 0) > 15 as is_over_15,
    coalesce(i.max_open_dpd, 0) > 30 as is_over_30,
    coalesce(i.max_open_dpd, 0) > 90 as is_over_90
from {{ ref('stg_contracts') }} c
left join inst_agg i on c.contract_id = i.contract_id
left join {{ ref('stg_assignments') }} a on c.assignment_batch_id = a.assignment_batch_id
