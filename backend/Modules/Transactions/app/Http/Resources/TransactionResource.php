<?php

namespace Modules\Transactions\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TransactionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'type' => $this->type,
            'amount' => $this->amount,
            'description' => $this->description,
            'wallet_id' => $this->wallet_id,
            'category_id' => $this->category_id,
            'wallet' => $this->wallet->name,
            'category' => $this->category->name,
            'date' => $this->transaction_date->toDateString(),
        ];
    }
}
