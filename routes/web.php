<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Auth\SessionController;
use App\Http\Controllers\Storefront\HomeController;
use App\Http\Controllers\Storefront\OrderController;
use App\Http\Controllers\Storefront\CartController;
use App\Http\Controllers\Admin\AdminApiController;
use App\Http\Controllers\Storefront\CustomerController;

/*
|--------------------------------------------------------------------------
| Web Routes
|--------------------------------------------------------------------------
|
| Here is where you can register web routes for your application. These
| routes are loaded by the RouteServiceProvider within a group which
| contains the "web" middleware group. Now create something great!
|
*/

Route::get('/', HomeController::class)->name('shop.home');
Route::get('/api/catalogue', function (\Illuminate\Http\Request $request, \App\Services\RustApiService $api) {
    return response()->json($api->get('/api/v1/products', $request->only(['q','brand','min_price','max_price','ram','storage','in_stock','sort','page'])));
})->name('shop.catalogue');
Route::get('/api/promotion', function (\Illuminate\Http\Request $request, \App\Services\RustApiService $api) {
    $data = $request->validate(['code' => ['required','string','max:40'], 'subtotal' => ['required','integer','min:0']]);
    return response()->json($api->get('/api/v1/promotions/validate', $data));
})->name('shop.promotion.validate');
Route::post('/login', [SessionController::class, 'login'])->middleware('throttle:10,1')->name('login');
Route::post('/register', [SessionController::class, 'register'])->middleware('throttle:5,1')->name('register');
Route::post('/password/forgot', [SessionController::class, 'requestPasswordReset'])->middleware('throttle:3,1')->name('password.forgot');
Route::post('/password/reset', [SessionController::class, 'resetPassword'])->middleware('throttle:5,1')->name('password.reset');
Route::post('/logout', [SessionController::class, 'logout'])->name('logout');
Route::get('/cart', [CartController::class, 'index'])->name('cart.index');
Route::post('/cart', [CartController::class, 'store'])->name('cart.store');
Route::patch('/cart/{variant}', [CartController::class, 'update'])->whereNumber('variant')->name('cart.update');
Route::post('/orders', [OrderController::class, 'store'])->name('orders.store');
Route::get('/account/orders', [CustomerController::class, 'orders']);
Route::get('/account/wishlist', [CustomerController::class, 'wishlist']);
Route::post('/account/wishlist/{product}', [CustomerController::class, 'saveWishlist'])->whereNumber('product');
Route::delete('/account/wishlist/{product}', [CustomerController::class, 'removeWishlist'])->whereNumber('product');
Route::post('/account/returns', [CustomerController::class, 'requestReturn']);
Route::post('/account/reviews', [CustomerController::class, 'review']);
Route::prefix('/admin-api')->name('admin-api.')->group(function () {
    Route::post('/uploads', [AdminApiController::class, 'uploadImage']);
    Route::get('/{resource}', [AdminApiController::class, 'index'])->where('resource', '[a-z_]+');
    Route::post('/{resource}', [AdminApiController::class, 'store'])->where('resource', '[a-z_]+');
    Route::patch('/{resource}/{id}', [AdminApiController::class, 'update'])->where(['resource' => '[a-z_]+', 'id' => '[0-9]+']);
    Route::delete('/{resource}/{id}', [AdminApiController::class, 'destroy'])->where(['resource' => '[a-z_]+', 'id' => '[0-9]+']);
});
