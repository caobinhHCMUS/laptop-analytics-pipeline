with searches as (
    select
        event_id,
        event_local_at
    from {{ ref('int_user_events_parsed') }}
    where event_name = 'search_for_device'
),
with_keys as (
    select
        convert(varchar(64),
            hashbytes('SHA2_256', concat('finding:', cast(event_id as varchar(20)))), 2) as surrogate_key,
        event_id as business_key,
        cast(-1 as bigint) as device_id,
        event_local_at as [time],
        cast(format(event_local_at, 'yyyyMMdd') as int) as date_id,
        cast(datepart(hour, event_local_at) * 10000 +
             datepart(minute, event_local_at) * 100 +
             datepart(second, event_local_at) as int) as time_id
    from searches
)
select * from with_keys
