# Laptop Analytics Pipeline

Đồ án xây dựng pipeline phân tích dữ liệu laptop: nạp dữ liệu thô, chuẩn hóa,
kết hợp thông tin cấu hình/benchmark và xây dựng Star Schema trên SQL Server
bằng dbt.

## Trạng thái nguồn dữ liệu

ClickHouse từng là nguồn để trích xuất dữ liệu. Hiện tại máy chủ ClickHouse
từ chối kết nối và chủ sở hữu không còn cấp quyền truy cập, vì vậy pipeline
**không kết nối hoặc trích xuất dữ liệu trực tiếp từ ClickHouse**.

Thay vào đó, đồ án sử dụng các file Parquet đã được trích xuất trước đó và đang
có trong `data/`:

| File | Nội dung | Số dòng hiện có |
| --- | --- | ---: |
| `brand.parquet` | Thương hiệu | 20 |
| `cpu_model.parquet` | Dòng CPU | 90 |
| `gpu_model.parquet` | Dòng GPU | 57 |
| `laptop_model.parquet` | Mẫu laptop và thông số | 164 |
| `laptop_benchmark_result.parquet` | Kết quả benchmark | 6 |
| `user_event_tracking_sample.parquet` | Mẫu sự kiện người dùng | 50.000 |

Các file trong `data/` bị Git ignore; cần có sẵn các file trên ở máy chạy
pipeline. DAG hiện tại không gọi script trích xuất ClickHouse.

## Kiến trúc

```text
Parquet snapshot trong data/
          ↓
scripts/load_to_sqlserver.py
          ↓
SQL Server: dbo.raw_*
          ↓
dbt staging views
          ↓
dbt intermediate views
          ↓
dbt marts: dimension tables + fact tables
```

Airflow chạy trong Docker và điều phối hai bước:

1. Nạp các file Parquet vào sáu bảng `raw_*` trên SQL Server.
2. Chạy `dbt build` để tạo/cập nhật model và chạy kiểm tra chất lượng dữ liệu.

Các model staging chuẩn hóa tên, kiểu dữ liệu và timestamp. Tầng intermediate
gồm:

- `int_laptop_specifications`: kết hợp laptop, brand, CPU và GPU.
- `int_laptop_benchmarks_summary`: tổng hợp pin và điểm benchmark theo laptop.
- `int_user_events_parsed`: parse `event_data` và `device` JSON bằng
  `JSON_VALUE`, đồng thời chuẩn hóa các thuộc tính dùng bởi fact.

Các model ở tầng marts đều được materialize dạng table.

### Ánh xạ dữ liệu sự kiện

| `event_name` | Fact | Trường JSON chính |
| --- | --- | --- |
| `pageview` có `device_id` | `fact_user_product_tracking` | `device_id`, `page_name`, `url`, `referrer` |
| `search_for_device` | `fact_finding` | `keyword` |
| `select_device_for_comparison` | `fact_compare` | `device_id` |
| `comparison_chart_sort_selection` | `fact_compare` | `device_ids`, `sort_by`, `sort_direction` |
| `load_more_device_home` | `dim_page`/dữ liệu phân trang | `page` |

Mẫu dữ liệu còn chứa các thuộc tính thiết bị trong cột `device`:
`os_name`, `device_brand`, `manufacturer`, `model_name`, `device_name`.
Các thuộc tính này được lưu trong staging/intermediate để làm nguồn thiết kế
dimension thiết bị.

### Star Schema

Fact tables:

- `fact_user_product_tracking`: một dòng cho mỗi lượt xem sản phẩm
  (`pageview`), liên kết `dim_device`, `dim_brand`, `dim_page`, `dim_date`
  và `dim_time`.
- `fact_finding`: một dòng cho mỗi lần tìm kiếm (`search_for_device`),
  liên kết `dim_date` và `dim_time`.
- `fact_compare`: một dòng cho mỗi hành động chọn/sắp xếp so sánh,
  liên kết `dim_device`, `dim_compare`, `dim_date` và `dim_time`.

Dimension tables:

- `dim_brand`
- `dim_laptop`
- `dim_device`
- `dim_page`
- `dim_compare`
- `dim_date`
- `dim_time`

Các fact và dimension có khóa thay thế/surrogate key. Các khóa nghiệp vụ
được giữ lại qua `business_key`, `compare_id`, `laptop_id`, `device_id`,
`brand_id` và các khóa dimension thời gian/trang.

## Yêu cầu

