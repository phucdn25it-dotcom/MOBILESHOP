<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('phone', 24)->nullable()->unique();
            $table->boolean('is_active')->default(true);
            $table->softDeletes();
        });

        Schema::create('roles', function (Blueprint $t) { $t->id(); $t->string('name')->unique(); $t->string('label'); $t->boolean('is_active')->default(true); $t->timestamps(); });
        Schema::create('permissions', function (Blueprint $t) { $t->id(); $t->string('name')->unique(); $t->string('label'); $t->boolean('is_active')->default(true); $t->timestamps(); });
        Schema::create('role_permissions', function (Blueprint $t) { $t->foreignId('role_id')->constrained()->cascadeOnDelete(); $t->foreignId('permission_id')->constrained()->cascadeOnDelete(); $t->primary(['role_id','permission_id']); });
        Schema::create('user_roles', function (Blueprint $t) { $t->foreignId('user_id')->constrained()->cascadeOnDelete(); $t->foreignId('role_id')->constrained()->restrictOnDelete(); $t->primary(['user_id','role_id']); });
        Schema::create('auth_sessions', function (Blueprint $t) { $t->id(); $t->foreignId('user_id')->constrained()->cascadeOnDelete(); $t->char('token_hash',64)->unique(); $t->timestamp('expires_at')->index(); $t->timestamp('revoked_at')->nullable(); $t->timestamps(); });

        Schema::create('customers', function (Blueprint $t) { $t->id(); $t->foreignId('user_id')->unique()->constrained()->cascadeOnDelete(); $t->date('birth_date')->nullable(); $t->timestamps(); });
        Schema::create('customer_addresses', function (Blueprint $t) { $t->id(); $t->foreignId('customer_id')->constrained()->cascadeOnDelete(); $t->string('recipient'); $t->string('phone',24); $t->string('province'); $t->string('district'); $t->string('address_line'); $t->boolean('is_default')->default(false); $t->timestamps(); });
        Schema::create('categories', function (Blueprint $t) { $t->id(); $t->string('name'); $t->string('slug')->unique(); $t->foreignId('parent_id')->nullable()->constrained('categories')->nullOnDelete(); $t->boolean('is_active')->default(true); $t->timestamps(); });
        Schema::create('brands', function (Blueprint $t) { $t->id(); $t->string('name')->unique(); $t->string('slug')->unique(); $t->boolean('is_active')->default(true); $t->timestamps(); });
        Schema::create('suppliers', function (Blueprint $t) { $t->id(); $t->string('name'); $t->string('phone',24)->nullable(); $t->string('email')->nullable(); $t->text('address')->nullable(); $t->boolean('is_active')->default(true); $t->timestamps(); });
        Schema::create('products', function (Blueprint $t) { $t->id(); $t->foreignId('brand_id')->constrained()->restrictOnDelete(); $t->foreignId('category_id')->nullable()->constrained()->nullOnDelete(); $t->string('sku')->unique(); $t->string('name'); $t->string('slug')->unique(); $t->text('description')->nullable(); $t->string('image_url',2048)->nullable(); $t->bigInteger('price'); $t->bigInteger('cost')->default(0); $t->string('ram',16)->nullable(); $t->string('storage',16)->nullable(); $t->string('screen',80)->nullable(); $t->string('cpu',120)->nullable(); $t->string('battery',80)->nullable(); $t->boolean('is_active')->default(true); $t->timestamps(); $t->softDeletes(); $t->index(['brand_id','is_active']); });
        Schema::create('product_images', function (Blueprint $t) { $t->id(); $t->foreignId('product_id')->constrained()->cascadeOnDelete(); $t->string('url',2048); $t->unsignedSmallInteger('position')->default(0); $t->timestamps(); });
        Schema::create('product_variants', function (Blueprint $t) { $t->id(); $t->foreignId('product_id')->constrained()->cascadeOnDelete(); $t->string('sku')->unique(); $t->string('color',60); $t->string('storage',16); $t->bigInteger('price'); $t->boolean('is_active')->default(true); $t->timestamps(); $t->unique(['product_id','color','storage']); });
        Schema::create('inventories', function (Blueprint $t) { $t->id(); $t->foreignId('variant_id')->unique()->constrained('product_variants')->cascadeOnDelete(); $t->integer('on_hand')->default(0); $t->integer('reserved')->default(0); $t->timestamps(); });
        Schema::create('inventory_transactions', function (Blueprint $t) { $t->id(); $t->foreignId('variant_id')->constrained('product_variants')->restrictOnDelete(); $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete(); $t->integer('quantity_delta'); $t->integer('balance_after'); $t->string('reason'); $t->string('reference')->nullable(); $t->timestamps(); $t->index(['variant_id','created_at']); });
        Schema::create('imeis', function (Blueprint $t) { $t->id(); $t->foreignId('variant_id')->constrained('product_variants')->restrictOnDelete(); $t->string('imei',32)->unique(); $t->string('status')->default('in_stock'); $t->foreignId('order_item_id')->nullable(); $t->timestamps(); });

        Schema::create('carts', function (Blueprint $t) { $t->id(); $t->foreignId('user_id')->nullable()->unique()->constrained()->cascadeOnDelete(); $t->string('guest_key',64)->nullable()->unique(); $t->timestamps(); });
        Schema::create('cart_items', function (Blueprint $t) { $t->id(); $t->foreignId('cart_id')->constrained()->cascadeOnDelete(); $t->foreignId('variant_id')->constrained('product_variants')->cascadeOnDelete(); $t->integer('quantity'); $t->timestamps(); $t->unique(['cart_id','variant_id']); });
        Schema::create('promotions', function (Blueprint $t) { $t->id(); $t->string('code')->unique(); $t->unsignedTinyInteger('percent_off'); $t->bigInteger('min_subtotal')->default(0); $t->timestamp('starts_at')->nullable(); $t->timestamp('ends_at')->nullable(); $t->boolean('is_active')->default(true); $t->timestamps(); });
        Schema::create('orders', function (Blueprint $t) { $t->id(); $t->string('number')->unique(); $t->uuid('idempotency_key')->unique(); $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete(); $t->string('recipient'); $t->string('phone',24); $t->text('shipping_address'); $t->bigInteger('subtotal'); $t->bigInteger('discount')->default(0); $t->bigInteger('shipping_fee')->default(0); $t->bigInteger('total'); $t->string('status')->default('pending')->index(); $t->string('payment_method'); $t->boolean('stock_released')->default(false); $t->timestamp('completed_at')->nullable(); $t->timestamps(); });
        Schema::create('order_items', function (Blueprint $t) { $t->id(); $t->foreignId('order_id')->constrained()->cascadeOnDelete(); $t->foreignId('variant_id')->nullable()->constrained('product_variants')->nullOnDelete(); $t->string('product_name'); $t->string('sku'); $t->string('color',60); $t->string('storage',16); $t->integer('quantity'); $t->bigInteger('unit_price'); $t->bigInteger('unit_cost')->default(0); $t->timestamps(); });
        Schema::table('imeis', function (Blueprint $t) { $t->foreign('order_item_id')->references('id')->on('order_items')->nullOnDelete(); });
        Schema::create('order_status_histories', function (Blueprint $t) { $t->id(); $t->foreignId('order_id')->constrained()->cascadeOnDelete(); $t->string('status'); $t->text('note')->nullable(); $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete(); $t->timestamps(); });
        Schema::create('payments', function (Blueprint $t) { $t->id(); $t->foreignId('order_id')->constrained()->cascadeOnDelete(); $t->string('method'); $t->string('status')->default('pending'); $t->bigInteger('amount'); $t->string('reference')->nullable()->unique(); $t->timestamps(); });
        Schema::create('promotion_usages', function (Blueprint $t) { $t->id(); $t->foreignId('promotion_id')->constrained()->restrictOnDelete(); $t->foreignId('order_id')->unique()->constrained()->cascadeOnDelete(); $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete(); $t->timestamps(); });
        Schema::create('wishlists', function (Blueprint $t) { $t->id(); $t->foreignId('user_id')->constrained()->cascadeOnDelete(); $t->foreignId('product_id')->constrained()->cascadeOnDelete(); $t->timestamps(); $t->unique(['user_id','product_id']); });
        Schema::create('product_reviews', function (Blueprint $t) { $t->id(); $t->foreignId('user_id')->constrained()->cascadeOnDelete(); $t->foreignId('product_id')->constrained()->cascadeOnDelete(); $t->foreignId('order_item_id')->nullable()->constrained()->nullOnDelete(); $t->unsignedTinyInteger('rating'); $t->text('body'); $t->string('status')->default('pending'); $t->timestamps(); });
        Schema::create('warranties', function (Blueprint $t) { $t->id(); $t->foreignId('order_item_id')->unique()->constrained()->cascadeOnDelete(); $t->string('serial_number')->nullable()->unique(); $t->date('starts_on'); $t->date('ends_on'); $t->string('status')->default('active'); $t->timestamps(); });
        Schema::create('return_requests', function (Blueprint $t) { $t->id(); $t->foreignId('order_id')->constrained()->cascadeOnDelete(); $t->foreignId('user_id')->constrained()->cascadeOnDelete(); $t->text('reason'); $t->string('status')->default('requested'); $t->timestamps(); });
        Schema::create('activity_logs', function (Blueprint $t) { $t->id(); $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete(); $t->string('action'); $t->string('subject_type')->nullable(); $t->unsignedBigInteger('subject_id')->nullable(); $t->json('metadata')->nullable(); $t->timestamps(); $t->index(['subject_type','subject_id']); });
        Schema::create('settings', function (Blueprint $t) { $t->string('key')->primary(); $t->text('value')->nullable(); $t->timestamps(); });
        Schema::create('purchase_orders', function (Blueprint $t) { $t->id(); $t->foreignId('supplier_id')->constrained()->restrictOnDelete(); $t->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete(); $t->string('status')->default('draft'); $t->bigInteger('total')->default(0); $t->timestamp('received_at')->nullable(); $t->timestamps(); });
        Schema::create('purchase_order_items', function (Blueprint $t) { $t->id(); $t->foreignId('purchase_order_id')->constrained()->cascadeOnDelete(); $t->foreignId('variant_id')->constrained('product_variants')->restrictOnDelete(); $t->integer('quantity'); $t->bigInteger('unit_cost'); $t->timestamps(); });
    }

    public function down(): void
    {
        foreach (['purchase_order_items','purchase_orders','settings','activity_logs','return_requests','warranties','product_reviews','wishlists','promotion_usages','payments','order_status_histories','imeis','order_items','orders','promotions','cart_items','carts','inventory_transactions','inventories','product_variants','product_images','products','suppliers','brands','categories','customer_addresses','customers','auth_sessions','user_roles','role_permissions','permissions','roles'] as $table) Schema::dropIfExists($table);
        Schema::table('users', function (Blueprint $table) { $table->dropColumn(['phone','is_active','deleted_at']); });
    }
};
