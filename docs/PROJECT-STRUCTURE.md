# Project structure

The application keeps the Laravel MVC boundary and the Rust API as separate layers. The mail workflow follows the outbox and CLI-worker pattern used in `ĐỒ ÁN CƠ SỞ`, with Laravel Mail and the existing MySQL connection.

```text
MOBILESHOP/
├── app/
│   ├── Console/Commands/SendPendingMail.php
│   ├── Http/Controllers/
│   │   ├── Auth/
│   │   ├── Admin/
│   │   └── Storefront/
│   ├── Mail/OrderConfirmation.php
│   └── Services/
│       ├── MailOutboxService.php
│       └── RustApiService.php
├── database/
│   ├── migrations/
│   └── seeders/
├── resources/views/
│   ├── emails/order-confirmation.blade.php
│   └── storefront/
├── routes/
│   ├── api.php
│   ├── console.php
│   └── web.php
└── rust-backend/
    └── src/main.rs
```

After Laravel records an order in Rust, it adds a deduplicated confirmation message to `mail_outbox`. `shop:mail:send-pending` sends due messages and retries failures with increasing delays. The scheduler runs that command every minute when `php artisan schedule:work` is active.
