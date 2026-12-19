<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class PttkhtReferenceSeeder extends Seeder
{
    public function run(): void
    {
        $now = now();
        DB::table('categories')->updateOrInsert(
            ['slug' => 'dien-thoai'],
            ['name' => 'Điện thoại', 'is_active' => true, 'created_at' => $now, 'updated_at' => $now]
        );
        $categoryId = DB::table('categories')->where('slug', 'dien-thoai')->value('id');
        $products = json_decode(
            file_get_contents(database_path('seeders/data/pttkht_products.json')),
            true,
            512,
            JSON_THROW_ON_ERROR
        );

        foreach ($products as $item) {
            $brandSlug = Str::slug($item['brand']);
            DB::table('brands')->updateOrInsert(
                ['slug' => $brandSlug],
                ['name' => $item['brand'], 'is_active' => true, 'created_at' => $now, 'updated_at' => $now]
            );
            $brandId = DB::table('brands')->where('slug', $brandSlug)->value('id');
            $sku = 'PTTKHT-'.$item['code'];
            $productSlug = Str::slug($item['name']).'-'.Str::lower($item['code']);

            DB::table('products')->updateOrInsert(
                ['sku' => $sku],
                [
                    'brand_id' => $brandId,
                    'category_id' => $categoryId,
                    'name' => $item['name'],
                    'slug' => $productSlug,
                    'description' => null,
                    'image_url' => null,
                    'price' => $item['price'],
                    'cost' => 0,
                    'ram' => null,
                    'storage' => $item['storage'],
                    'screen' => null,
                    'cpu' => null,
                    'battery' => null,
                    'is_active' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]
            );
            $productId = DB::table('products')->where('sku', $sku)->value('id');
            $variantSku = $sku.'-DEFAULT';
            DB::table('product_variants')->updateOrInsert(
                ['sku' => $variantSku],
                [
                    'product_id' => $productId,
                    'color' => $item['color'],
                    'storage' => $item['storage'],
                    'price' => $item['price'],
                    'is_active' => true,
                    'created_at' => $now,
                    'updated_at' => $now,
                ]
            );
            $variantId = DB::table('product_variants')->where('sku', $variantSku)->value('id');
            $inventoryCreated = DB::table('inventories')->insertOrIgnore([
                'variant_id' => $variantId,
                'on_hand' => $item['stock'],
                'reserved' => 0,
                'created_at' => $now,
                'updated_at' => $now,
            ]);

            if ($inventoryCreated && $item['stock'] > 0) {
                DB::table('inventory_transactions')->insert([
                    'variant_id' => $variantId,
                    'user_id' => null,
                    'quantity_delta' => $item['stock'],
                    'balance_after' => $item['stock'],
                    'reason' => 'opening',
                    'reference' => 'PTTKHT import',
                    'created_at' => $now,
                    'updated_at' => $now,
                ]);
            }
        }
    }
}
