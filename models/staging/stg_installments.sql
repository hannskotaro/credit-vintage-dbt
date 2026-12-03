with base as (
    select
        installment_id,
        contract_id,
        cast(installment_number as integer) as installment_number,
        cast(due_date as date) as due_date,
        cast(nullif(trim(cast(paid_date as varchar)), '') as date) as paid_date,
        cast(principal_due as decimal(18, 2)) as principal_due,
        cast(total_due as decimal(18, 2)) as total_due,
        cast(paid_amount as decimal(18, 2)) as paid_amount,
        status,
        cast('{{ var("as_of_date") }}' as date) as as_of_date
    from {{ ref('raw_installments') }}
),

dpd_calc as (
    select
        *,
        case
            when paid_date is not null and paid_date <= as_of_date then 0
            when due_date <= as_of_date then date_diff('day', due_date, as_of_date)
            else 0
        end as open_dpd,
        case
            when paid_date is not null and paid_date <= as_of_date
                then greatest(0, date_diff('day', due_date, paid_date))
            when due_date <= as_of_date
                then date_diff('day', due_date, as_of_date)
            else 0
        end as max_dpd_observed
    from base
)

select
    *,
    {{ dpd_bucket('open_dpd') }} as open_dpd_bucket,
    open_dpd > 15 as is_open_over15,
    open_dpd > 30 as is_open_over30,
    open_dpd > 90 as is_open_over90,
    max_dpd_observed > 30 as is_ever_over30
from dpd_calc
