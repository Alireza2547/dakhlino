<?php

namespace Modules\Debts\Services;

use Carbon\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Modules\Categories\Models\Category;
use Modules\Debts\Models\Debt;
use Modules\Transactions\Models\Transaction;
use Morilog\Jalali\Jalalian;

class DebtService
{
    private const TIMEZONE = 'Asia/Tehran';

    private const PAYABLE_CATEGORY = 'پرداخت بدهی و قسط';

    private const RECEIVABLE_CATEGORY = 'دریافت طلب';

    private const RELATIONS = ['installments', 'payments.wallet'];

    public function list(int $userId, ?string $kind): array
    {
        $all = Debt::where('user_id', $userId)
            ->with(self::RELATIONS)
            ->orderByDesc('id')
            ->get()
            ->map(fn (Debt $debt) => $this->present($debt));

        return [
            'data' => $all->when($kind, fn (Collection $items, string $value) => $items->where('kind', $value))->values(),
            'summary' => [
                'payable_remaining' => (int) $all->where('kind', 'payable')->sum('remaining'),
                'receivable_remaining' => (int) $all->where('kind', 'receivable')->sum('remaining'),
                'overdue_count' => $all->where('status', 'overdue')->count(),
            ],
        ];
    }

    public function create(int $userId, array $data): array
    {
        return DB::transaction(function () use ($userId, $data) {
            $count = (int) ($data['installment_count'] ?? 0);
            $schedule = $count >= 2 ? $this->schedule((int) $data['total_amount'], $count, $data['first_due_date']) : [];

            $debt = Debt::create([
                'user_id' => $userId,
                'kind' => $data['kind'],
                'title' => $data['title'],
                'party' => $data['party'],
                'total_amount' => $data['total_amount'],
                'start_date' => $data['start_date'],
                'due_date' => $schedule ? end($schedule)['due_date'] : ($data['due_date'] ?? null),
                'description' => $data['description'] ?? null,
            ]);

            $debt->installments()->createMany($schedule);

            if (! empty($data['initial_paid'])) {
                $debt->payments()->create([
                    'amount' => $data['initial_paid'],
                    'paid_at' => $data['start_date'],
                    'note' => 'پرداخت‌شده پیش از ثبت',
                ]);
            }

            return $this->present($debt->fresh(self::RELATIONS));
        });
    }

    public function update(int $userId, int $id, array $data): array
    {
        $debt = $this->find($userId, $id);

        if ($debt->installments()->exists()) {
            unset($data['due_date']);
        }

        $debt->update($data);

        return $this->present($debt->fresh(self::RELATIONS));
    }

    public function delete(int $userId, int $id): void
    {
        $debt = $this->find($userId, $id);
        $transactionIds = $debt->payments()->whereNotNull('transaction_id')->pluck('transaction_id')->all();

        DB::transaction(function () use ($debt, $transactionIds) {
            Transaction::whereIn('id', $transactionIds)->delete();
            $debt->delete();
        });
    }

    public function addPayment(int $userId, int $id, array $data): array
    {
        $this->find($userId, $id);

        return DB::transaction(function () use ($userId, $id, $data) {
            $debt = Debt::where('id', $id)->lockForUpdate()->firstOrFail();
            $remaining = $debt->total_amount - (int) $debt->payments()->sum('amount');

            if ((int) $data['amount'] > $remaining) {
                throw ValidationException::withMessages([
                    'amount' => [$debt->kind === 'payable' ? 'مبلغ پرداخت از مانده بدهی بیشتر است.' : 'مبلغ دریافت از مانده طلب بیشتر است.'],
                ]);
            }

            $transactionId = ! empty($data['wallet_id'])
                ? $this->recordTransaction($userId, $debt, $data)->id
                : null;

            $debt->payments()->create([
                'wallet_id' => $data['wallet_id'] ?? null,
                'transaction_id' => $transactionId,
                'amount' => $data['amount'],
                'paid_at' => $data['paid_at'],
                'note' => $data['note'] ?? null,
            ]);

            return $this->present($debt->fresh(self::RELATIONS));
        });
    }

    public function deletePayment(int $userId, int $id, int $paymentId): array
    {
        $debt = $this->find($userId, $id);
        $payment = $debt->payments()->findOrFail($paymentId);

        DB::transaction(function () use ($payment) {
            $payment->delete();

            if ($payment->transaction_id) {
                Transaction::whereKey($payment->transaction_id)->delete();
            }
        });

        return $this->present($debt->fresh(self::RELATIONS));
    }

