<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\RustApiService;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class AdminApiController extends Controller
{
    private const RESOURCES = ['products','categories','brands','suppliers','customers','imports','inventory','inventory_transactions','orders','payments','users','roles','permissions','rbac','reports','logs','settings','imei','promotions','warranties','returns','reviews'];

    public function index(Request $request, RustApiService $api, string $resource)
    {
        $this->guard($request, $resource, 'read');
        return response()->json($api->get('/api/v1/admin/'.$resource, $request->only(['q','status','page','per_page','sort','direction']), $request->session()->get('rust_token')));
    }

    public function store(Request $request, RustApiService $api, string $resource)
    {
        $this->guard($request, $resource, 'create');
        return response()->json($api->post('/api/v1/admin/'.$resource, $request->all(), $request->session()->get('rust_token')), 201);
    }

    public function update(Request $request, RustApiService $api, string $resource, int $id)
    {
        $this->guard($request, $resource, 'update');
        return response()->json($api->patch('/api/v1/admin/'.$resource.'/'.$id, $request->all(), $request->session()->get('rust_token')));
    }

    public function destroy(Request $request, RustApiService $api, string $resource, int $id)
    {
        $this->guard($request, $resource, 'delete');
        return response()->json($api->delete('/api/v1/admin/'.$resource.'/'.$id, $request->session()->get('rust_token')));
    }

    public function uploadImage(Request $request)
    {
        $user = $request->session()->get('customer');
        abort_unless($request->session()->has('rust_token') && is_array($user), 401);
        $permissions = $user['permissions'] ?? [];
        abort_unless(in_array('*', $permissions, true) || in_array('products.create', $permissions, true) || in_array('products.update', $permissions, true), 403);
        $data = $request->validate(['image' => ['required','image','mimes:jpg,jpeg,png,webp','max:5120']]);
        $file = $data['image'];
        $filename = Str::uuid()->toString().'.'.strtolower($file->getClientOriginalExtension());
        $file->move(public_path('images'), $filename);
        return response()->json(['url' => '/images/'.$filename], 201);
    }

    private function guard(Request $request, string $resource, string $action): void
    {
        abort_unless(in_array($resource, self::RESOURCES, true), 404);
        $user = $request->session()->get('customer');
        abort_unless($request->session()->has('rust_token') && is_array($user) && in_array($user['role'] ?? '', ['administrator','manager','sales','warehouse'], true), 403);
        $permissions = $user['permissions'] ?? [];
        if (in_array('*', $permissions, true)) return;
        $permission = match ($resource) {
            'products' => ['read'=>'products.read','create'=>'products.create','update'=>'products.update','delete'=>'products.delete'][$action],
            'categories' => 'categories.manage', 'brands' => 'brands.manage', 'suppliers' => 'suppliers.manage',
            'customers' => $action === 'delete' ? 'customers.update' : 'customers.read',
            'imports' => $action === 'read' ? 'imports.read' : ($action === 'create' ? 'imports.create' : 'imports.receive'),
            'inventory','inventory_transactions' => $action === 'read' ? 'inventory.read' : 'inventory.adjust',
            'orders' => $action === 'read' ? 'orders.read' : (($request->input('status') === 'cancelled') ? 'orders.cancel' : 'orders.update'),
            'payments' => $action === 'read' ? 'payments.read' : (($request->input('status') === 'refunded') ? 'payments.refund' : 'payments.confirm'),
            'users' => $action === 'read' ? 'users.read' : 'users.manage',
            'roles','permissions','rbac' => 'roles.manage', 'reports' => 'reports.view', 'logs' => 'logs.read',
            'settings' => 'settings.manage', 'imei' => 'imei.manage', 'promotions' => 'promotions.manage',
            'warranties' => 'warranties.manage', 'returns' => 'returns.manage', 'reviews' => 'reviews.moderate',
            default => null,
        };
        abort_unless($permission && in_array($permission, $permissions, true), 403);
    }
}