- Docker Desktop đã khởi động.
- SQL Server cài trên máy đang chạy, bật TCP/IP và lắng nghe cổng `1433`.
- Database `LaptopAnalytics` tồn tại.
- `.env` có `SQL_DATABASE`, `SQL_USER`, `SQL_PASSWORD`. SQL login cần quyền
  đọc/ghi dữ liệu và tạo/cập nhật bảng, view trong `LaptopAnalytics`.
- Các file Parquet trong `data/` như bảng trên.

Airflow container kết nối SQL Server qua `host.docker.internal`. Thông tin
đăng nhập nằm trong `.env`; không commit hoặc chia sẻ file này. Các biến
ClickHouse có thể còn trong `.env` từ lần trích xuất trước, nhưng DAG hiện tại
không sử dụng chúng và Compose không chuyển chúng vào container Airflow.

## Chạy Airflow

Chạy các lệnh từ thư mục gốc của repository:

```powershell
docker compose up --build -d
docker compose ps
```

Mở [http://127.0.0.1:8082](http://127.0.0.1:8082).

Airflow Standalone tạo tài khoản quản trị khi container khởi động lần đầu.
Tài khoản và mật khẩu có thể xem trong log:

```powershell
docker compose logs airflow | Select-String "Login with username"
```

Trong giao diện:

1. Tìm DAG `laptop_analytics_pipeline`.
2. Bỏ pause DAG nếu đang bị pause.
3. Chọn **Trigger DAG** để chạy thủ công.
4. Theo dõi trạng thái các task `load_raw_sqlserver` và `dbt_build`.

Nếu quên tài khoản/mật khẩu, không cần sửa file cấu hình: dừng và tạo lại
container Airflow hoặc xem lại dòng `Login with username` trong log.

Không commit hoặc chia sẻ mật khẩu Airflow. Mật khẩu SQL Server cũng chỉ nên
được cấu hình trong `.env`.

DAG không có lịch tự chạy. Task nạp dữ liệu dùng `if_exists="replace"`, nghĩa là
các bảng `raw_*` sẽ bị thay thế bằng nội dung từ Parquet mỗi lần trigger. Hãy
đảm bảo snapshot trong `data/` là dữ liệu muốn dùng trước khi chạy.

Nếu chỉ muốn chạy lại dbt trên các bảng raw đang có mà không nạp lại Parquet:

```powershell
docker compose exec airflow bash -lc "cd /opt/airflow/project && /home/airflow/project-venv/bin/dbt build --project-dir dbt_project --profiles-dir dbt_project"
```

Chạy nạp Parquet thủ công mà không chạy dbt:

```powershell
docker compose exec airflow bash -lc "cd /opt/airflow/project && /home/airflow/project-venv/bin/python scripts/load_to_sqlserver.py"
```

## Kiểm tra kết quả

Sau khi DAG hoàn thành thành công, kiểm tra số dòng trên SQL Server:

```sql
SELECT 'raw_user_event_tracking' AS table_name,
       COUNT(*) AS row_count
FROM dbo.raw_user_event_tracking
UNION ALL
SELECT 'fact_user_product_tracking', COUNT(*)
FROM dbo.fact_user_product_tracking
UNION ALL
SELECT 'fact_finding', COUNT(*)
FROM dbo.fact_finding
UNION ALL
SELECT 'fact_compare', COUNT(*)
FROM dbo.fact_compare;
```

Tập dữ liệu mẫu hiện tại có:

| Bảng | Số dòng mong đợi |
| --- | ---: |
| `fact_user_product_tracking` | 7.381 |
| `fact_finding` | 12.792 |
| `fact_compare` | 4.839 |
| `dim_brand` | 21 |
| `dim_device` | 165 |
| `dim_laptop` | 164 |
| `dim_page` | 5 |
| `dim_compare` | 4.839 |
| `dim_time` | 1.285 |

Các dòng `pageview` không có `device_id` hoặc không khớp laptop trong
`dim_laptop` bị loại khỏi `fact_user_product_tracking`; các dòng đó không thể
phân tích theo sản phẩm nên không được gán mã `-1`.

Đã xác nhận kết quả build trên SQL Server:

- 19 model được build.
- 41 data test được khai báo.
- Tổng hành động dbt: 60.
- Passed: 60/60.
- Warning: 0.
- Error: 0.

## Dừng dịch vụ

```powershell
docker compose down
```

Lệnh trên giữ lại volume metadata của Airflow. Không thêm `-v` trừ khi muốn
xóa volume đó và lịch sử chạy Airflow.
