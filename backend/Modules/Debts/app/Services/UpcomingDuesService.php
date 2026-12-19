<?php

namespace Modules\Debts\Services;

use Carbon\Carbon;

class UpcomingDuesService
{
    private const TIMEZONE = 'Asia/Tehran';

    public function __construct(private DebtService $debts) {}

    public function get(int $userId, int $days): array
    {
        $today = Carbon::today(self::TIMEZONE);
        $limit = $today->copy()->addDays($days)->toDateString();
        $rows = [];

        foreach ($this->debts->list($userId, null)['data'] as $debt) {
            if ($debt['remaining'] <= 0) {
                continue;
            }

            foreach ($this->dues($debt) as $due) {
                if ($due['date'] > $limit) {
                    continue;
                }

                $rows[] = [
                    'debt_id' => $debt['id'],
                    'kind' => $debt['kind'],
                    'title' => $debt['title'],
                    'party' => $debt['party'],
                    'date' => $due['date'],
                    'amount' => $due['amount'],
                    'installment' => $due['installment'],
                    'installments_total' => count($debt['installments']),
                    'days_left' => (int) $today->diffInDays(Carbon::parse($due['date'], self::TIMEZONE)->startOfDay(), false),
                ];
            }
        }

        usort($rows, fn (array $a, array $b) => [$a['date'], $a['debt_id']] <=> [$b['date'], $b['debt_id']]);

        $collection = collect($rows);

        return [
            'days' => $days,
            'data' => $rows,
            'summary' => [
                'payable_total' => (int) $collection->where('kind', 'payable')->sum('amount'),
                'receivable_total' => (int) $collection->where('kind', 'receivable')->sum('amount'),
                'overdue_count' => $collection->where('days_left', '<', 0)->count(),
            ],
        ];
    }

    private function dues(array $debt): array
    {
        if ($debt['installments']) {
            return collect($debt['installments'])
                ->filter(fn (array $installment) => $installment['status'] !== 'paid')
                ->map(fn (array $installment) => [
                    'date' => $installment['due_date'],
                    'amount' => $installment['amount'] - $installment['paid_amount'],
                    'installment' => $installment['number'],
                ])
                ->values()
                ->all();
        }

        return $debt['next_due']
            ? [['date' => $debt['next_due']['date'], 'amount' => $debt['next_due']['amount'], 'installment' => null]]
            : [];
    }
}
