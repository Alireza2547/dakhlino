<?php

namespace Modules\Transactions\Services;

use Illuminate\Pagination\LengthAwarePaginator;
use Modules\Transactions\Models\Transaction;

class TransactionService
{
    public function paginate(int $userId, array $filters): LengthAwarePaginator
    {
        return Transaction::where('user_id', $userId)
            ->with(['wallet:id,name', 'category:id,name'])
            ->when($filters['type'] ?? null, fn ($query, $value) => $query->where('type', $value))
            ->when($filters['wallet_id'] ?? null, fn ($query, $value) => $query->where('wallet_id', $value))
            ->when($filters['category_id'] ?? null, fn ($query, $value) => $query->where('category_id', $value))
            ->when($filters['from'] ?? null, fn ($query, $value) => $query->where('transaction_date', '>=', $value))
            ->when($filters['to'] ?? null, fn ($query, $value) => $query->where('transaction_date', '<=', $value))
            ->when($filters['search'] ?? null, fn ($query, $value) => $query->where('description', 'ilike', '%' . $value . '%'))
            ->orderByDesc('transaction_date')
            ->orderByDesc('id')
            ->paginate(15);
    }

    public function create(int $userId, array $data): Transaction
    {
        return $this->withRelations(Transaction::create([...$data, 'user_id' => $userId]));
    }

    public function update(int $userId, int $id, array $data): Transaction
    {
        $transaction = $this->find($userId, $id);
        $transaction->update($data);

        return $this->withRelations($transaction);
    }

    public function delete(int $userId, int $id): void
    {
        $this->find($userId, $id)->delete();
    }

    private function find(int $userId, int $id): Transaction
    {
        return Transaction::where('user_id', $userId)->findOrFail($id);
    }

    private function withRelations(Transaction $transaction): Transaction
    {
        return $transaction->load(['wallet:id,name', 'category:id,name']);
    }
}
