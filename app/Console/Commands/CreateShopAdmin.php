<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class CreateShopAdmin extends Command
{
    protected $signature = 'shop:admin:create';
    protected $description = 'Create the first administrator account (only when none exists).';

    public function handle(): int
    {
        $roleId = DB::table('roles')->where('name', 'administrator')->value('id');
        if (!$roleId) {
            $this->error('Run php artisan migrate --seed first.');
            return self::FAILURE;
        }
        $exists = DB::table('user_roles')->join('roles', 'roles.id', '=', 'user_roles.role_id')->where('roles.name', 'administrator')->exists();
        if ($exists) {
            $this->error('An administrator already exists; this one-time command is locked.');
            return self::FAILURE;
        }

        $name = trim((string) $this->ask('Administrator name'));
        $email = Str::lower(trim((string) $this->ask('Email')));
        $phone = trim((string) $this->ask('Phone'));
        $password = (string) $this->secret('Password (at least 12 characters)');
        if ($name === '' || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($phone) < 9 || strlen($password) < 12) {
            $this->error('Name, email, phone, or password is invalid.');
            return self::FAILURE;
        }
        if (DB::table('users')->where('email', $email)->orWhere('phone', $phone)->exists()) {
            $this->error('That email or phone is already in use.');
            return self::FAILURE;
        }

        DB::transaction(function () use ($roleId, $name, $email, $phone, $password) {
            DB::table('roles')->where('id', $roleId)->lockForUpdate()->first();
            if (DB::table('user_roles')->join('roles', 'roles.id', '=', 'user_roles.role_id')->where('roles.name', 'administrator')->exists()) {
                throw new \RuntimeException('An administrator already exists; this one-time command is locked.');
            }
            $userId = DB::table('users')->insertGetId([
                'name' => $name, 'email' => $email, 'phone' => $phone,
                'password' => password_hash($password, PASSWORD_ARGON2ID), 'is_active' => true,
                'created_at' => now(), 'updated_at' => now(),
            ]);
            DB::table('user_roles')->insert(['user_id' => $userId, 'role_id' => $roleId]);
            DB::table('activity_logs')->insert([
                'user_id' => $userId, 'action' => 'administrator.bootstrap',
                'subject_type' => 'users', 'subject_id' => $userId,
                'created_at' => now(), 'updated_at' => now(),
            ]);
        });
        $this->info("Administrator created: {$email}");
        return self::SUCCESS;
    }
}
