with laptops as (
    select laptop_model_id as device_id, laptop_name as device_name
    from {{ ref('stg_laptop_models') }}
),
unknown as (
    select cast(-1 as bigint) as device_id, cast('Unknown' as nvarchar(255)) as device_name
)
select device_id, device_name from unknown
union all
select cast(device_id as bigint), device_name from laptops
