<?php

namespace App\Http\Controllers\Auth;

use App\Http\Controllers\Controller;
use App\Services\RustApiService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;
use Throwable;

class SessionController extends Controller
{
    public function login(Request $request, RustApiService $api)
    {
        $data = $request->validate(['identity' => ['required','string','max:254'], 'password' => ['required','string','max:200']]);
        $key = 'login:'.sha1(strtolower($data['identity']).'|'.$request->ip());
        if (RateLimiter::tooManyAttempts($key, 8)) throw ValidationException::withMessages(['identity' => 'Thử lại sau '.RateLimiter::availableIn($key).' giây.']);
        try { $result = $api->post('/api/v1/auth/login', $data); }
        catch (\RuntimeException $e) { RateLimiter::hit($key, 60); throw ValidationException::withMessages(['identity' => $e->getMessage()]); }
        RateLimiter::clear($key);
        $request->session()->regenerate();
        $request->session()->put(['rust_token' => $result['token'], 'customer' => $result['user']]);
        return response()->json(['user' => $result['user'], 'csrf_token' => $request->session()->token()]);
    }

    public function register(Request $request, RustApiService $api)
    {
        $data = $request->validate(['name' => ['required','string','max:160'], 'email' => ['required','email','max:254'], 'phone' => ['required','string','max:24'], 'password' => ['required','string','min:10','confirmed']]);
        try { $result = $api->post('/api/v1/auth/register', $data); }
        catch (\RuntimeException $e) { throw ValidationException::withMessages(['email' => $e->getMessage()]); }
        $request->session()->regenerate();
        $request->session()->put(['rust_token' => $result['token'], 'customer' => $result['user']]);
        return response()->json(['user' => $result['user'], 'csrf_token' => $request->session()->token()], 201);
    }

    public function requestPasswordReset(Request $request, RustApiService $api)
    {
        $data = $request->validate(['email' => ['required','email','max:254']]);
        return response()->json($api->post('/api/v1/auth/password-reset/request', $data));
    }

    public function resetPassword(Request $request, RustApiService $api)
    {
        $data = $request->validate([
            'email' => ['required','email','max:254'],
            'otp' => ['required','digits:6'],
            'password' => ['required','string','min:10','confirmed'],
        ]);
        return response()->json($api->post('/api/v1/auth/password-reset/confirm', $data));
    }

    public function logout(Request $request, RustApiService $api)
    {
        $token = $request->session()->get('rust_token');
        if ($token) {
            try {
                $api->post('/api/v1/auth/logout', [], $token);
            } catch (Throwable $error) {
                Log::warning('Rust token revocation failed during logout.', [
                    'exception' => $error::class,
                ]);
            }
        }
        $request->session()->invalidate();
        $request->session()->regenerateToken();
        return response()->json(['ok' => true, 'csrf_token' => $request->session()->token()]);
    }
}
