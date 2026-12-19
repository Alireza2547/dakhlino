<?php

namespace Modules\Debts\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DebtInstallment extends Model
{
    protected $fillable = ['debt_id', 'number', 'amount', 'due_date'];

    protected $casts = [
        'number' => 'integer',
        'amount' => 'integer',
        'due_date' => 'date',
    ];

    public function debt(): BelongsTo
    {
        return $this->belongsTo(Debt::class);
    }
}
