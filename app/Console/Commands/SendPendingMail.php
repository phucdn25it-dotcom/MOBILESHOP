<?php

namespace App\Console\Commands;

use App\Mail\OrderConfirmation;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Throwable;

class SendPendingMail extends Command
{
    protected $signature = 'shop:mail:send-pending {--limit=25 : Maximum messages to process}';
    protected $description = 'Deliver queued shop emails and schedule retries for transient failures.';

    public function handle(): int
    {
        $limit = max(1, min(100, (int) $this->option('limit')));
        $ids = DB::table('mail_outbox')
            ->whereNull('sent_at')
            ->whereRaw('next_attempt_at <= CURRENT_TIMESTAMP')
            ->where(function ($query): void {
                $query->whereNull('claimed_at')->orWhereRaw('claimed_at < DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 10 MINUTE)');
            })
            ->orderByDesc('id')
            ->limit($limit)
            ->pluck('id');

        $sent = 0;
        foreach ($ids as $id) {
            $claimed = DB::table('mail_outbox')
                ->where('id', $id)
                ->whereNull('sent_at')
                ->whereRaw('next_attempt_at <= CURRENT_TIMESTAMP')
                ->where(function ($query): void {
                    $query->whereNull('claimed_at')->orWhereRaw('claimed_at < DATE_SUB(CURRENT_TIMESTAMP, INTERVAL 10 MINUTE)');
                })
                ->update([
                    'claimed_at' => DB::raw('CURRENT_TIMESTAMP'),
                    'updated_at' => DB::raw('CURRENT_TIMESTAMP'),
                ]);
            if (!$claimed) {
                continue;
            }

            $message = DB::table('mail_outbox')->where('id', $id)->first();
            try {
                $order = json_decode($message->payload, true, 512, JSON_THROW_ON_ERROR);
                Mail::to($message->recipient)->send(new OrderConfirmation($order));
                $updates = [
                    'sent_at' => DB::raw('CURRENT_TIMESTAMP'),
                    'claimed_at' => null,
                    'attempts' => DB::raw('attempts + 1'),
                    'updated_at' => DB::raw('CURRENT_TIMESTAMP'),
                ];
                if (($order['event'] ?? null) === 'password_reset') {
                    $updates['payload'] = json_encode(['event' => 'password_reset', 'otp' => '[redacted]'], JSON_THROW_ON_ERROR);
                }
                DB::table('mail_outbox')->where('id', $id)->update($updates);
                $sent++;
            } catch (Throwable $error) {
                $attempt = (int) $message->attempts + 1;
                $retryMinutes = min(360, 5 * (2 ** min($attempt - 1, 6)));
                DB::table('mail_outbox')->where('id', $id)->update([
                    'claimed_at' => null,
                    'attempts' => $attempt,
                    'next_attempt_at' => DB::raw("DATE_ADD(CURRENT_TIMESTAMP, INTERVAL {$retryMinutes} MINUTE)"),
                    'updated_at' => DB::raw('CURRENT_TIMESTAMP'),
                ]);
                Log::warning('Shop email delivery failed; it will be retried.', [
                    'mail_outbox_id' => $id,
                    'exception' => $error::class,
                ]);
            }
        }

        $this->info("Delivered {$sent} email(s).");
        return self::SUCCESS;
    }
}
