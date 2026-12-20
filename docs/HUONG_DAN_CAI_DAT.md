# Hướng dẫn cài đặt và chạy MOBILE SHOP trên Windows

Tài liệu này hướng dẫn cài mới dự án trong môi trường Windows/XAMPP. Các lệnh dùng đường dẫn `C:\xampp\htdocs\ex_starts\MOBILESHOP`; hãy sửa đường dẫn nếu thư mục dự án của bạn khác.

## 1. Các thành phần của dự án

- Laravel chạy giao diện và web server tại `http://127.0.0.1:8000`.
- Rust/Axum chạy API tại `http://127.0.0.1:8080`.
- Laravel và Rust dùng chung MySQL database `mobileshop`.
- Muốn đăng nhập, xem sản phẩm hoặc dùng giỏ hàng thì MySQL, Rust và Laravel đều phải hoạt động.

## 2. Cài phần mềm cần thiết

### 2.1. XAMPP và MySQL

1. Cài XAMPP rồi mở **XAMPP Control Panel**.
2. Bấm **Start** ở MySQL.
3. Apache chỉ cần chạy nếu muốn mở phpMyAdmin tại `http://localhost/phpmyadmin`. Dự án vẫn chạy bằng `& 'C:\php84\php.exe' artisan serve` mà không cần Apache.

### 2.2. PHP 8.4.1 trở lên

Các dependency đã khóa trong `composer.lock` hiện yêu cầu PHP từ 8.4.1. PHP 8.0 đi kèm một số bản XAMPP không đáp ứng yêu cầu. PHP cũng cần các extension `Ctype`, `cURL`, `DOM`, `Fileinfo`, `Filter`, `Hash`, `Mbstring`, `OpenSSL`, `PCRE`, `PDO`, `Session`, `Tokenizer`, `XML` và `pdo_mysql`.

Mở PowerShell và kiểm tra:

```powershell
where.exe php
php -v
php -m
```

Nếu đã cài PHP 8.4 riêng tại `C:\php84`, ưu tiên thư mục đó trong cửa sổ PowerShell hiện tại:

```powershell
$env:Path = "C:\php84;$env:Path"
php -v
```

`php -v` phải hiện PHP 8.4.1 trở lên. Thiết lập này chỉ áp dụng cho cửa sổ hiện tại; lặp lại trong **mỗi cửa sổ PowerShell mới** trước khi chạy Composer hoặc Artisan. Các lệnh bên dưới dùng trực tiếp `C:\php84\php.exe` khi chạy Artisan để tránh gọi nhầm PHP 8.0 của XAMPP. Muốn thiết lập lâu dài, thêm `C:\php84` vào **Environment Variables > User Path**, đặt trước `C:\xampp\php`, rồi đóng và mở lại PowerShell.

### 2.3. Composer

