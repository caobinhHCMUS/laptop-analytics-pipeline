with parsed as (
    select
        event_id,
        user_id,
        session_id,
        user_pseudo_id,
        event_name,
        event_data_raw,
        event_local_at,
        event_received_at,
        device_type,
        device_raw,
        try_convert(bigint, json_value(event_data_raw, '$.device_id')) as device_id,
        trim(cast(json_value(event_data_raw, '$.page_name') as nvarchar(100))) as page_name,
        trim(cast(json_value(event_data_raw, '$.url') as nvarchar(500))) as event_url,
        trim(cast(json_value(event_data_raw, '$.referrer') as nvarchar(500))) as referrer,
        trim(cast(json_value(event_data_raw, '$.keyword') as nvarchar(255))) as keyword,
        try_convert(int, json_value(event_data_raw, '$.page')) as result_page,
        trim(cast(json_value(event_data_raw, '$.sort_by') as nvarchar(100))) as sort_by,
        trim(cast(json_value(event_data_raw, '$.sort_direction') as nvarchar(20))) as sort_direction,
        trim(cast(json_value(device_raw, '$.os_name') as nvarchar(100))) as os_name,
        trim(cast(json_value(device_raw, '$.device_brand') as nvarchar(100))) as device_brand,
        trim(cast(json_value(device_raw, '$.manufacturer') as nvarchar(100))) as manufacturer,
        trim(cast(json_value(device_raw, '$.model_name') as nvarchar(100))) as device_model_name
    from {{ ref('stg_user_events') }}
)

select
    *,
    case
        when lower(sort_direction) = 'desc' then 1
        else 0
    end as [desc]
from parsed
