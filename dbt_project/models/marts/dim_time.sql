with times as (
    select distinct
        datepart(hour, event_local_at) as hour_number,
        datepart(minute, event_local_at) as minute_number,
        datepart(second, event_local_at) as second_number
    from {{ ref('int_user_events_parsed') }}
    where event_local_at is not null
)
select
    cast(hour_number * 10000 + minute_number * 100 + second_number as int) as time_id,
    hour_number,
    minute_number,
    second_number,
    right('0' + cast(hour_number as varchar(2)), 2) + ':' +
    right('0' + cast(minute_number as varchar(2)), 2) + ':' +
    right('0' + cast(second_number as varchar(2)), 2) as time_text
from times
