with comparisons as (
    select
        event_id,
        event_name,
        coalesce(device_id, -1) as device_id,
        [desc],
        event_local_at
    from {{ ref('int_user_events_parsed') }}
    where event_name in (
        'select_device_for_comparison',
        'comparison_chart_sort_selection'
    )
)
select
    convert(varchar(64),
        hashbytes('SHA2_256', concat('compare:', cast(event_id as varchar(20)))), 2) as surrogate_key,
    event_id as compare_id,
    case
        when event_name = 'select_device_for_comparison' then 'device_selection'
        else 'chart_sort'
    end as type_compare,
    [desc],
    device_id,
    event_local_at as [time],
    cast(format(event_local_at, 'yyyyMMdd') as int) as date_id,
    cast(datepart(hour, event_local_at) * 10000 +
         datepart(minute, event_local_at) * 100 +
         datepart(second, event_local_at) as int) as time_id
from comparisons
