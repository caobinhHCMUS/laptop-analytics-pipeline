select
    laptop_model_id as laptop_id,
    laptop_model_id,
    laptop_name,
    brand_id,
    brand_name,
    cpu_model_name,
    gpu_model_name,
    release_year,
    is_gaming_laptop,
    is_workstation,
    is_mobile_device,
    battery_capacity_whr,
    screen_size,
    screen_dimension_width,
    screen_dimension_height,
    screen_ppi,
    laptop_weight,
    thumbnail_image_url
from {{ ref('int_laptop_specifications') }}

union all
select
    cast(-1 as bigint), cast(-1 as bigint), cast('Unknown' as nvarchar(255)),
    cast(-1 as bigint), cast('Unknown' as nvarchar(255)),
    cast('Unknown' as nvarchar(255)), cast('Unknown' as nvarchar(255)),
    cast(null as int), cast(null as bit), cast(null as bit), cast(null as bit),
    cast(null as float), cast(null as float), cast(null as int),
    cast(null as int), cast(null as float), cast(null as float),
    cast(null as nvarchar(1000))
