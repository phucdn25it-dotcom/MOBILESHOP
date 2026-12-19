<?php

namespace App\Http\Controllers\Storefront;

use App\Http\Controllers\Controller;
use App\Services\RustApiService;
use Illuminate\Http\Request;

class CustomerController extends Controller
{
    private function token(Request $request): string
    {
        abort_unless($request->session()->has('rust_token'), 401);
        return $request->session()->get('rust_token');
    }

    public function orders(Request $request, RustApiService $api)
    {
        return response()->json($api->get('/api/v1/me/orders', [], $this->token($request)));
    }

    public function wishlist(Request $request, RustApiService $api)
    {
        return response()->json($api->get('/api/v1/me/wishlist', [], $this->token($request)));
    }

    public function saveWishlist(Request $request, RustApiService $api, int $product)
    {
        return response()->json($api->post('/api/v1/me/wishlist/'.$product, [], $this->token($request)));
    }

    public function removeWishlist(Request $request, RustApiService $api, int $product)
    {
        return response()->json($api->delete('/api/v1/me/wishlist/'.$product, $this->token($request)));
    }

    public function requestReturn(Request $request, RustApiService $api)
    {
        $data = $request->validate(['order_id' => ['required','integer','min:1'], 'reason' => ['required','string','min:10','max:2000']]);
        return response()->json($api->post('/api/v1/me/returns', $data, $this->token($request)), 201);
    }

    public function review(Request $request, RustApiService $api)
    {
        $data = $request->validate(['order_item_id' => ['required','integer','min:1'], 'rating' => ['required','integer','min:1','max:5'], 'body' => ['required','string','min:10','max:2000']]);
        return response()->json($api->post('/api/v1/me/reviews', $data, $this->token($request)), 201);
    }
}
