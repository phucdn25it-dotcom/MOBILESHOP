<?php

namespace App\Http\Controllers\Storefront;

use App\Http\Controllers\Controller;
use App\Services\RustApiService;
use Illuminate\Http\Request;

class HomeController extends Controller
{
    public function __invoke(Request $request, RustApiService $api)
    {
        $catalogue = $api->get('/api/v1/products', $request->only(['q','brand','min_price','max_price','ram','storage','in_stock','sort','page']));
        return view('storefront.index', ['catalogue' => $catalogue['data'] ?? [], 'customer' => $request->session()->get('customer')]);
    }
}
