param(
    [string]$Root = (Get-Location).Path,
    [switch]$Force,
    [switch]$Migrate
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)

$backend = Join-Path $Root 'backend'
$frontend = Join-Path $Root 'frontend'

if (-not (Test-Path $backend) -or -not (Test-Path $frontend)) {
    throw 'Run this script from the project root (the folder containing backend and frontend) or pass -Root.'
}

function Write-ProjectFile([string]$RelativePath, [string]$Content) {
    $path = Join-Path $Root $RelativePath
    $dir = Split-Path $path -Parent
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    if ((Test-Path $path) -and -not $Force) {
        Write-Host "SKIP    $RelativePath" -ForegroundColor Yellow
        return
    }
    $text = $Content.Replace("`r`n", "`n").TrimEnd() + "`n"
    [System.IO.File]::WriteAllText($path, $text, $utf8)
    Write-Host "CREATE  $RelativePath" -ForegroundColor Green
}

Write-ProjectFile 'backend\Modules\Debts\module.json' @'
{
    "name": "Debts",
    "alias": "debts",
    "description": "",
    "keywords": [],
    "priority": 0,
    "providers": [
        "Modules\\Debts\\Providers\\DebtsServiceProvider"
    ],
    "files": []
}
'@

Write-ProjectFile 'backend\Modules\Debts\composer.json' @'
{
    "name": "nwidart/debts",
    "description": "",
    "authors": [
        {
            "name": "Nicolas Widart",
            "email": "n.widart@gmail.com"
        }
    ],
    "extra": {
        "laravel": {
            "providers": [],
            "aliases": {

            }
        }
    },
    "autoload": {
        "psr-4": {
            "Modules\\Debts\\": "app/",
            "Modules\\Debts\\Database\\Factories\\": "database/factories/",
            "Modules\\Debts\\Database\\Seeders\\": "database/seeders/"
        }
    },
    "autoload-dev": {
        "psr-4": {
            "Modules\\Debts\\Tests\\": "tests/"
        }
    }
}
'@

Write-ProjectFile 'backend\Modules\Debts\config\config.php' @'
<?php

return [
    'name' => 'Debts',
];
'@

Write-ProjectFile 'backend\Modules\Debts\app\Providers\DebtsServiceProvider.php' @'
<?php

namespace Modules\Debts\Providers;

use Nwidart\Modules\Support\ModuleServiceProvider;

class DebtsServiceProvider extends ModuleServiceProvider
{
    protected string $name = 'Debts';

    protected string $nameLower = 'debts';

    protected array $providers = [
        RouteServiceProvider::class,
    ];
}
'@

Write-ProjectFile 'backend\Modules\Debts\app\Providers\RouteServiceProvider.php' @'
<?php

namespace Modules\Debts\Providers;

use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

class RouteServiceProvider extends ServiceProvider
{
    protected string $name = 'Debts';

    public function boot(): void
    {
        if (! $this->app->routesAreCached()) {
            $this->app->booted(fn () => $this->map());
        }
    }

    public function map(): void
    {
        Route::middleware('api')->prefix('api')->name('api.')->group(module_path($this->name, '/routes/api.php'));
    }
}
'@

Write-ProjectFile 'backend\Modules\Debts\routes\api.php' @'
<?php

use Illuminate\Support\Facades\Route;
use Modules\Debts\Http\Controllers\DebtsController;

Route::middleware('auth:sanctum')
    ->prefix('debts')
    ->group(function () {
        Route::get('/', [DebtsController::class, 'index']);
        Route::post('/', [DebtsController::class, 'store']);
        Route::put('/{id}', [DebtsController::class, 'update']);
        Route::delete('/{id}', [DebtsController::class, 'destroy']);
        Route::post('/{id}/payments', [DebtsController::class, 'storePayment']);
        Route::delete('/{id}/payments/{paymentId}', [DebtsController::class, 'destroyPayment']);
    });
'@

Write-ProjectFile 'backend\Modules\Debts\database\migrations\2026_12_19_120000_create_debts_tables.php' @'
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('debts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('kind', 12);
            $table->string('title', 150);
            $table->string('party', 100);
            $table->unsignedBigInteger('total_amount');
            $table->date('start_date');
            $table->date('due_date')->nullable();
            $table->text('description')->nullable();
            $table->timestamps();
            $table->index(['user_id', 'kind']);
        });

        Schema::create('debt_installments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('debt_id')->constrained()->cascadeOnDelete();
            $table->unsignedSmallInteger('number');
            $table->unsignedBigInteger('amount');
            $table->date('due_date');
            $table->timestamps();
            $table->index(['debt_id', 'number']);
        });

        Schema::create('debt_payments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('debt_id')->constrained()->cascadeOnDelete();
            $table->foreignId('wallet_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('transaction_id')->nullable()->constrained()->nullOnDelete();
            $table->unsignedBigInteger('amount');
            $table->date('paid_at');
            $table->string('note', 255)->nullable();
            $table->timestamps();
            $table->index(['debt_id', 'paid_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('debt_payments');
        Schema::dropIfExists('debt_installments');
        Schema::dropIfExists('debts');
    }
};
'@

Write-ProjectFile 'backend\Modules\Debts\app\Models\Debt.php' @'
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
'@

Write-ProjectFile 'backend\Modules\Debts\app\Models\DebtInstallment.php' @'
<?php

namespace Modules\Debts\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DebtInstallment extends Model
{
    protected $fillable = ['debt_id', 'number', 'amount', 'due_date'];

    protected $casts = [
        'number' => 'integer',
        'amount' => 'integer',
        'due_date' => 'date',
    ];

    public function debt(): BelongsTo
    {
        return $this->belongsTo(Debt::class);
    }
}
'@

Write-ProjectFile 'backend\Modules\Debts\app\Models\DebtPayment.php' @'
<?php

namespace Modules\Debts\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Modules\Wallets\Models\Wallet;

class DebtPayment extends Model
{
    protected $fillable = ['debt_id', 'wallet_id', 'transaction_id', 'amount', 'paid_at', 'note'];

    protected $casts = [
        'amount' => 'integer',
        'paid_at' => 'date',
    ];

    public function debt(): BelongsTo
    {
        return $this->belongsTo(Debt::class);
    }

    public function wallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class);
    }
}
'@

