select
    assignment_batch_id,
    cast(assigned_at as date) as assigned_at,
    vehicle_type,
    cast(declared_contracts as integer) as declared_contracts,
    cast(total_pv as decimal(18, 2)) as declared_pv,
    cast(declared_agio as decimal(18, 2)) as declared_agio,
    cast(purchase_price as decimal(18, 2)) as purchase_price
from {{ ref('raw_assignments') }}
