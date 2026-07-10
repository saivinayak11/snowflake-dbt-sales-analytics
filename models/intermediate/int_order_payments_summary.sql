select
    order_id,
    count(payment_sequential) as payment_count,
    sum(payment_value) as total_payment_value,
    max(payment_installments) as max_installments
from {{ ref('stg_order_payments') }}
group by order_id