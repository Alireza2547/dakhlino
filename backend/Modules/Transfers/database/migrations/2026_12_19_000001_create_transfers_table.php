<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('transfers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('from_wallet_id')->constrained('wallets');
            $table->foreignId('to_wallet_id')->constrained('wallets');
            $table->unsignedBigInteger('amount');
            $table->text('description')->nullable();
            $table->date('transfer_date');
            $table->timestamps();
            $table->index(['user_id', 'transfer_date']);
        });

        DB::statement('ALTER TABLE transfers ADD CONSTRAINT transfers_wallets_differ CHECK (from_wallet_id <> to_wallet_id)');
        DB::statement('ALTER TABLE transfers ADD CONSTRAINT transfers_amount_positive CHECK (amount > 0)');
    }

    public function down(): void
    {
        Schema::dropIfExists('transfers');
    }
};