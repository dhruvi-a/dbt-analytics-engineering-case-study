{{ config(materialized='table') }}

-- Builds SCD Type 2 intervals for each amenity per listing.
-- valid_to is computed at the listing snapshot level before exploding,
-- so an amenity's interval closes at the next changelog event for that listing,
-- not just the next time that same amenity reappears.

with snapshots as (
    -- Compute valid_to per listing snapshot using the next changelog timestamp
    select
        listing_id,
        change_at,
        amenities_list,
        coalesce(
            lead(change_at) over (partition by listing_id order by change_at),
            cast('2999-12-31' as timestamp)
        ) as valid_to
    from {{ ref('stg_amenities_changelog') }}
),

explode as (
    -- Unnest amenities array into one row per amenity per snapshot
    select
        listing_id,
        change_at as valid_from,
        valid_to,
        unnest(amenities_list) as amenity
    from snapshots
),

dedup as (
    -- Remove duplicates that can arise from unnest
    select distinct
        listing_id,
        amenity,
        valid_from,
        valid_to
    from explode
)

select * from dedup
