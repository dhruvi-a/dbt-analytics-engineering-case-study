with booked_nights as (
  select
    date_trunc('month', date) as month,
    nightly_price as nightly_revenue,
    has_air_conditioning
  from {{ ref('mart_daily_listing') }}
  where is_booked = 1
),
seg as (
  select
    month,
    has_air_conditioning,
    sum(nightly_revenue) as segment_revenue
  from booked_nights
  group by 1, 2
)
select
  month,
  case when has_air_conditioning = 1 then 'with_ac' else 'without_ac' end as ac_segment,
  segment_revenue as total_revenue,
  round(
    segment_revenue / sum(segment_revenue) over (partition by month)
    * 100, 1
  ) as pct_of_month_revenue
from seg
order by month, ac_segment
;
