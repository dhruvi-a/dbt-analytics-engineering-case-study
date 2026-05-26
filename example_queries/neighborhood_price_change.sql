with p21 as (
  -- get each listing's nightly price on start date
  -- get neighborhood for end result
  select listing_id,
  neighborhood,
  nightly_price as price_2021_07_12
  from {{ ref('mart_daily_listing') }}
  where date = '2021-07-12'
), p22 as (
  -- get each listing's nightly price on end date
  select listing_id,
  nightly_price as price_2022_07_11
  from {{ ref('mart_daily_listing') }}
  where date = '2022-07-11'
)
-- join the two by listing & get per-listing price increase
-- then average the increase across listings within each neighborhood to get avg price inc. 
select
  p21.neighborhood,
  avg(p22.price_2022_07_11 - p21.price_2021_07_12) as avg_price_increase
from p21
join p22
  on p21.listing_id = p22.listing_id
group by 1
order by 2 desc
;