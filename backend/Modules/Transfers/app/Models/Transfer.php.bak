<?php

namespace Modules\Transfers\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Modules\Wallets\Models\Wallet;

class Transfer extends Model
{
    protected $fillable = ['user_id', 'from_wallet_id', 'to_wallet_id', 'amount', 'description', 'transfer_date'];

    protected $casts = ['amount' => 'integer', 'transfer_date' => 'date'];

    public function fromWallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class, 'from_wallet_id');
    }

    public function toWallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class, 'to_wallet_id');
    }
}