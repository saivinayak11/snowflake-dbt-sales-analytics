select
    r.review_id,
    r.order_id,
    r.review_score,
    r.review_comment_title,
    r.review_comment_message,
    r.review_creation_date,
    r.review_answer_timestamp,
    o.delivery_status,
    o.delivery_delay_days
from {{ ref('stg_order_reviews') }} as r
left join {{ ref('fct_orders') }} as o
    on r.order_id = o.order_id