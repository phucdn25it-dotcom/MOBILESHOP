<?php

namespace App\Http\Controllers\Storefront;

use App\Http\Controllers\Controller;
use App\Services\RustApiService;
use Illuminate\Http\Request;

class CartController extends Controller
{
    private function token(Request $request): string
    {
        abort_unless($request->session()->has('rust_token'), 401, 'Đăng nhập để sử dụng giỏ hàng.');
        return $request->session()->get('rust_token');
    }

    public function index(Request $request, RustApiService $api)
    {
        return response()->json($api->get('/api/v1/cart', [], $this->token($request)));
    }

    public function store(Request $request, RustApiService $api)
    {
        $data = $request->validate(['variant_id' => ['required','integer','min:1'], 'quantity' => ['required','integer','min:1','max:20']]);
        return response()->json($api->post('/api/v1/cart', $data, $this->token($request)), 201);
    }

    public function update(Request $request, int $variant, RustApiService $api)
    {
        $data = $request->validate(['variant_id' => ['required','integer'], 'quantity' => ['required','integer','min:0','max:20']]);
        return response()->json($api->patch('/api/v1/cart/'.$variant, $data, $this->token($request)));
    }
}
