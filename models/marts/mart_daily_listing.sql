{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key=['listing_id','date']
) }}

-- Grain: one row per listing per date. Amenity flags resolved point-in-time via SCD2 intervals.

{% set amenity_flags = ['Lockbox', 'First aid kit', 'Air conditioning'] %}

with src as (
    select
        listing_id,
        date,
        reservation_id,
        nightly_price,
        maximum_nights,
        available,
        is_booked,
        revenue,
        neighborhood,
        {{ build_amenity_flags('amenities_asof', amenity_flags) }}
    from {{ ref('int_listing_amenities_asof') }}
            
  {% if is_incremental() %}
    where cast(date as date) >= (select cast(max(date) as date) from {{ this }}) - interval '6 days'
  {% endif %}
    -- reprocess last 7 dates (inclusive)
)
select * from src