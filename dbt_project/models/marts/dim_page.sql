with pages as (
    select distinct coalesce(page_name, 'Unknown') as page_name
    from {{ ref('int_user_events_parsed') }}
    where page_name is not null
),
numbered as (
    select
        cast(row_number() over (order by page_name) as int) as page_id,
        page_name
    from pages
),
unknown as (
    select cast(-1 as int) as page_id, cast('Unknown' as nvarchar(100)) as page_name
)
select * from unknown
union all
select * from numbered
