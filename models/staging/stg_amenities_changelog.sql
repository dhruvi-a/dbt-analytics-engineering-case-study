{{ config(materialized='view') }}

with base as (
  select
    listing_id,
    cast(change_at as timestamp) change_at,
    cast(json_extract(amenities, '$') as varchar[]) as amenities_list
  from {{ ref('amenities_changelog') }}
)
select 
  listing_id,
  change_at,
  amenities_list
from base
where listing_id is not null and change_at is not null