Write-ProjectFile 'backend\Modules\Debts\app\Http\Requests\StoreDebtRequest.php' @'
<?php

namespace Modules\Debts\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreDebtRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'kind' => ['required', Rule::in(['payable', 'receivable'])],
            'title' => ['required', 'string', 'max:150'],
            'party' => ['required', 'string', 'max:100'],
            'total_amount' => ['required', 'integer', 'min:1', 'max:999999999999'],
            'initial_paid' => ['nullable', 'integer', 'min:0', 'lt:total_amount'],
            'start_date' => ['required', 'date'],
            'due_date' => ['nullable', 'date', 'after_or_equal:start_date'],
            'installment_count' => ['nullable', 'integer', 'min:2', 'max:120', 'lte:total_amount'],
            'first_due_date' => ['required_with:installment_count', 'nullable', 'date', 'after_or_equal:start_date'],
            'description' => ['nullable', 'string', 'max:1000'],
        ];
    }

    public function messages(): array
    {
        return [
            'kind.required' => 'نوع را انتخاب کنید.',
            'title.required' => 'عنوان را وارد کنید.',
            'party.required' => 'نام طرف حساب را وارد کنید.',
            'total_amount.required' => 'مبلغ کل را وارد کنید.',
            'total_amount.min' => 'مبلغ باید بیشتر از صفر باشد.',
            'initial_paid.lt' => 'مبلغ پرداخت‌شده باید کمتر از مبلغ کل باشد.',
            'start_date.required' => 'تاریخ شروع را وارد کنید.',
            'due_date.after_or_equal' => 'سررسید نمی‌تواند قبل از تاریخ شروع باشد.',
            'installment_count.min' => 'تعداد اقساط حداقل ۲ است.',
            'installment_count.max' => 'تعداد اقساط حداکثر ۱۲۰ است.',
            'installment_count.lte' => 'تعداد اقساط نمی‌تواند از مبلغ کل بیشتر باشد.',
            'first_due_date.required_with' => 'تاریخ اولین قسط را وارد کنید.',
            'first_due_date.after_or_equal' => 'تاریخ اولین قسط نمی‌تواند قبل از تاریخ شروع باشد.',
        ];
    }
}
'@

Write-ProjectFile 'backend\Modules\Debts\app\Http\Requests\UpdateDebtRequest.php' @'
<?php

namespace Modules\Debts\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UpdateDebtRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'title' => ['required', 'string', 'max:150'],
            'party' => ['required', 'string', 'max:100'],
            'due_date' => ['nullable', 'date'],
            'description' => ['nullable', 'string', 'max:1000'],
        ];
    }

    public function messages(): array
    {
        return [
            'title.required' => 'عنوان را وارد کنید.',
            'party.required' => 'نام طرف حساب را وارد کنید.',
        ];
    }
}
'@

Write-ProjectFile 'backend\Modules\Debts\app\Http\Requests\StorePaymentRequest.php' @'
<?php

namespace Modules\Debts\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StorePaymentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $userId = $this->user()->id;

        return [
            'amount' => ['required', 'integer', 'min:1', 'max:999999999999'],
            'paid_at' => ['required', 'date'],
            'wallet_id' => ['nullable', 'integer', Rule::exists('wallets', 'id')->where('user_id', $userId)->where('is_active', true)],
            'note' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function messages(): array
    {
        return [
            'amount.required' => 'مبلغ را وارد کنید.',
            'amount.min' => 'مبلغ باید بیشتر از صفر باشد.',
            'paid_at.required' => 'تاریخ را وارد کنید.',
            'wallet_id.exists' => 'کیف پول انتخاب‌شده معتبر نیست.',
        ];
    }
}
'@

Write-ProjectFile 'backend\Modules\Debts\app\Services\DebtService.php' @'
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
'@

Write-ProjectFile 'backend\Modules\Debts\app\Http\Controllers\DebtsController.php' @'
<?php

