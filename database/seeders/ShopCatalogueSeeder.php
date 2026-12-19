<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class ShopCatalogueSeeder extends Seeder
{
    public function run(): void
    {
        foreach ([['customer','Khách hàng'],['administrator','Quản trị viên'],['manager','Quản lý'],['sales','Nhân viên bán hàng'],['warehouse','Nhân viên kho']] as [$name,$label]) {
            DB::table('roles')->updateOrInsert(['name'=>$name], ['label'=>$label,'is_active'=>true,'updated_at'=>now(),'created_at'=>now()]);
        }
        $permissions = [
            'dashboard.view'=>'Xem tổng quan', 'products.read'=>'Xem sản phẩm', 'products.create'=>'Thêm sản phẩm', 'products.update'=>'Sửa sản phẩm', 'products.delete'=>'Ngừng kinh doanh sản phẩm',
            'categories.manage'=>'Quản lý danh mục', 'brands.manage'=>'Quản lý thương hiệu', 'suppliers.manage'=>'Quản lý nhà cung cấp', 'customers.read'=>'Xem khách hàng', 'customers.update'=>'Sửa khách hàng',
            'promotions.manage'=>'Quản lý khuyến mãi', 'inventory.read'=>'Xem tồn kho', 'inventory.adjust'=>'Điều chỉnh tồn kho', 'imports.read'=>'Xem phiếu nhập', 'imports.create'=>'Lập phiếu nhập', 'imports.receive'=>'Nhận hàng',
            'imei.manage'=>'Quản lý IMEI', 'orders.read'=>'Xem đơn hàng', 'orders.update'=>'Cập nhật đơn hàng', 'orders.cancel'=>'Hủy đơn hàng', 'payments.read'=>'Xem thanh toán', 'payments.confirm'=>'Xác nhận thanh toán', 'payments.refund'=>'Xác nhận hoàn tiền',
            'warranties.manage'=>'Quản lý bảo hành', 'returns.manage'=>'Quản lý đổi trả', 'reviews.moderate'=>'Duyệt đánh giá', 'users.read'=>'Xem nhân viên', 'users.manage'=>'Quản lý nhân viên', 'roles.manage'=>'Quản lý vai trò',
            'reports.view'=>'Xem báo cáo', 'logs.read'=>'Xem nhật ký', 'settings.manage'=>'Quản lý cài đặt',
        ];
        foreach ($permissions as $name=>$label) DB::table('permissions')->updateOrInsert(['name'=>$name], ['label'=>$label,'is_active'=>true,'updated_at'=>now(),'created_at'=>now()]);
        $byRole = [
            'manager'=>array_values(array_diff(array_keys($permissions), ['users.manage','roles.manage','settings.manage'])),
            'sales'=>['dashboard.view','products.read','customers.read','orders.read','orders.update','payments.read','payments.confirm','promotions.manage','reviews.moderate','warranties.manage','returns.manage'],
            'warehouse'=>['dashboard.view','products.read','suppliers.manage','inventory.read','inventory.adjust','imports.read','imports.create','imports.receive','imei.manage','orders.read','warranties.manage','returns.manage'],
        ];
        foreach ($byRole as $roleName=>$permissionNames) {
            $roleId=DB::table('roles')->where('name',$roleName)->value('id');
            $permissionIds=DB::table('permissions')->whereIn('name',$permissionNames)->pluck('id');
            foreach ($permissionIds as $permissionId) DB::table('role_permissions')->updateOrInsert(['role_id'=>$roleId,'permission_id'=>$permissionId],[]);
        }
        DB::table('categories')->updateOrInsert(['slug'=>'dien-thoai'], ['name'=>'Điện thoại','is_active'=>true,'updated_at'=>now(),'created_at'=>now()]);
        $categoryId=DB::table('categories')->where('slug','dien-thoai')->value('id');
        $catalogue=json_decode(file_get_contents(database_path('seeders/data/products.json')),true,512,JSON_THROW_ON_ERROR);
        foreach ($catalogue as $item) {
            $brand=$item['brand']; $brandSlug=Str::slug($brand);
            DB::table('brands')->updateOrInsert(['slug'=>$brandSlug], ['name'=>$brand,'is_active'=>true,'updated_at'=>now(),'created_at'=>now()]);
            $brandId=DB::table('brands')->where('slug',$brandSlug)->value('id');
            DB::table('products')->updateOrInsert(['sku'=>$item['sku']], [
                'brand_id'=>$brandId,'category_id'=>$categoryId,'name'=>$item['name'],'slug'=>Str::slug($item['name']),
                'description'=>$item['description'] ?: null,'image_url'=>$item['image'] ?: null,'price'=>$item['price'],'cost'=>0,
                'ram'=>$item['ram'] ?: null,'storage'=>$item['storage'] ?: null,'screen'=>$item['screen'] ?: null,
                'cpu'=>$item['cpu'] ?: null,'battery'=>$item['battery'] ?: null,'is_active'=>true,'updated_at'=>now(),'created_at'=>now(),
            ]);
            $productId=DB::table('products')->where('sku',$item['sku'])->value('id');
            $colors=array_values(array_unique(array_filter($item['colors'] ?: [$item['color']])));
            foreach ($colors as $index=>$color) {
                $variantSku=$item['sku'].'-'.Str::upper(Str::substr(Str::slug($color),0,8));
                DB::table('product_variants')->updateOrInsert(['sku'=>$variantSku], [
                    'product_id'=>$productId,'color'=>$color,'storage'=>$item['storage'],'price'=>$item['price'],
                    'is_active'=>true,'updated_at'=>now(),'created_at'=>now(),
                ]);
                $variantId=DB::table('product_variants')->where('sku',$variantSku)->value('id');
                // The source lists stock per product, not per color. Keep it on the displayed default color.
                DB::table('inventories')->updateOrInsert(['variant_id'=>$variantId], [
                    'on_hand'=>$index===0?$item['stock']:0,'reserved'=>0,'updated_at'=>now(),'created_at'=>now(),
                ]);
            }
        }
        DB::table('promotions')->updateOrInsert(['code'=>'PHUCTHIEN27'], [
            'percent_off'=>10,'min_subtotal'=>0,'is_active'=>true,'updated_at'=>now(),'created_at'=>now(),
        ]);
    }
}
