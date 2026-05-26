{{ config(materialized='view') }}

-- Grain: one row per listing per day. Amenities resolved point-in-time via SCD2 valid_from/valid_to intervals.

with calendar_base as (
  -- calendar is already at the day/listing grain
  select
    listing_id,
    date,
    reservation_id,
    price as nightly_price,
    maximum_nights,
    available,
    case when reservation_id is not null then price else 0 end as revenue,
    case when reservation_id is not null then 1 else 0 end as is_booked
  from {{ ref('stg_calendar') }}
),

amenities_asof as (
  -- SCD2 point-in-time join: an amenity is active on a date if date falls within [valid_from, valid_to).
  -- inner join so nulls don't pollute array_agg; missing listings handled via coalesce below.
  select
    c.listing_id,
    c.date,
    array_agg(scd.amenity) as amenities_active
  from calendar_base c
  inner join {{ ref('int_amenities_scd') }} scd
    on  scd.listing_id = c.listing_id
    and cast(c.date as timestamp) >= scd.valid_from
    and cast(c.date as timestamp) <  scd.valid_to
  group by c.listing_id, c.date
)

select
  c.listing_id,
  c.date,
  c.reservation_id,
  c.nightly_price,
  c.maximum_nights,
  c.available,
  c.revenue,
  c.is_booked,
  -- fall back to listings.amenities (cast JSON string → varchar[]) if no SCD interval covers this date
  coalesce(a.amenities_active, cast(json_extract(l.amenities, '$') as varchar[])) as amenities_asof,
  l.neighborhood
from calendar_base c
left join {{ ref('stg_listings') }} l
  on l.listing_id = c.listing_id
left join amenities_asof a
  on  a.listing_id = c.listing_id
  and a.date = c.date
