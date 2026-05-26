{{ config(materialized='view') }}

with base as (
  select
    *,
    row_number() over (
      partition by listing_id, date
      order by listing_id
    ) as rn
  from {{ ref('calendar') }}
)
select
  listing_id,
  cast(date as date) as date,
  case
    when available = 't' then true
    when available = 'f' then false
  end as available,
  case
    when reservation_id is null then null
    when upper(trim(reservation_id)) = 'NULL' then null
    when trim(reservation_id) = '' then null
    else reservation_id
  end as reservation_id,
  cast(price as decimal(10,2)) as price,
  cast(minimum_nights as integer) as minimum_nights,
  cast(maximum_nights as integer) as maximum_nights
from base
where rn = 1