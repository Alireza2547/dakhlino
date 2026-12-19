<?php

namespace Modules\Transfers\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TransferResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'from_wallet_id' => $this->from_wallet_id,
            'to_wallet_id' => $this->to_wallet_id,
            'from_wallet' => $this->fromWallet->name,
            'to_wallet' => $this->toWallet->name,
            'amount' => $this->amount,
            'description' => $this->description,
            'date' => $this->transfer_date->toDateString(),
        ];
    }
}