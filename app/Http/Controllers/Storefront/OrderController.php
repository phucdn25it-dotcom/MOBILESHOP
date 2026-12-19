<?php

namespace App\Http\Controllers\Storefront;

use App\Http\Controllers\Controller;
use App\Services\RustApiService;
use Illuminate\Http\Request;

class OrderController extends Controller
{
    public function store(Request $request, RustApiService $api)
    {
        abort_unless($request->session()->has('rust_token'), 401);
        $data = $request->validate([
            'recipient' => ['required','string','max:160'], 'phone' => ['required','string','max:24'],
            'shipping_address' => ['required','string','max:500'], 'payment_method' => ['required','in:cod,bank_transfer,qr'],
            'items' => ['required','array','min:1','max:30'], 'items.*.variant_id' => ['required','integer','min:1'], 'items.*.quantity' => ['required','integer','min:1','max:20'],
            'promotion_code' => ['nullable','string','max:40'], 'idempotency_key' => ['required','uuid'],
        ]);
        $result = $api->post('/api/v1/orders', $data, $request->session()->get('rust_token'));
        return response()->json($result, 201);
    }
}
