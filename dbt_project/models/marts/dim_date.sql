with dates as (
    select distinct cast(event_local_at as date) as full_date
    from {{ ref('int_user_events_parsed') }}
    where event_local_at is not null
)
select
    cast(format(full_date, 'yyyyMMdd') as int) as date_id,
    full_date,
    datepart(year, full_date) as [year],
    datepart(month, full_date) as [month],
    datename(month, full_date) as month_name,
    datepart(day, full_date) as [day],
    datepart(weekday, full_date) as weekday_number,
    datename(weekday, full_date) as weekday_name
from dates
