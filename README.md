# MOBILE SHOP

Laravel 12 renders the supplied storefront in Blade. The Laravel web layer keeps the session token server-side and proxies requests to a local Rust Axum API. Rust uses SQLx and MySQL for authentication, catalogue, cart, checkout, inventory, and back-office operations.

## Requirements

- PHP 8.4.1+ with PDO MySQL, OpenSSL, Mbstring, Ctype, Fileinfo, and Tokenizer (required by the locked dependencies)
- Composer 2
- MySQL 8 or compatible MariaDB (XAMPP is suitable)
- Rust stable with Cargo and the Windows MSVC C++ build tools
- Node.js for JavaScript syntax checks

## Windows setup

1. Start MySQL from the XAMPP Control Panel and create the `mobileshop` database.
2. Copy `.env.example` to `.env`, set the database credentials, and set `APP_URL=http://127.0.0.1:8000`.
3. Install Laravel dependencies and create the application key:

   ```powershell
   $env:Path = "C:\php84;$env:Path"
   php -v
   composer install
   & 'C:\php84\php.exe' artisan key:generate
   ```

4. Copy `rust-backend/.env.example` to `rust-backend/.env`. Set `DATABASE_URL` to the same MySQL database.
5. Create the schema, six current catalogue products, starter permissions, and the 12 phone records adapted from `PTTKHT-main`:

   ```powershell
   & 'C:\php84\php.exe' artisan migrate --seed
   ```

   The `PTTKHT-main` SQL export is SQLite data. The `PttkhtReferenceSeeder` maps its phone catalogue into this app's MySQL tables (`brands`, `products`, `product_variants`, `inventories`, and `inventory_transactions`) and can be rerun without resetting imported stock. To inspect the database in phpMyAdmin, open `http://localhost/phpmyadmin` and select `mobileshop`.

   To create the database from the provided SQL file instead, open phpMyAdmin, choose **Import**, select `database/phpmyadmin_mobileshop.sql`, and run it. The file creates the `mobileshop` database and imports the schema plus the shop's starter catalogue and reference data. It does not drop tables, so import it into an empty database. It intentionally excludes accounts, orders, and customer data. Set the same database name and credentials in both `.env` and `rust-backend/.env`.

   Laravel sessions, cache, queued jobs, and failed jobs also use MySQL tables in `mobileshop`. Rust and Laravel business data use this same MySQL database. phpMyAdmin displays and manages those tables; the application connects to MySQL directly. Operational session, cache, and job rows are not included in the starter SQL export.

6. Create the first administrator. This command prompts for a password and refuses to run once an administrator exists:

   ```powershell
   & 'C:\php84\php.exe' artisan shop:admin:create
   ```

7. Run Rust in one terminal:

   ```powershell
   cd rust-backend
   cargo run
   ```

8. Run Laravel in a second terminal from the project root:

   ```powershell
   & 'C:\php84\php.exe' artisan serve --host=127.0.0.1 --port=8000
   ```

Open `http://127.0.0.1:8000`. The browser calls Laravel routes; it never receives the Rust bearer token. Laravel applies CSRF protection to web mutations, while Rust checks the token and permissions on every protected API operation.

## Mail

Order, order-status, payment-expiry, refund, and password-reset messages are written to the MySQL `mail_outbox` in the same transaction as their business changes. Configure `MAIL_MAILER`, `MAIL_HOST`, `MAIL_PORT`, `MAIL_USERNAME`, `MAIL_PASSWORD`, `MAIL_ENCRYPTION`, and `MAIL_FROM_ADDRESS` in the ignored `.env` file with credentials from your SMTP provider. Then run the scheduler in another terminal:

```powershell
& 'C:\php84\php.exe' artisan schedule:work
```

The scheduled `shop:mail:send-pending` command checks the outbox every second, processes one message per tick, and retries transient failures. Configure a working mail transport before starting the scheduler. Expired online payments are swept by the Rust API every 10 seconds; the API must remain running for automatic cancellation and stock restoration.

Online checkout uses VietQR. Set `SHOP_QR_BANK_BIN`, `SHOP_QR_BANK_NAME`, `SHOP_QR_ACCOUNT`, `SHOP_QR_ACCOUNT_NAME`, and `SHOP_QR_EXPIRY_MINUTES` in `.env` using the shop's verified receiving account; these values are blank in `.env.example`. Orders paid by transfer expire after five minutes by default, then their payment is marked expired, the order is cancelled, held stock is restored, and a notification email is queued. Staff confirm the transfer in the payment screen with the bank reference; no bank webhook or automatic bank-statement matching is configured.

Password recovery sends a six-digit OTP by email. It expires after ten minutes, allows five attempts, and limits resends to one per minute.

See [docs/PROJECT-STRUCTURE.md](docs/PROJECT-STRUCTURE.md) for the MVC and mail directory layout.

## Implemented workflows

- Customer registration and shared customer/staff login, Argon2id password hashes, expiring hashed session tokens, and logout revocation.
- Database-backed product catalogue, filters, product variants, cart, coupon checks, and checkout with current server-side prices and inventory locks.
- Order status transitions, cancellation stock restoration, VietQR payment expiry and confirmation, status/refund email notifications, and warranty creation after order completion.
- Email OTP password recovery with expiry, attempt limits, resend throttling, and session revocation after a successful reset.
- Back-office search, status filters, sorting, and pagination for supported modules; product/category/brand/supplier management; staff and role-permission administration; purchasing receipts; inventory adjustment and movement history; IMEI; orders/payments; reviews; warranties; returns; activity logs; and sales/inventory summaries.
- Customer order history and status tracking, wishlists, product reviews, and return requests within seven days of order completion.
- Initial schema and catalogue/role seeds in Laravel migrations and seeders. The reference catalogue contributes 12 products with a total opening stock of 105 units. Important stock, order, return, payment, and audit operations are recorded in MySQL transactions.

## Development checks

```powershell
$env:Path = "C:\php84;$env:Path"
composer validate --no-check-publish
& 'C:\php84\php.exe' artisan test
node --check public/assets/shop.js
node --check public/assets/admin.js
cd rust-backend
cargo test
```

The original HTML file remains unchanged. Its business mock data and browser storage code are not used as operational data. Product imagery in the seed catalog is retained; staff can reference local `/images/` assets or HTTP(S) URLs when creating products. The project does not connect to an external payment processor.
