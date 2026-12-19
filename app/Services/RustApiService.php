<?php

namespace App\Services;

use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Http;
use RuntimeException;

class RustApiService
{
    private function request(?string $token = null): PendingRequest
    {
        $request = Http::baseUrl(rtrim(config('services.rust.url'), '/'))
            ->acceptJson()->asJson()->timeout((int) config('services.rust.timeout', 4));
        if ($token) $request = $request->withToken($token);
        return $request;
    }

    public function get(string $path, array $query = [], ?string $token = null): array
    {
        return $this->send(fn () => $this->request($token)->get($path, $query));
    }

    public function post(string $path, array $data = [], ?string $token = null): array
    {
        return $this->send(fn () => $this->request($token)->post($path, $data));
    }

    public function patch(string $path, array $data = [], ?string $token = null): array
    {
        return $this->send(fn () => $this->request($token)->patch($path, $data));
    }

    public function delete(string $path, ?string $token = null): array
    {
        return $this->send(fn () => $this->request($token)->delete($path));
    }

    private function send(callable $request): array
    {
        try {
            $response = $request();
            if ($response->failed()) {
                $message = $response->json('error.message') ?? 'Yêu cầu không được chấp nhận.';
                abort($response->status(), $message);
            }
            return $response->json() ?? [];
        } catch (\Illuminate\Http\Client\ConnectionException $e) {
            abort(503, 'Dịch vụ cửa hàng đang tạm thời không khả dụng.');
        }
    }
}
