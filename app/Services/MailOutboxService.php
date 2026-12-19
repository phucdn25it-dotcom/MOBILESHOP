<?php

namespace App\Services;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class MailOutboxService
{
    public function queueOrderConfirmation(?string $recipient, array $order, string $idempotencyKey): bool
    {
        if (!$recipient || !filter_var($recipient, FILTER_VALIDATE_EMAIL) || empty($order['number'])) {
            return false;
        }

        return DB::table('mail_outbox')->insertOrIgnore([
            'recipient' => Str::lower($recipient),
            'dedupe_key' => 'order:'.hash('sha256', $idempotencyKey),
            'payload' => json_encode($order, JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE),
            'attempts' => 0,
            'next_attempt_at' => DB::raw('CURRENT_TIMESTAMP'),
            'created_at' => DB::raw('CURRENT_TIMESTAMP'),
            'updated_at' => DB::raw('CURRENT_TIMESTAMP'),
        ]) > 0;
    }
}
