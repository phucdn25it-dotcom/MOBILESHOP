<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        if (!Schema::hasColumn('payments', 'expires_at')) {
            Schema::table('payments', function (Blueprint $table): void {
                $table->timestamp('expires_at')->nullable()->index();
            });
        }

        if (!Schema::hasTable('password_reset_otps')) {
            Schema::create('password_reset_otps', function (Blueprint $table): void {
                $table->id();
                $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
                $table->string('otp_hash', 255);
                $table->char('nonce', 36);
                $table->unsignedTinyInteger('attempts')->default(0);
                $table->dateTime('expires_at')->index();
                $table->dateTime('last_sent_at');
                $table->timestamps();
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('password_reset_otps');
        if (Schema::hasColumn('payments', 'expires_at')) {
            Schema::table('payments', function (Blueprint $table): void {
                $table->dropIndex(['expires_at']);
                $table->dropColumn('expires_at');
            });
        }
    }
};
