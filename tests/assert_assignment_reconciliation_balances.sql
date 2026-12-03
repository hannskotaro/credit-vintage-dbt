select *
from {{ ref('mart_fidc_assignment_recon') }}
where contract_count_diff != 0
   or abs(pv_diff) >= 0.01
   or abs(settlement_diff) >= 0.01
