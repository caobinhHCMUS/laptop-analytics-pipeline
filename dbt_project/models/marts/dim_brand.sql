with brands as (
    select distinct brand_id, brand_name
    from {{ ref('stg_brands') }}
),
brand_rows as (
    select cast(-1 as bigint) as brand_id, cast('Unknown' as nvarchar(255)) as brand_name
    union all
    select cast(brand_id as bigint), brand_name
    from brands
)
select * from brand_rows
