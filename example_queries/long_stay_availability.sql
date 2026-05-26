with eligible_days as (
  -- bookable: not already reserved, not blocked by owner, has lockbox + first aid kit
  select
    listing_id,
    date,
    maximum_nights
  from {{ ref('mart_daily_listing') }}
  where has_lockbox = 1
    and has_first_aid_kit = 1
    and available = true
    and reservation_id is null
),
with_prev as (
  -- detect when a consecutive-day streak breaks
  select
    listing_id,
    date,
    maximum_nights,
    lag(date) over (partition by listing_id order by date) as prev_date
  from eligible_days
),
marked as (
  -- 1 = start of new streak, 0 = continuation
  select
    listing_id,
    date,
    maximum_nights,
    prev_date,
    case
      when prev_date is null then 1
      when datediff('day', prev_date, date) = 1 then 0
      else 1
    end as is_new_streak
  from with_prev
),
streaked as (
  -- each consecutive run of dates gets its own streak_id
  select
    listing_id,
    date,
    maximum_nights,
    sum(is_new_streak) over (
      partition by listing_id
      order by date
    ) as streak_id
  from marked
),
streak_bounds as (
  select
    listing_id,
    streak_id,
    max(date) as streak_end
  from streaked
  group by 1, 2
),
starts as (
  -- every day in a streak is a potential check-in; cap stay length at maximum_nights
  select
    s.listing_id,
    s.streak_id,
    s.date as start_date,
    b.streak_end,
    least(
      datediff('day', s.date, b.streak_end) + 1,
      s.maximum_nights
    ) as possible_stay_days
  from streaked s
  join streak_bounds b
    on b.listing_id = s.listing_id
   and b.streak_id = s.streak_id
)
select
  listing_id,
  max(possible_stay_days) as longest_possible_stay_days
from starts
group by 1
;
