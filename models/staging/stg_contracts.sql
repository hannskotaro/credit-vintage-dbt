select
    contract_id,
    cast(originated_at as date) as originated_at,
    date_trunc('month', cast(originated_at as date))::date as origination_cohort,
    product,
    cast(term_months as integer) as term_months,
    cast(principal_amount as decimal(18, 2)) as principal_amount,
    cast(monthly_rate as decimal(8, 4)) as monthly_rate,
    cast(credit_score as integer) as credit_score,
    case
        when cast(credit_score as integer) >= 750 then 'A_750_plus'
        when cast(credit_score as integer) >= 600 then 'B_600_749'
        else 'C_lt_600'
    end as score_band,
    funding_status,
    nullif(trim(cast(assignment_batch_id as varchar)), '') as assignment_batch_id
from {{ ref('raw_contracts') }}