Cài Composer 2 từ [trang tải chính thức](https://getcomposer.org/download/). Mở lại PowerShell rồi kiểm tra:

```powershell
composer --version
```

### 2.4. Rust, Cargo và bộ biên dịch C++

1. Mở [trang cài Rust chính thức](https://rust-lang.org/tools/install/) và tải `rustup-init.exe` bản **x64**.
2. Chạy trình cài đặt. Khi cửa sổ hỏi lựa chọn, nhập `1` để cài theo cấu hình mặc định.
3. Rust trên Windows dùng bộ công cụ MSVC. Nếu trình cài đặt yêu cầu linker hoặc C++ build tools, cài [Visual Studio Build Tools](https://learn.microsoft.com/en-us/cpp/overview/acquire-msvc), chọn workload **Desktop development with C++** và Windows SDK. Khởi động lại Windows nếu bộ cài yêu cầu.
4. Đóng PowerShell cũ, mở cửa sổ mới và kiểm tra:

   ```powershell
   rustc --version
   cargo --version
   rustup show active-toolchain
   ```

   `cargo` và `rustc` thường nằm trong `%USERPROFILE%\.cargo\bin`. Nếu PowerShell chưa nhận Cargo, thử thêm đường dẫn đó cho cửa sổ hiện tại:

   ```powershell
   $env:Path = "$env:USERPROFILE\.cargo\bin;$env:Path"
   cargo --version
   ```

## 3. Mở thư mục dự án

Trong PowerShell:

```powershell
cd C:\xampp\htdocs\ex_starts\MOBILESHOP
```

Kiểm tra thư mục hiện tại có `artisan`, `composer.json` và `rust-backend\Cargo.toml`:

```powershell
Get-Location
Test-Path artisan
Test-Path rust-backend\Cargo.toml
```

## 4. Tạo database và cấu hình Laravel

### 4.1. Tạo database trống

Trong phpMyAdmin, mở tab **SQL** và chạy:

```sql
CREATE DATABASE mobileshop
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
```

Nếu database đã có dữ liệu, không xóa hoặc tạo lại database đó.

### 4.2. Tạo file `.env`

Tại thư mục gốc dự án, chỉ sao chép file mẫu nếu chưa có `.env`:

```powershell
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

Mở `.env` bằng VS Code hoặc Notepad và kiểm tra ít nhất các dòng sau. Sửa tên người dùng/mật khẩu theo MySQL trên máy bạn:

```dotenv
APP_NAME="MOBILE SHOP"
APP_ENV=local
APP_DEBUG=true
APP_URL=http://127.0.0.1:8000
APP_TIMEZONE=Asia/Ho_Chi_Minh

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=mobileshop
DB_TIMEZONE=+07:00
DB_USERNAME=root
DB_PASSWORD=

RUST_API_URL=http://127.0.0.1:8080
RUST_API_TIMEOUT=4
```

Trong XAMPP, tài khoản `root` thường chưa đặt mật khẩu. Nếu bạn đã đặt mật khẩu, điền cùng mật khẩu vào `DB_PASSWORD`. Giá trị có dấu cách phải đặt trong dấu nháy kép; ví dụ `SHOP_QR_BANK_NAME="MB Bank"`. Nếu bỏ dấu nháy, Laravel có thể báo dotenv `unexpected whitespace at [MB Bank]`.

Không đưa `.env` lên Git hoặc chia sẻ công khai vì file có thể chứa mật khẩu SMTP, thông tin ngân hàng và khóa ứng dụng.

## 5. Cài Laravel và tạo schema

Đảm bảo `.env` hợp lệ trước khi chạy Composer, vì Composer gọi Laravel trong bước hoàn tất cài đặt.

```powershell
$env:Path = "C:\php84;$env:Path"
php -v
composer install
& 'C:\php84\php.exe' artisan key:generate
& 'C:\php84\php.exe' artisan config:clear
& 'C:\php84\php.exe' artisan migrate --seed
```

`migrate --seed` tạo các bảng, quyền, vai trò và danh mục sản phẩm cơ sở.

### Nạp danh mục sản phẩm mở rộng (tùy chọn)

Nếu muốn nạp thêm sản phẩm từ `database/import_products_from_json.sql`, chạy tại thư mục gốc:

```powershell
$mysql = "C:\xampp\mysql\bin\mysql.exe"
& $mysql --protocol=TCP -h 127.0.0.1 -P 3306 -u root --default-character-set=utf8mb4 mobileshop -e "source database/import_products_from_json.sql"
```

Nếu MySQL có mật khẩu, thêm `-p` sau `-u root`; MySQL sẽ hỏi mật khẩu trong terminal.

Sau khi chạy seeder và nạp danh mục mở rộng, gộp các dòng trùng và bảo toàn tồn kho bằng script:

```powershell
& $mysql --protocol=TCP -h 127.0.0.1 -P 3306 -u root --default-character-set=utf8mb4 mobileshop -e "source database/deduplicate_products.sql"
```

Nếu muốn áp dụng các URL hình ảnh trong `database/update_product_images.sql`, chạy tiếp:

```powershell
& $mysql --protocol=TCP -h 127.0.0.1 -P 3306 -u root --default-character-set=utf8mb4 mobileshop -e "source database/update_product_images.sql"
```

Các script này cũng có thể được nhập riêng trong phpMyAdmin sau khi chọn database `mobileshop`.

## 6. Cấu hình Rust

Tạo file môi trường riêng cho Rust nếu file chưa tồn tại:

```powershell
if (-not (Test-Path rust-backend\.env)) { Copy-Item rust-backend\.env.example rust-backend\.env }
```

Mở `rust-backend\.env` và đặt thông tin kết nối giống `.env` của Laravel:

```dotenv
RUST_API_BIND=127.0.0.1:8080
DATABASE_URL=mysql://root:@127.0.0.1:3306/mobileshop
SHOP_QR_BANK_BIN=YOUR_BANK_BIN
SHOP_QR_BANK_NAME="Your Bank"
SHOP_QR_ACCOUNT=YOUR_ACCOUNT_NUMBER
SHOP_QR_ACCOUNT_NAME="Your Shop"
SHOP_QR_EXPIRY_MINUTES=5
```

Nếu MySQL có mật khẩu, sửa phần `root:@` trong `DATABASE_URL`, ví dụ `root:matkhau@`. Nếu mật khẩu chứa ký tự đặc biệt như `@`, `:` hoặc `/`, hãy mã hóa URL những ký tự đó. Thay thông tin QR mẫu bằng tài khoản nhận tiền đã xác minh trước khi nhận thanh toán thật.

## 7. Tạo tài khoản quản trị

Sau khi migrate và seed thành công, tạo quản trị viên đầu tiên:

```powershell
& 'C:\php84\php.exe' artisan shop:admin:create
```

Nhập tên, email, số điện thoại và mật khẩu theo yêu cầu trên màn hình. Mật khẩu quản trị phải có ít nhất 12 ký tự. Lệnh chỉ tạo quản trị viên đầu tiên; nếu báo đã có administrator, hãy dùng tài khoản có sẵn.

## 8. Khởi động dự án

Mỗi dịch vụ chạy trong **một cửa sổ PowerShell riêng**. Không đóng cửa sổ trong lúc sử dụng trang web.

### Cửa sổ 1: Rust API

```powershell
cd C:\xampp\htdocs\ex_starts\MOBILESHOP\rust-backend
cargo run
```

Lần chạy đầu Cargo tải thư viện và biên dịch nên có thể mất vài phút. Giữ cửa sổ này mở để API tiếp tục chạy ở cổng `8080`.

### Cửa sổ 2: Laravel

```powershell
cd C:\xampp\htdocs\ex_starts\MOBILESHOP
& 'C:\php84\php.exe' artisan serve --host=127.0.0.1 --port=8000
```

Mở trình duyệt tại <http://127.0.0.1:8000>. Đăng nhập bằng tài khoản đã tạo ở bước 7.

### Cửa sổ 3: Mail worker (bắt buộc nếu cần gửi email)

Ứng dụng ghi email vào bảng `mail_outbox` trước, sau đó scheduler gửi các email đang chờ. Nếu không chạy cửa sổ này, email vẫn nằm trong database và không được gửi đi. Cấu hình `MAIL_HOST`, `MAIL_PORT`, `MAIL_USERNAME`, `MAIL_PASSWORD`, `MAIL_ENCRYPTION` và `MAIL_FROM_ADDRESS` trong `.env` theo thông tin SMTP của nhà cung cấp mail. Sau đó mở terminal thứ ba:

```powershell
cd C:\xampp\htdocs\ex_starts\MOBILESHOP
& 'C:\php84\php.exe' artisan schedule:work
```

Scheduler quét hàng đợi mỗi giây, xử lý một thư mỗi nhịp và ưu tiên thư mới nhất. Mặc định ứng dụng hiển thị thời gian theo Việt Nam (`APP_TIMEZONE=Asia/Ho_Chi_Minh`) và đặt múi giờ phiên MySQL là `+07:00` (`DB_TIMEZONE`). `MAIL_TIMEOUT=8` giới hạn thời gian chờ phản hồi SMTP; thời gian nhà cung cấp chuyển thư đến hộp thư vẫn phụ thuộc vào máy chủ mail.

Chỉ chạy một mail worker. Nếu `schedule:list` hiện `Has Mutex` nhưng thư vẫn `pending` với `attempts=0`, dừng worker cũ bằng `Ctrl+C`, chạy `& 'C:\php84\php.exe' artisan schedule:clear-cache` một lần rồi khởi động lại `schedule:work`. Việc mở khóa cho phép worker xử lý các thư hiện đang chờ.

Có thể gửi các thư đang chờ một lần bằng `& 'C:\php84\php.exe' artisan shop:mail:send-pending --limit=25`. Nếu chưa cấu hình SMTP, email sẽ không được gửi ra ngoài.

Để kiểm tra kết quả, xem bảng `mail_outbox` trong phpMyAdmin: `sent_at` có thời gian nghĩa là Laravel đã giao thư cho SMTP; `attempts` tăng nhưng `sent_at` còn `NULL` nghĩa là lần gửi bị lỗi và sẽ được thử lại. Xem `storage/logs/laravel.log` để tìm lỗi gửi mail.

## 9. Khởi tạo database

Với database mới, chỉ nhập `database/phpmyadmin_mobileshop.sql` một lần rồi chạy migrations và seed theo hướng dẫn trong `README.md`. Các bản sao lưu có tài khoản, đơn hàng hoặc thông tin khách hàng được giữ ngoài repository và không nên tải lên GitHub.

## 10. Lỗi thường gặp

| Thông báo | Cách xử lý |
|---|---|
| `cargo` không được nhận dạng | Đóng/mở lại PowerShell; kiểm tra `%USERPROFILE%\.cargo\bin` có trong `PATH`; chạy lại `cargo --version`. |
| `link.exe` không tìm thấy hoặc báo thiếu linker | Cài Visual Studio Build Tools với workload **Desktop development with C++** và Windows SDK, rồi mở terminal mới. |
| Composer/Laravel báo `unexpected whitespace at [MB Bank]` | Đặt giá trị có dấu cách trong `.env` giữa dấu nháy kép, ví dụ `SHOP_QR_BANK_NAME="MB Bank"`. |
| Composer/Artisan báo PHP thấp hơn yêu cầu | Chạy `$env:Path = "C:\php84;$env:Path"`, kiểm tra `php -v`, hoặc gọi trực tiếp `& 'C:\php84\php.exe' artisan ...`. Lặp lại PATH trong từng PowerShell mới. |
| MySQL báo `Access denied` hoặc `Connection refused` | Kiểm tra MySQL đã **Start** trong XAMPP và thông tin `DB_*`/`DATABASE_URL` giống nhau. |
| Trang báo `Dịch vụ cửa hàng đang tạm thời không khả dụng` sau đăng nhập | Rust API không chạy, bị tắt hoặc dùng sai cổng. Để cửa sổ `cargo run` mở; so khớp `RUST_API_BIND` với `RUST_API_URL`, mặc định cổng `8080`. |
| `Invalid default value for last_sent_at` khi migrate | Dùng phiên bản migration hiện tại trong repo, trong đó cột này là `dateTime`; sau đó chạy lại `& 'C:\php84\php.exe' artisan migrate --seed`. Nếu migration đã tạo dở bảng, sao lưu và kiểm tra database trước khi xóa bảng thủ công. |
| `An administrator already exists` | Lệnh tạo tài khoản quản trị chỉ chạy một lần. Dùng tài khoản quản trị đã có hoặc database mới. |

Kiểm tra nhanh hai cổng đang lắng nghe:

```powershell
Get-NetTCPConnection -State Listen -LocalPort 8000,8080
```

`8000` là Laravel, `8080` là Rust. Nếu một cổng không xuất hiện, mở lại terminal tương ứng và chạy dịch vụ đó.

## Tài liệu chính thức

- [Cài Rust bằng rustup](https://rust-lang.org/tools/install/)
- [Cài bộ công cụ C++ MSVC](https://learn.microsoft.com/en-us/cpp/overview/acquire-msvc)
- [Yêu cầu PHP của Laravel 12](https://laravel.com/docs/12.x/deployment#server-requirements)
- [Tải Composer](https://getcomposer.org/download/)
