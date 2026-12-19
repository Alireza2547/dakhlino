<?php

namespace Modules\Dashboard\Services;

use Illuminate\Support\Facades\DB;
use Modules\Transactions\Models\Transaction;
use Modules\Wallets\Models\Wallet;
use Morilog\Jalali\Jalalian;

class DashboardService
{
    public function summary(int $userId): array
    {
        $nets = Transaction::where('user_id', $userId)
            ->selectRaw("wallet_id, SUM(CASE WHEN type = 'income' THEN amount ELSE -amount END) AS net")
            ->groupBy('wallet_id')
            ->pluck('net', 'wallet_id');

        $received = DB::table('transfers')->where('user_id', $userId)->groupBy('to_wallet_id')->selectRaw('to_wallet_id, SUM(amount) AS total')->pluck('total', 'to_wallet_id');
        $sent = DB::table('transfers')->where('user_id', $userId)->groupBy('from_wallet_id')->selectRaw('from_wallet_id, SUM(amount) AS total')->pluck('total', 'from_wallet_id');

        $wallets = Wallet::where('user_id', $userId)
            ->where('is_active', true)
            ->orderBy('id')
            ->get()
            ->map(fn ($wallet) => [
                'id' => $wallet->id,
                'name' => $wallet->name,
                'type' => $wallet->type,
                'balance' => (int) $wallet->initial_balance + (int) ($nets[$wallet->id] ?? 0) + (int) ($received[$wallet->id] ?? 0) - (int) ($sent[$wallet->id] ?? 0),
            ]);

        $jalali = Jalalian::now();

        $month = Transaction::where('user_id', $userId)
            ->whereBetween('transaction_date', [$jalali->getFirstDayOfMonth()->toCarbon()->toDateString(), $jalali->getEndDayOfMonth()->toCarbon()->toDateString()])
            ->selectRaw("COALESCE(SUM(CASE WHEN type = 'income' THEN amount END), 0) AS income, COALESCE(SUM(CASE WHEN type = 'expense' THEN amount END), 0) AS expense")
            ->first();

        $recent = Transaction::where('user_id', $userId)
            ->with(['category:id,name', 'wallet:id,name'])
            ->orderByDesc('transaction_date')
            ->orderByDesc('id')
            ->limit(5)
            ->get()
            ->map(fn ($item) => [
                'id' => $item->id,
                'type' => $item->type,
                'amount' => $item->amount,
                'description' => $item->description,
                'category' => $item->category->name,
                'wallet' => $item->wallet->name,
                'date' => $item->transaction_date->toDateString(),
            ]);

        return [
            'total_balance' => (int) $wallets->sum('balance'),
            'month_income' => (int) $month->income,
            'month_expense' => (int) $month->expense,
            'wallets' => $wallets->values(),
            'recent_transactions' => $recent->values(),
        ];
    }
}