    private function find(int $userId, int $id): Debt
    {
        return Debt::where('user_id', $userId)->findOrFail($id);
    }

    private function recordTransaction(int $userId, Debt $debt, array $data): Transaction
    {
        $isPayable = $debt->kind === 'payable';
        $type = $isPayable ? 'expense' : 'income';

        $category = Category::firstOrCreate([
            'user_id' => $userId,
            'name' => $isPayable ? self::PAYABLE_CATEGORY : self::RECEIVABLE_CATEGORY,
            'type' => $type,
        ]);

        return Transaction::create([
            'user_id' => $userId,
            'wallet_id' => $data['wallet_id'],
            'category_id' => $category->id,
            'type' => $type,
            'amount' => $data['amount'],
            'description' => ($isPayable ? 'پرداخت به ' : 'دریافت از ') . $debt->party . ' - ' . $debt->title,
            'transaction_date' => $data['paid_at'],
        ]);
    }

    private function schedule(int $total, int $count, string $firstDueDate): array
    {
        $base = Jalalian::fromCarbon(Carbon::parse($firstDueDate));
        $each = intdiv($total, $count);
        $rows = [];

        for ($i = 0; $i < $count; $i++) {
            $rows[] = [
                'number' => $i + 1,
                'amount' => $i === $count - 1 ? $total - $each * ($count - 1) : $each,
                'due_date' => $this->addJalaliMonths($base, $i)->toDateString(),
            ];
        }

        return $rows;
    }

    private function addJalaliMonths(Jalalian $date, int $months): Carbon
    {
        $index = $date->getYear() * 12 + ($date->getMonth() - 1) + $months;
        $year = intdiv($index, 12);
        $month = $index % 12 + 1;
        $lastDay = (new Jalalian($year, $month, 1))->getEndDayOfMonth()->getDay();

        return (new Jalalian($year, $month, min($date->getDay(), $lastDay)))->toCarbon();
    }

    private function present(Debt $debt): array
    {
        $paid = (int) $debt->payments->sum('amount');
        $remaining = max($debt->total_amount - $paid, 0);
        $today = Carbon::today(self::TIMEZONE)->toDateString();
        $cumulative = 0;
        $installments = [];
        $next = null;

        foreach ($debt->installments as $installment) {
            $covered = (int) min(max($paid - $cumulative, 0), $installment->amount);
            $cumulative += $installment->amount;
            $dueDate = $installment->due_date->toDateString();

            $state = match (true) {
                $covered >= $installment->amount => 'paid',
                $dueDate < $today => 'overdue',
                $covered > 0 => 'partial',
                default => 'pending',
            };

            $installments[] = [
                'id' => $installment->id,
                'number' => $installment->number,
                'amount' => $installment->amount,
                'paid_amount' => $covered,
                'due_date' => $dueDate,
                'status' => $state,
            ];

            if ($next === null && $covered < $installment->amount) {
                $next = ['date' => $dueDate, 'amount' => $installment->amount - $covered];
            }
        }

        if ($debt->installments->isEmpty() && $remaining > 0 && $debt->due_date) {
            $next = ['date' => $debt->due_date->toDateString(), 'amount' => $remaining];
        }

        $status = match (true) {
            $remaining === 0 => 'settled',
            $next !== null && $next['date'] < $today => 'overdue',
            default => 'active',
        };

        return [
            'id' => $debt->id,
            'kind' => $debt->kind,
            'title' => $debt->title,
            'party' => $debt->party,
            'total_amount' => $debt->total_amount,
            'paid_amount' => $paid,
            'remaining' => $remaining,
            'status' => $status,
            'start_date' => $debt->start_date->toDateString(),
            'due_date' => $debt->due_date?->toDateString(),
            'description' => $debt->description,
            'next_due' => $remaining > 0 ? $next : null,
            'installments' => $installments,
            'payments' => $debt->payments->map(fn ($payment) => [
                'id' => $payment->id,
                'amount' => $payment->amount,
                'paid_at' => $payment->paid_at->toDateString(),
                'note' => $payment->note,
                'wallet' => $payment->wallet?->name,
            ])->values()->all(),
        ];
    }
}
