select
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    i.item_count,
    i.total_item_price,
    i.total_freight_value,
    p.payment_count,
    p.total_payment_value,
    p.max_installments
from {{ ref('stg_orders') }} as o
left join {{ ref('int_order_items_summary') }} as i
    on o.order_id = i.order_id
left join {{ ref('int_order_payments_summary') }} as p
    on o.order_id = p.order_id