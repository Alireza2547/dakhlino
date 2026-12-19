<?php

namespace Modules\Debts\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Debt extends Model
{
    protected $fillable = ['user_id', 'kind', 'title', 'party', 'total_amount', 'start_date', 'due_date', 'description'];

    protected $casts = [
        'total_amount' => 'integer',
        'start_date' => 'date',
        'due_date' => 'date',
    ];

    public function installments(): HasMany
    {
        return $this->hasMany(DebtInstallment::class)->orderBy('number');
    }

    public function payments(): HasMany
    {
        return $this->hasMany(DebtPayment::class)->orderByDesc('paid_at')->orderByDesc('id');
    }
}