namespace Modules\Debts\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Modules\Debts\Http\Requests\StoreDebtRequest;
use Modules\Debts\Http\Requests\StorePaymentRequest;
use Modules\Debts\Http\Requests\UpdateDebtRequest;
use Modules\Debts\Services\DebtService;

class DebtsController extends Controller
{
    public function __construct(private DebtService $service) {}

    public function index(Request $request): JsonResponse
    {
        $kind = in_array($request->query('kind'), ['payable', 'receivable'], true) ? $request->query('kind') : null;

        return response()->json($this->service->list($request->user()->id, $kind));
    }

    public function store(StoreDebtRequest $request): JsonResponse
    {
        return response()->json([
            'message' => 'مورد با موفقیت ثبت شد.',
            'data' => $this->service->create($request->user()->id, $request->validated()),
        ], 201);
    }

    public function update(UpdateDebtRequest $request, int $id): JsonResponse
    {
        return response()->json([
            'message' => 'مورد با موفقیت ویرایش شد.',
            'data' => $this->service->update($request->user()->id, $id, $request->validated()),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $this->service->delete($request->user()->id, $id);

        return response()->json(['message' => 'مورد حذف شد.']);
    }

    public function storePayment(StorePaymentRequest $request, int $id): JsonResponse
    {
        return response()->json([
            'message' => 'پرداخت ثبت شد.',
            'data' => $this->service->addPayment($request->user()->id, $id, $request->validated()),
        ], 201);
    }

    public function destroyPayment(Request $request, int $id, int $paymentId): JsonResponse
    {
        return response()->json([
            'message' => 'پرداخت حذف شد.',
            'data' => $this->service->deletePayment($request->user()->id, $id, $paymentId),
        ]);
    }
}
'@

$statusPath = Join-Path $backend 'modules_statuses.json'
if (Test-Path $statusPath) {
    $raw = [System.IO.File]::ReadAllText($statusPath)
    if ($raw -notmatch '"Debts"') {
        $updated = [regex]::Replace($raw, '\s*\}\s*$', ",`n    `"Debts`": true`n}")
        [System.IO.File]::WriteAllText($statusPath, $updated, $utf8)
        Write-Host 'UPDATE  backend\modules_statuses.json' -ForegroundColor Green
    } else {
        Write-Host 'SKIP    backend\modules_statuses.json (already enabled)' -ForegroundColor Yellow
    }
} else {
    Write-Host 'WARN    backend\modules_statuses.json not found - run: php artisan module:enable Debts' -ForegroundColor Yellow
}

Write-ProjectFile 'frontend\src\modules\debts\routes.ts' @'
import type { RouteRecordRaw } from 'vue-router'

const debtRoutes: RouteRecordRaw[] = [
  { path: 'debts', name: 'debts', component: () => import('./pages/DebtsPage.vue') },
]

export default debtRoutes
'@

Write-ProjectFile 'frontend\src\modules\debts\services\debtService.ts' @'
import api from '@/services/api'

export type DebtKind = 'payable' | 'receivable'
export type DebtStatus = 'active' | 'overdue' | 'settled'
export type InstallmentStatus = 'paid' | 'partial' | 'overdue' | 'pending'

export interface DebtInstallment {
  id: number
  number: number
  amount: number
  paid_amount: number
  due_date: string
  status: InstallmentStatus
}

export interface DebtPaymentItem {
  id: number
  amount: number
  paid_at: string
  note: string | null
  wallet: string | null
}

export interface DebtItem {
  id: number
  kind: DebtKind
  title: string
  party: string
  total_amount: number
  paid_amount: number
  remaining: number
  status: DebtStatus
  start_date: string
  due_date: string | null
  description: string | null
  next_due: { date: string; amount: number } | null
  installments: DebtInstallment[]
  payments: DebtPaymentItem[]
}

export interface DebtSummary {
  payable_remaining: number
  receivable_remaining: number
  overdue_count: number
}

export interface DebtPayload {
  kind?: DebtKind
  title: string
  party: string
  total_amount?: number
  initial_paid?: number
  start_date?: string
  due_date?: string | null
  installment_count?: number
  first_due_date?: string
  description: string | null
}

export interface PaymentPayload {
  amount: number
  paid_at: string
  wallet_id: number | null
  note: string | null
}

export default {
  getAll: (kind?: DebtKind) => api.get('debts', { params: { kind } }),
  create: (payload: DebtPayload) => api.post('debts', payload),
  update: (id: number, payload: DebtPayload) => api.put(`debts/${id}`, payload),
  delete: (id: number) => api.delete(`debts/${id}`),
  addPayment: (id: number, payload: PaymentPayload) => api.post(`debts/${id}/payments`, payload),
  deletePayment: (id: number, paymentId: number) => api.delete(`debts/${id}/payments/${paymentId}`),
}
'@

Write-ProjectFile 'frontend\src\modules\debts\pages\DebtsPage.vue' @'
<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import {
  Plus,
  Pencil,
  Trash2,
  X,
  RefreshCw,
  Inbox,
  ArrowUpRight,
  ArrowDownLeft,
  HandCoins,
} from 'lucide-vue-next'
import debtService, {
  type DebtItem,
  type DebtKind,
  type DebtPayload,
  type DebtStatus,
  type DebtSummary,
  type InstallmentStatus,
} from '../services/debtService'
import walletService from '@/modules/wallets/services/walletService'
import MoneyInput from '@/components/MoneyInput.vue'
import JalaliDatePicker from '@/components/JalaliDatePicker.vue'
import { formatDate, formatMoney, formatNumber } from '@/utils/format'
import { getErrorMessage } from '@/utils/error'

type DebtMode = 'open' | 'single' | 'installment'

interface WalletOption {
  id: number
  name: string
  is_active: boolean
}

interface FormState {
  kind: DebtKind
  title: string
  party: string
  total_amount: number | ''
  initial_paid: number | ''
  start_date: string
  mode: DebtMode
  due_date: string
  installment_count: number | ''
  first_due_date: string
  description: string
}

interface PayFormState {
  amount: number | ''
  paid_at: string
  wallet_id: number | ''
  note: string
}

const kindLabels: Record<DebtKind, string> = { payable: 'بدهی من', receivable: 'طلب من' }
const partyLabels: Record<DebtKind, string> = {
  payable: 'طلبکار (به چه کسی بدهکارم)',
  receivable: 'بدهکار (چه کسی به من بدهکار است)',
}
const statusLabels: Record<DebtStatus, string> = {
  active: 'جاری',
  overdue: 'سررسید گذشته',
  settled: 'تسویه‌شده',
}
const statusClasses: Record<DebtStatus, string> = {
  active: 'badge badge-secondary',
  overdue: 'badge badge-danger',
  settled: 'badge badge-success',
}
const installmentLabels: Record<InstallmentStatus, string> = {
  paid: 'پرداخت‌شده',
  partial: 'بخشی پرداخت‌شده',
  overdue: 'معوق',
  pending: 'در انتظار',
}
const installmentClasses: Record<InstallmentStatus, string> = {
  paid: 'badge badge-success',
  partial: 'badge badge-secondary',
  overdue: 'badge badge-danger',
  pending: 'badge badge-secondary',
}

function isoDate(offsetDays = 0) {
  const date = new Date()
  date.setDate(date.getDate() + offsetDays)
  return date.toLocaleDateString('en-CA')
}

function blankForm(kind: DebtKind): FormState {
  return {
    kind,
    title: '',
    party: '',
    total_amount: '',
    initial_paid: '',
    start_date: isoDate(),
    mode: 'open',
    due_date: isoDate(30),
    installment_count: '',
    first_due_date: isoDate(30),
    description: '',
  }
}

const items = ref<DebtItem[]>([])
const summary = ref<DebtSummary>({ payable_remaining: 0, receivable_remaining: 0, overdue_count: 0 })
const wallets = ref<WalletOption[]>([])
const kindFilter = ref<'' | DebtKind>('')
const loading = ref(true)
const loadError = ref('')
const errorMessage = ref('')
const successMessage = ref('')

const showModal = ref(false)
const editingDebt = ref<DebtItem | null>(null)
const form = ref<FormState>(blankForm('payable'))
const saving = ref(false)
const modalError = ref('')

const detailId = ref<number | null>(null)
const payForm = ref<PayFormState>({ amount: '', paid_at: isoDate(), wallet_id: '', note: '' })
const paying = ref(false)
const payError = ref('')
const confirmPaymentId = ref<number | null>(null)

const deleteTarget = ref<DebtItem | null>(null)
const deleting = ref(false)

const activeWallets = computed(() => wallets.value.filter((wallet) => wallet.is_active))
const detail = computed(() => items.value.find((item) => item.id === detailId.value) ?? null)
const installmentPreview = computed(() => {
  const total = Number(form.value.total_amount)
  const count = Number(form.value.installment_count)
  return total > 0 && count >= 2 ? Math.floor(total / count) : 0
})

function notify(message: string) {
  successMessage.value = message
  setTimeout(() => (successMessage.value = ''), 4000)
}

function percent(debt: DebtItem) {
  return debt.total_amount ? Math.round((debt.paid_amount / debt.total_amount) * 100) : 0
}

async function load() {
  loading.value = true
  loadError.value = ''
  try {
    const { data } = await debtService.getAll(kindFilter.value || undefined)
    items.value = data.data
    summary.value = data.summary
  } catch (error: any) {
    loadError.value = getErrorMessage(error)
  } finally {
    loading.value = false
  }
}

async function loadWallets() {
  try {
    const response = await walletService.getAll()
    wallets.value = response.data.data ?? response.data
  } catch (error: any) {
    errorMessage.value = getErrorMessage(error)
  }
}

function openCreate(kind: DebtKind) {
  editingDebt.value = null
  modalError.value = ''
  form.value = blankForm(kind)
  showModal.value = true
}

function openEdit(debt: DebtItem) {
  editingDebt.value = debt
  modalError.value = ''
  form.value = {
    ...blankForm(debt.kind),
    title: debt.title,
    party: debt.party,
    due_date: debt.due_date ?? isoDate(30),
    description: debt.description ?? '',
  }
  showModal.value = true
}

function closeModal() {
  if (saving.value) return
  showModal.value = false
  editingDebt.value = null
}

async function saveDebt() {
  if (saving.value) return
  saving.value = true
  modalError.value = ''
  try {
    const base = {
      title: form.value.title.trim(),
      party: form.value.party.trim(),
      description: form.value.description.trim() || null,
    }
    if (editingDebt.value) {
      const payload: DebtPayload = { ...base }
      if (editingDebt.value.due_date && !editingDebt.value.installments.length) {
        payload.due_date = form.value.due_date
      }
      await debtService.update(editingDebt.value.id, payload)
      notify('مورد با موفقیت ویرایش شد.')
    } else {
      const payload: DebtPayload = {
        ...base,
        kind: form.value.kind,
        total_amount: Number(form.value.total_amount),
        start_date: form.value.start_date,
      }
      if (form.value.initial_paid) payload.initial_paid = Number(form.value.initial_paid)
      if (form.value.mode === 'single') payload.due_date = form.value.due_date
      if (form.value.mode === 'installment') {
        payload.installment_count = Number(form.value.installment_count)
        payload.first_due_date = form.value.first_due_date
      }
      await debtService.create(payload)
      notify('مورد با موفقیت ثبت شد.')
    }
    showModal.value = false
    editingDebt.value = null
    await load()
  } catch (error: any) {
    modalError.value = getErrorMessage(error)
  } finally {
    saving.value = false
  }
}

function resetPayForm(debt: DebtItem) {
  payForm.value = {
    amount: debt.next_due?.amount ?? debt.remaining,
    paid_at: isoDate(),
    wallet_id: '',
    note: '',
  }
  payError.value = ''
  confirmPaymentId.value = null
}

function openDetail(debt: DebtItem) {
  detailId.value = debt.id
  resetPayForm(debt)
}

function closeDetail() {
  if (paying.value) return
  detailId.value = null
}

async function submitPayment() {
  const debt = detail.value
  if (!debt || paying.value || payForm.value.amount === '') return
  paying.value = true
  payError.value = ''
  try {
    await debtService.addPayment(debt.id, {
      amount: Number(payForm.value.amount),
      paid_at: payForm.value.paid_at,
      wallet_id: payForm.value.wallet_id || null,
      note: payForm.value.note.trim() || null,
    })
    notify(debt.kind === 'payable' ? 'پرداخت ثبت شد.' : 'دریافت ثبت شد.')
    await load()
    const updated = items.value.find((item) => item.id === debt.id)
    if (updated) resetPayForm(updated)
  } catch (error: any) {
    payError.value = getErrorMessage(error)
  } finally {
    paying.value = false
  }
}

async function removePayment(paymentId: number) {
  const debt = detail.value
  if (!debt) return
  if (confirmPaymentId.value !== paymentId) {
    confirmPaymentId.value = paymentId
    return
  }
  payError.value = ''
  try {
    await debtService.deletePayment(debt.id, paymentId)
    notify('پرداخت حذف شد.')
    await load()
    const updated = items.value.find((item) => item.id === debt.id)
    if (updated) resetPayForm(updated)
  } catch (error: any) {
    payError.value = getErrorMessage(error)
  } finally {
    confirmPaymentId.value = null
  }
}

async function confirmDelete() {
  if (deleting.value || !deleteTarget.value) return
  deleting.value = true
  errorMessage.value = ''
  try {
    await debtService.delete(deleteTarget.value.id)
    if (detailId.value === deleteTarget.value.id) detailId.value = null
    notify('مورد با موفقیت حذف شد.')
    await load()
  } catch (error: any) {
    errorMessage.value = getErrorMessage(error)
  } finally {
    deleting.value = false
    deleteTarget.value = null
  }
}

watch(kindFilter, load)

onMounted(() => {
  load()
  loadWallets()
})
</script>

<template>
  <div class="page-header">
    <h1 class="page-title">بدهی، طلب و اقساط</h1>
    <p class="page-description">
      بدهی‌ها، طلب‌ها و اقساط خود را ثبت کنید و پرداخت‌ها را تا تسویه کامل پیگیری کنید.
    </p>
  </div>

  <div class="btn-row mb-4">
    <button class="btn btn-danger" @click="openCreate('payable')">
      <Plus :size="18" />ثبت بدهی
    </button>
    <button class="btn btn-success" @click="openCreate('receivable')">
      <Plus :size="18" />ثبت طلب
    </button>
  </div>

  <div v-if="errorMessage" class="alert alert-danger">{{ errorMessage }}</div>
  <div v-if="successMessage" class="alert alert-success">{{ successMessage }}</div>

  <div class="grid grid-3 mb-4">
    <div class="card card-primary">
      <div class="card-body">
        <div class="stat-label">مانده بدهی‌های من</div>
        <div class="stat-value">{{ formatMoney(summary.payable_remaining) }}</div>
      </div>
    </div>
    <div class="card">
      <div class="card-body">
        <div class="d-flex align-center gap-2">
          <div class="icon-box icon-box-sm icon-box-success"><HandCoins :size="20" /></div>
          <span class="stat-label">مانده طلب‌های من</span>
        </div>
        <div class="stat-value">{{ formatMoney(summary.receivable_remaining) }}</div>
      </div>
    </div>
    <div class="card">
      <div class="card-body">
        <div class="d-flex align-center gap-2">
          <div class="icon-box icon-box-sm icon-box-danger"><ArrowUpRight :size="20" /></div>
          <span class="stat-label">موارد سررسید گذشته</span>
        </div>
        <div class="stat-value">{{ formatNumber(summary.overdue_count) }}</div>
      </div>
    </div>
  </div>

  <div class="segmented">
    <button
      type="button"
      class="segmented-item"
      :class="{ 'is-active': kindFilter === '' }"
      @click="kindFilter = ''"
    >
      همه
    </button>
    <button
      type="button"
      class="segmented-item"
      :class="{ 'is-expense': kindFilter === 'payable' }"
      @click="kindFilter = 'payable'"
    >
      بدهی‌ها
    </button>
    <button
      type="button"
      class="segmented-item"
      :class="{ 'is-income': kindFilter === 'receivable' }"
      @click="kindFilter = 'receivable'"
    >
      طلب‌ها
    </button>
  </div>

  <div class="card">
    <div class="card-header">
      <h2 class="card-title">فهرست</h2>
    </div>
    <div class="card-body p-0">
      <div v-if="loading" class="card-body"><div class="skeleton skeleton-lg"></div></div>
      <div v-else-if="loadError" class="empty-state">
        <p>{{ loadError }}</p>
        <button class="btn btn-primary" @click="load"><RefreshCw :size="18" />تلاش مجدد</button>
      </div>
      <div v-else-if="items.length === 0" class="empty-state">
        <div class="icon-box"><Inbox :size="26" /></div>
        <p>هنوز موردی ثبت نشده است.</p>
      </div>
      <template v-else>
        <div v-for="debt in items" :key="debt.id" class="list-item">
          <div
            class="icon-box icon-box-sm"
            :class="debt.kind === 'payable' ? 'icon-box-danger' : 'icon-box-success'"
          >
            <component :is="debt.kind === 'payable' ? ArrowUpRight : ArrowDownLeft" :size="18" />
          </div>
          <div class="flex-1">
            <div class="fw-bold text-truncate">{{ debt.title }}</div>
            <div class="text-muted text-sm text-truncate">
              {{ kindLabels[debt.kind] }} · {{ debt.party }}
            </div>
            <progress
              class="meter mt-3"
              :class="{ 'meter-danger': debt.status === 'overdue' }"
              :value="debt.paid_amount"
              :max="debt.total_amount"
            ></progress>
            <div class="d-flex align-center gap-2 mt-3">
              <span class="fw-bold">{{ formatMoney(debt.remaining) }}</span>
              <span class="text-muted text-sm">
                مانده از {{ formatMoney(debt.total_amount) }} ({{ formatNumber(percent(debt)) }}٪)
              </span>
              <span :class="statusClasses[debt.status]">{{ statusLabels[debt.status] }}</span>
            </div>
            <div v-if="debt.next_due" class="text-muted text-sm mt-3">
              سررسید بعدی: {{ formatDate(debt.next_due.date) }} ·
              {{ formatMoney(debt.next_due.amount) }}
            </div>
          </div>
          <div class="d-flex gap-2">
            <button class="btn btn-outline" @click="openDetail(debt)">جزئیات</button>
            <button
              class="btn btn-outline btn-icon"
              title="ویرایش"
              aria-label="ویرایش"
              @click="openEdit(debt)"
            >
              <Pencil :size="18" />
            </button>
            <button
              class="btn btn-danger btn-icon"
              title="حذف"
              aria-label="حذف"
              @click="deleteTarget = debt"
            >
              <Trash2 :size="18" />
            </button>
          </div>
        </div>
      </template>
    </div>
  </div>

  <div v-if="detail" class="modal-overlay" @click.self="closeDetail">
    <div class="modal">
      <div class="modal-header d-flex align-center justify-between">
        <h2 class="card-title">{{ detail.title }}</h2>
        <button
          class="btn btn-secondary btn-icon"
          type="button"
          aria-label="بستن"
          :disabled="paying"
          @click="closeDetail"
        >
          <X :size="20" />
        </button>
      </div>
      <div class="modal-body">
        <div class="text-muted text-sm mb-3">
          {{ kindLabels[detail.kind] }} · {{ detail.party }} · از {{ formatDate(detail.start_date) }}
        </div>
        <p v-if="detail.description" class="text-sm">{{ detail.description }}</p>

        <progress
          class="meter"
          :class="{ 'meter-danger': detail.status === 'overdue' }"
          :value="detail.paid_amount"
          :max="detail.total_amount"
        ></progress>
        <div class="d-flex justify-between mt-3">
          <span class="text-muted text-sm">کل: {{ formatMoney(detail.total_amount) }}</span>
          <span class="text-muted text-sm">
            {{ detail.kind === 'payable' ? 'پرداخت‌شده' : 'دریافت‌شده' }}:
            {{ formatMoney(detail.paid_amount) }}
          </span>
        </div>
        <div class="d-flex align-center justify-between mt-3 mb-3">
          <span class="fw-bold">مانده: {{ formatMoney(detail.remaining) }}</span>
          <span :class="statusClasses[detail.status]">{{ statusLabels[detail.status] }}</span>
        </div>

        <div v-if="detail.installments.length" class="table-wrapper mb-3">
          <table class="table">
            <thead>
              <tr>
                <th>قسط</th>
                <th>سررسید</th>
                <th>مبلغ</th>
                <th>پرداخت‌شده</th>
                <th>وضعیت</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="installment in detail.installments" :key="installment.id">
                <td>{{ formatNumber(installment.number) }}</td>
                <td>{{ formatDate(installment.due_date) }}</td>
                <td>{{ formatNumber(installment.amount) }}</td>
                <td>{{ formatNumber(installment.paid_amount) }}</td>
                <td>
                  <span :class="installmentClasses[installment.status]">{{
                    installmentLabels[installment.status]
                  }}</span>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
        <p v-else-if="detail.due_date" class="text-muted text-sm">
          سررسید: {{ formatDate(detail.due_date) }}
        </p>

        <div v-if="detail.remaining > 0">
          <h3 class="card-title mb-3">
            {{ detail.kind === 'payable' ? 'ثبت پرداخت' : 'ثبت دریافت' }}
          </h3>
          <div v-if="payError" class="alert alert-danger">{{ payError }}</div>
          <form @submit.prevent="submitPayment">
            <div class="form-group">
              <label class="form-label">مبلغ (تومان)</label>
              <MoneyInput v-model="payForm.amount" required placeholder="۰" />
            </div>
            <div class="form-group">
              <label class="form-label">تاریخ</label>
              <JalaliDatePicker v-model="payForm.paid_at" />
            </div>
            <div class="form-group">
              <label class="form-label">کیف پول (اختیاری)</label>
              <select v-model="payForm.wallet_id" class="form-control">
                <option value="">بدون ثبت در کیف پول</option>
                <option v-for="wallet in activeWallets" :key="wallet.id" :value="wallet.id">
                  {{ wallet.name }}
                </option>
              </select>
              <p class="text-muted text-sm">
                با انتخاب کیف پول، یک تراکنش هم‌زمان در دفتر تراکنش‌ها ثبت می‌شود.
              </p>
            </div>
            <div class="form-group">
              <label class="form-label">یادداشت (اختیاری)</label>
              <input v-model="payForm.note" class="form-control" maxlength="255" />
            </div>
            <button class="btn btn-primary" type="submit" :disabled="paying">
              {{ paying ? 'در حال ثبت...' : detail.kind === 'payable' ? 'ثبت پرداخت' : 'ثبت دریافت' }}
            </button>
          </form>
        </div>

        <h3 v-if="detail.payments.length" class="card-title mt-3 mb-3">سابقه</h3>
        <div v-for="payment in detail.payments" :key="payment.id" class="list-item">
          <div class="flex-1">
            <div class="fw-bold">{{ formatMoney(payment.amount) }}</div>
            <div class="text-muted text-sm">
              {{ formatDate(payment.paid_at)
              }}<template v-if="payment.wallet"> · {{ payment.wallet }}</template
              ><template v-if="payment.note"> · {{ payment.note }}</template>
            </div>
          </div>
          <button
            type="button"
            class="btn btn-icon"
            :class="confirmPaymentId === payment.id ? 'btn-danger' : 'btn-outline'"
            :title="confirmPaymentId === payment.id ? 'برای تأیید دوباره بزنید' : 'حذف'"
            aria-label="حذف"
            @click="removePayment(payment.id)"
          >
            <Trash2 :size="18" />
          </button>
        </div>
      </div>
    </div>
  </div>

  <div v-if="showModal" class="modal-overlay" @click.self="closeModal">
    <div class="modal">
      <div class="modal-header d-flex align-center justify-between">
        <h2 class="card-title">
          {{ editingDebt ? 'ویرایش' : form.kind === 'payable' ? 'ثبت بدهی جدید' : 'ثبت طلب جدید' }}
        </h2>
        <button
          class="btn btn-secondary btn-icon"
          type="button"
          aria-label="بستن"
          :disabled="saving"
          @click="closeModal"
        >
          <X :size="20" />
        </button>
      </div>
      <form @submit.prevent="saveDebt">
        <div class="modal-body">
          <div v-if="modalError" class="alert alert-danger">{{ modalError }}</div>

          <div v-if="!editingDebt" class="segmented">
            <button
              type="button"
              class="segmented-item"
              :class="{ 'is-expense': form.kind === 'payable' }"
              @click="form.kind = 'payable'"
            >
              بدهی من
            </button>
            <button
              type="button"
              class="segmented-item"
              :class="{ 'is-income': form.kind === 'receivable' }"
              @click="form.kind = 'receivable'"
            >
              طلب من
            </button>
          </div>

          <div class="form-group">
            <label class="form-label">عنوان</label>
            <input
              v-model="form.title"
              class="form-control"
              required
              maxlength="150"
              placeholder="مثلاً وام خرید خودرو"
            />
          </div>
          <div class="form-group">
            <label class="form-label">{{ partyLabels[form.kind] }}</label>
            <input v-model="form.party" class="form-control" required maxlength="100" />
          </div>

          <template v-if="!editingDebt">
            <div class="form-group">
              <label class="form-label">مبلغ کل (تومان)</label>
              <MoneyInput v-model="form.total_amount" required placeholder="۰" />
            </div>
            <div class="form-group">
              <label class="form-label">تاریخ شروع</label>
              <JalaliDatePicker v-model="form.start_date" />
            </div>
            <div class="form-group">
              <label class="form-label">مبلغ پرداخت‌شده تا امروز (اختیاری)</label>
              <MoneyInput v-model="form.initial_paid" placeholder="۰" />
            </div>

            <div class="segmented">
              <button
                type="button"
                class="segmented-item"
                :class="{ 'is-active': form.mode === 'open' }"
                @click="form.mode = 'open'"
              >
                بدون سررسید
              </button>
              <button
                type="button"
                class="segmented-item"
                :class="{ 'is-active': form.mode === 'single' }"
                @click="form.mode = 'single'"
              >
                یک‌جا
              </button>
              <button
                type="button"
                class="segmented-item"
                :class="{ 'is-active': form.mode === 'installment' }"
                @click="form.mode = 'installment'"
              >
                اقساطی
              </button>
            </div>

            <div v-if="form.mode === 'single'" class="form-group">
              <label class="form-label">سررسید</label>
              <JalaliDatePicker v-model="form.due_date" />
            </div>
            <template v-if="form.mode === 'installment'">
              <div class="form-group">
                <label class="form-label">تعداد اقساط (ماهانه)</label>
                <input
                  v-model.number="form.installment_count"
                  class="form-control"
                  type="number"
                  min="2"
                  max="120"
                  inputmode="numeric"
                  required
                />
                <p v-if="installmentPreview" class="text-muted text-sm">
                  هر قسط حدود {{ formatMoney(installmentPreview) }}
                </p>
              </div>
              <div class="form-group">
                <label class="form-label">تاریخ اولین قسط</label>
                <JalaliDatePicker v-model="form.first_due_date" />
              </div>
            </template>
          </template>
          <div
            v-else-if="editingDebt.due_date && !editingDebt.installments.length"
            class="form-group"
          >
            <label class="form-label">سررسید</label>
            <JalaliDatePicker v-model="form.due_date" />
          </div>

          <div class="form-group">
            <label class="form-label">توضیحات (اختیاری)</label>
            <textarea
              v-model="form.description"
              class="form-control"
              rows="2"
              maxlength="1000"
              placeholder="توضیحات اختیاری..."
            ></textarea>
          </div>
          <p v-if="editingDebt" class="text-muted text-sm">
            مبلغ کل و برنامهٔ اقساط پس از ثبت قابل ویرایش نیست.
          </p>
        </div>
        <div class="modal-footer">
          <button class="btn btn-primary" type="submit" :disabled="saving">
            {{ saving ? 'در حال ذخیره...' : 'ذخیره' }}
          </button>
          <button class="btn btn-secondary" type="button" :disabled="saving" @click="closeModal">
            انصراف
          </button>
        </div>
      </form>
    </div>
  </div>

  <div v-if="deleteTarget" class="modal-overlay" @click.self="deleting || (deleteTarget = null)">
    <div class="modal">
      <div class="modal-header"><h2 class="card-title">حذف</h2></div>
      <div class="modal-body">
        <p>«{{ deleteTarget.title }}» حذف شود؟</p>
        <p class="text-danger text-sm">
          تمام پرداخت‌های ثبت‌شده و تراکنش‌های مرتبط آن‌ها در کیف پول هم حذف می‌شوند و این عملیات
          غیرقابل بازگشت است.
        </p>
      </div>
      <div class="modal-footer">
        <button class="btn btn-danger" :disabled="deleting" @click="confirmDelete">
          {{ deleting ? 'در حال حذف...' : 'بله، حذف شود' }}
        </button>
        <button class="btn btn-secondary" :disabled="deleting" @click="deleteTarget = null">
          انصراف
        </button>
      </div>
    </div>
  </div>
</template>
'@

if ($Migrate) {
    Push-Location $backend
    try {
        composer dump-autoload
        php artisan migrate
    } finally {
        Pop-Location
    }
}

Write-Host ''
Write-Host 'Done. Remaining manual steps:' -ForegroundColor Cyan
Write-Host '  1. frontend\src\router\index.ts  -> import debtRoutes from "@/modules/debts/routes" and add ...debtRoutes to the AppLayout children'
Write-Host '  2. frontend\src\layouts\AppLayout.vue -> import HandCoins from lucide-vue-next and add a nav item with to: /debts and icon: HandCoins'
if (-not $Migrate) {
    Write-Host '  3. cd backend; composer dump-autoload; php artisan migrate   (or re-run with -Migrate)'
}
