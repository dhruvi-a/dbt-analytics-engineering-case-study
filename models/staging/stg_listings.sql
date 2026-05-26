{{ config(materialized='view') }}

select
  id as listing_id,
  name,
  host_id,
  host_name,
  host_since,
  host_location,
  host_verifications,
  neighborhood,
  property_type,
  room_type,
  accommodates,
  bathrooms_text,
  bedrooms,
  beds,
  amenities,
  cast(replace(price, '$', '') as decimal(10, 2)) as price,
  number_of_reviews,
  first_review,
  last_review,
  review_scores_rating
from {{ ref('listings') }}
where id is not null