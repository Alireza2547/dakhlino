<?php

namespace Modules\Transfers\Services;

use Illuminate\Pagination\LengthAwarePaginator;
use Modules\Transfers\Models\Transfer;

class TransferService
{
    public function paginate(int $userId): LengthAwarePaginator
    {
        return Transfer::where('user_id', $userId)
            ->with(['fromWallet:id,name', 'toWallet:id,name'])
            ->orderByDesc('transfer_date')
            ->orderByDesc('id')
            ->paginate(15);
    }

    public function create(int $userId, array $data): Transfer
    {
        return $this->withRelations(Transfer::create([...$data, 'user_id' => $userId]));
    }

    public function update(int $userId, int $id, array $data): Transfer
    {
        $transfer = $this->find($userId, $id);
        $transfer->update($data);

        return $this->withRelations($transfer);
    }

    public function delete(int $userId, int $id): void
    {
        $this->find($userId, $id)->delete();
    }

    private function find(int $userId, int $id): Transfer
    {
        return Transfer::where('user_id', $userId)->findOrFail($id);
    }

    private function withRelations(Transfer $transfer): Transfer
    {
        return $transfer->load(['fromWallet:id,name', 'toWallet:id,name']);
    }
}