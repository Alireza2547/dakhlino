<?php

namespace Modules\Debts\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Modules\Wallets\Models\Wallet;

class DebtPayment extends Model
{
    protected $fillable = ['debt_id', 'wallet_id', 'transaction_id', 'amount', 'paid_at', 'note'];

    protected $casts = [
        'amount' => 'integer',
        'paid_at' => 'date',
    ];

    public function debt(): BelongsTo
    {
        return $this->belongsTo(Debt::class);
    }

    public function wallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class);
    }
}
