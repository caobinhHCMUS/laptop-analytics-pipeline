with comparisons as (
    select distinct
        event_id as compare_id,
        event_name as compare_type,
        [desc],
        sort_by,
        event_local_at
    from {{ ref('int_user_events_parsed') }}
    where event_name in ('select_device_for_comparison', 'comparison_chart_sort_selection')
)
select
    compare_id,
    compare_type,
    [desc],
    sort_by,
    event_local_at
from comparisons
