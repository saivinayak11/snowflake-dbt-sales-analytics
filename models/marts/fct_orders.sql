select
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    o.item_count,
    o.total_item_price,
    o.total_freight_value,
    o.payment_count,
    o.total_payment_value,
    o.max_installments,
    datediff('day', o.order_purchase_timestamp, o.order_delivered_customer_date) as delivery_days,
    datediff('day', o.order_estimated_delivery_date, o.order_delivered_customer_date) as delivery_delay_days,
    case
        when o.order_delivered_customer_date is null then 'not_delivered'
        when o.order_delivered_customer_date > o.order_estimated_delivery_date then 'late'
        else 'on_time'
    end as delivery_status
from {{ ref('int_orders_joined') }} as o