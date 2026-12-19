<?php

namespace Modules\Wallets\Services;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Modules\Wallets\Models\Wallet;

class WalletService
{
    public function list(int $userId): Collection
    {
        return $this->query($userId)->latest()->get()->each(fn (Wallet $wallet) => $this->appendBalance($wallet));
    }

    public function find(int $userId, int $id): Wallet
    {
        return $this->appendBalance($this->query($userId)->findOrFail($id));
    }

    public function create(int $userId, array $data): Wallet
    {
        $wallet = Wallet::create([...$data, 'user_id' => $userId]);

        return $this->find($userId, $wallet->id);
    }

    public function update(int $userId, int $id, array $data): Wallet
    {
        Wallet::where('user_id', $userId)->findOrFail($id)->update($data);

        return $this->find($userId, $id);
    }

    public function delete(int $userId, int $id): void
    {
        $wallet = Wallet::where('user_id', $userId)->findOrFail($id);

        $used = DB::table('transactions')->where('wallet_id', $id)->exists()
            || DB::table('transfers')->where('from_wallet_id', $id)->orWhere('to_wallet_id', $id)->exists();

        if ($used) {
            throw ValidationException::withMessages(['wallet' => 'این کیف پول تراکنش یا انتقال دارد و حذف نمی‌شود. اگر دیگر از آن استفاده نمی‌کنید، آن را غیرفعال کنید.']);
        }

        $wallet->delete();
    }

    private function query(int $userId): Builder
    {
        return Wallet::query()
            ->where('wallets.user_id', $userId)
            ->select('wallets.*')
            ->selectRaw("(SELECT COALESCE(SUM(CASE WHEN t.type = 'income' THEN t.amount ELSE -t.amount END), 0) FROM transactions t WHERE t.wallet_id = wallets.id) AS net")
            ->selectRaw('(SELECT COALESCE(SUM(amount), 0) FROM transfers WHERE to_wallet_id = wallets.id) AS transfers_in')
            ->selectRaw('(SELECT COALESCE(SUM(amount), 0) FROM transfers WHERE from_wallet_id = wallets.id) AS transfers_out')
            ->selectRaw('(SELECT count(*) FROM transactions WHERE wallet_id = wallets.id) + (SELECT count(*) FROM transfers WHERE from_wallet_id = wallets.id OR to_wallet_id = wallets.id) AS transactions_count');
    }

    private function appendBalance(Wallet $wallet): Wallet
    {
        $wallet->setAttribute('balance', (int) $wallet->initial_balance + (int) $wallet->net + (int) $wallet->transfers_in - (int) $wallet->transfers_out);
        $wallet->setAttribute('transactions_count', (int) $wallet->transactions_count);

        return $wallet->makeHidden(['net', 'transfers_in', 'transfers_out']);
    }
}