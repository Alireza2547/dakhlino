<?php

namespace Modules\Reports\Services;

use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Morilog\Jalali\Jalalian;

class ReportService
{
    public function summary(int $userId, string $from, string $to, ?int $walletId): array
    {
        if (Carbon::parse($from)->diffInDays(Carbon::parse($to)) > 1830) {
            throw ValidationException::withMessages(['to' => 'بازه‌ی گزارش نباید بیشتر از ۵ سال باشد.']);
        }

        $base = DB::table('transactions')
            ->where('transactions.user_id', $userId)
            ->whereBetween('transactions.transaction_date', [$from, $to])
            ->when($walletId, fn ($query) => $query->where('transactions.wallet_id', $walletId));

        $categories = (clone $base)
            ->join('categories', 'categories.id', '=', 'transactions.category_id')
            ->groupBy('categories.id', 'categories.name', 'transactions.type')
            ->selectRaw('categories.id, categories.name, transactions.type, SUM(transactions.amount) AS total, COUNT(*) AS transactions_count')
            ->orderByDesc('total')
            ->get()
            ->map(fn ($row) => ['id' => $row->id, 'type' => $row->type, 'name' => $row->name, 'total' => (int) $row->total, 'count' => (int) $row->transactions_count]);

        $income = $categories->where('type', 'income');
        $expense = $categories->where('type', 'expense');

        return [
            'totals' => [
                'income' => (int) $income->sum('total'),
                'expense' => (int) $expense->sum('total'),
                'net' => (int) ($income->sum('total') - $expense->sum('total')),
                'count' => (int) $categories->sum('count'),
            ],
            'income_categories' => $income->values(),
            'expense_categories' => $expense->values(),
            'months' => $this->months($base, $from, $to),
        ];
    }

    private function months($base, string $from, string $to): array
    {
        $months = $this->emptyMonths($from, $to);

        $daily = (clone $base)
            ->groupBy('transactions.transaction_date', 'transactions.type')
            ->selectRaw('transactions.transaction_date AS tx_date, transactions.type, SUM(transactions.amount) AS total')
            ->get();

        foreach ($daily as $row) {
            $jalali = Jalalian::fromCarbon(Carbon::parse($row->tx_date));
            $months[$this->key($jalali->getYear(), $jalali->getMonth())][$row->type] += (int) $row->total;
        }

        return array_values($months);
    }

    private function emptyMonths(string $from, string $to): array
    {
        $start = Jalalian::fromCarbon(Carbon::parse($from));
        $end = Jalalian::fromCarbon(Carbon::parse($to));
        $year = $start->getYear();
        $month = $start->getMonth();
        $months = [];

        while ($year < $end->getYear() || ($year === $end->getYear() && $month <= $end->getMonth())) {
            $months[$this->key($year, $month)] = ['year' => $year, 'month' => $month, 'income' => 0, 'expense' => 0];

            if (++$month > 12) {
                $month = 1;
                $year++;
            }
        }

        return $months;
    }

    private function key(int $year, int $month): string
    {
        return sprintf('%04d-%02d', $year, $month);
    }
}
