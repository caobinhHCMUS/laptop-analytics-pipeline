with events as (
    select *
    from {{ ref('int_user_events_parsed') }}
    where event_name = 'pageview'
      and try_convert(bigint, device_id) is not null
),
with_laptop as (
    select
        e.event_id,
        e.device_id,
        l.brand_id,
        e.page_name,
        e.event_local_at
    from events e
    inner join {{ ref('dim_laptop') }} l
        on l.laptop_id = e.device_id
),
with_keys as (
    select
        convert(varchar(64),
            hashbytes('SHA2_256', concat('product_tracking:', cast(event_id as varchar(20)))), 2) as surrogate_key,
        event_id as business_key,
        device_id,
        brand_id,
        coalesce(p.page_id, -1) as page_id,
        event_local_at as [time],
        cast(format(event_local_at, 'yyyyMMdd') as int) as date_id,
        cast(datepart(hour, event_local_at) * 10000 +
             datepart(minute, event_local_at) * 100 +
             datepart(second, event_local_at) as int) as time_id
    from with_laptop w
    left join {{ ref('dim_page') }} p
        on p.page_name = coalesce(w.page_name, 'Unknown')
)
select * from with_keys
