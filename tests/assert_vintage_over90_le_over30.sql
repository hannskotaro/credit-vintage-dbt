select *
from {{ ref('mart_vintage_credit_curves') }}
where over_90_contracts_pct > over_30_contracts_pct
   or over_90_balance_pct > over_30_balance_pct
