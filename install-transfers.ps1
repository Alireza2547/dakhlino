$root = 'D:\wamp64\www\dakhlino'

function Write-File($relative, $content) {
    $path = Join-Path $root $relative
    New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
    if ((Test-Path $path) -and -not (Test-Path "$path.bak")) { Copy-Item $path "$path.bak" -Force }
    [System.IO.File]::WriteAllText($path, $content.TrimStart("`r", "`n"), (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "OK  $relative"
}

Push-Location (Join-Path $root 'backend')
php artisan module:make Transfers
Pop-Location

Write-File 'backend\Modules\Transfers\database\migrations\2026_12_19_000001_create_transfers_table.php' @'
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('transfers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('from_wallet_id')->constrained('wallets');
            $table->foreignId('to_wallet_id')->constrained('wallets');
            $table->unsignedBigInteger('amount');
            $table->text('description')->nullable();
            $table->date('transfer_date');
            $table->timestamps();
            $table->index(['user_id', 'transfer_date']);
        });

        DB::statement('ALTER TABLE transfers ADD CONSTRAINT transfers_wallets_differ CHECK (from_wallet_id <> to_wallet_id)');
        DB::statement('ALTER TABLE transfers ADD CONSTRAINT transfers_amount_positive CHECK (amount > 0)');
    }

    public function down(): void
    {
        Schema::dropIfExists('transfers');
    }
};
'@

Write-File 'backend\Modules\Transfers\app\Models\Transfer.php' @'
<?php

namespace Modules\Transfers\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Modules\Wallets\Models\Wallet;

class Transfer extends Model
{
    protected $fillable = ['user_id', 'from_wallet_id', 'to_wallet_id', 'amount', 'description', 'transfer_date'];

    protected $casts = ['amount' => 'integer', 'transfer_date' => 'date'];

    public function fromWallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class, 'from_wallet_id');
    }

    public function toWallet(): BelongsTo
    {
        return $this->belongsTo(Wallet::class, 'to_wallet_id');
    }
}
'@

Write-File 'backend\Modules\Transfers\app\Http\Requests\TransferRequest.php' @'
<?php

namespace Modules\Transfers\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class TransferRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $ownWallet = Rule::exists('wallets', 'id')->where('user_id', $this->user()->id);

        return [
            'from_wallet_id' => ['required', 'integer', $ownWallet],
            'to_wallet_id' => ['required', 'integer', 'different:from_wallet_id', $ownWallet],
            'amount' => ['required', 'integer', 'min:1', 'max:999999999999'],
            'description' => ['nullable', 'string', 'max:1000'],
            'transfer_date' => ['required', 'date'],
        ];
    }

    public function messages(): array
    {
        return [
            'from_wallet_id.required' => 'کیف پول مبدأ را انتخاب کنید.',
            'from_wallet_id.exists' => 'کیف پول مبدأ معتبر نیست.',
            'to_wallet_id.required' => 'کیف پول مقصد را انتخاب کنید.',
            'to_wallet_id.exists' => 'کیف پول مقصد معتبر نیست.',
            'to_wallet_id.different' => 'کیف پول مبدأ و مقصد نباید یکی باشند.',
            'amount.required' => 'مبلغ را وارد کنید.',
            'amount.integer' => 'مبلغ باید عدد صحیح و بدون اعشار باشد.',
            'amount.min' => 'مبلغ باید بیشتر از صفر باشد.',
            'transfer_date.required' => 'تاریخ را وارد کنید.',
            'transfer_date.date' => 'تاریخ معتبر نیست.',
        ];
    }
}
'@

Write-File 'backend\Modules\Transfers\app\Services\TransferService.php' @'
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
'@

Write-File 'backend\Modules\Transfers\app\Http\Resources\TransferResource.php' @'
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
'@

Write-File 'backend\Modules\Transfers\app\Http\Controllers\TransfersController.php' @'
<?php

namespace Modules\Transfers\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Modules\Transfers\Http\Requests\TransferRequest;
use Modules\Transfers\Http\Resources\TransferResource;
use Modules\Transfers\Services\TransferService;

class TransfersController extends Controller
{
    public function __construct(private TransferService $service) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        return TransferResource::collection($this->service->paginate($request->user()->id));
    }

    public function store(TransferRequest $request): JsonResponse
    {
        $transfer = $this->service->create($request->user()->id, $request->validated());

        return (new TransferResource($transfer))->response()->setStatusCode(201);
    }

    public function update(TransferRequest $request, int $id): TransferResource
    {
        return new TransferResource($this->service->update($request->user()->id, $id, $request->validated()));
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $this->service->delete($request->user()->id, $id);

        return response()->json(['message' => 'انتقال حذف شد.']);
    }
}
'@

Write-File 'backend\Modules\Transfers\routes\api.php' @'
<?php

use Illuminate\Support\Facades\Route;
use Modules\Transfers\Http\Controllers\TransfersController;

Route::middleware('auth:sanctum')->apiResource('transfers', TransfersController::class)->except('show');
'@

Write-File 'backend\Modules\Wallets\app\Services\WalletService.php' @'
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
'@

Write-File 'backend\Modules\Dashboard\app\Services\DashboardService.php' @'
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
'@

Write-File 'frontend\src\modules\transfers\services\transferService.ts' @'
import api from '@/services/api'

export interface TransferItem {
  id: number
  from_wallet_id: number
  to_wallet_id: number
  from_wallet: string
  to_wallet: string
  amount: number
  description: string | null
  date: string
}

export interface TransferPayload {
  from_wallet_id: number
  to_wallet_id: number
  amount: number
  description: string | null
  transfer_date: string
}

export default {
  getAll: (params: { page?: number }) => api.get('transfers', { params }),
  create: (payload: TransferPayload) => api.post('transfers', payload),
  update: (id: number, payload: TransferPayload) => api.put(`transfers/${id}`, payload),
  delete: (id: number) => api.delete(`transfers/${id}`),
}
'@

Write-File 'frontend\src\modules\transfers\routes.ts' @'
import type { RouteRecordRaw } from 'vue-router'

const transferRoutes: RouteRecordRaw[] = [
  { path: 'transfers', name: 'transfers', component: () => import('./pages/TransfersPage.vue') },
]

export default transferRoutes
'@

Write-File 'frontend\src\modules\transfers\pages\TransfersPage.vue' @'
<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { Plus, Trash2, X, RefreshCw, ArrowLeftRight } from 'lucide-vue-next'
import transferService, { type TransferItem, type TransferPayload } from '../services/transferService'
import walletService from '@/modules/wallets/services/walletService'
import MoneyInput from '@/components/MoneyInput.vue'
import JalaliDatePicker from '@/components/JalaliDatePicker.vue'
import { formatMoney, formatNumber, dayOf, monthOf } from '@/utils/format'
import { getErrorMessage } from '@/utils/error'

interface WalletOption {
  id: number
  name: string
  is_active: boolean
  balance: number
}

interface FormState {
  from_wallet_id: number | ''
  to_wallet_id: number | ''
  amount: number | ''
  description: string
  transfer_date: string
}

const route = useRoute()
const router = useRouter()

const items = ref<TransferItem[]>([])
const wallets = ref<WalletOption[]>([])
const loading = ref(true)
const loadError = ref('')
const page = ref(1)
const lastPage = ref(1)
const total = ref(0)
const saving = ref(false)
const deleting = ref(false)
const showModal = ref(false)
const editingId = ref<number | null>(null)
const deleteTarget = ref<TransferItem | null>(null)
const modalError = ref('')
const errorMessage = ref('')
const successMessage = ref('')

const activeWallets = computed(() => wallets.value.filter((wallet) => wallet.is_active))
const canTransfer = computed(() => activeWallets.value.length >= 2)

function blankForm(): FormState {
  return { from_wallet_id: activeWallets.value[0]?.id ?? '', to_wallet_id: activeWallets.value[1]?.id ?? '', amount: '', description: '', transfer_date: new Date().toLocaleDateString('en-CA') }
}

const form = ref<FormState>(blankForm())
const selectable = computed(() => wallets.value.filter((wallet) => wallet.is_active || wallet.id === form.value.from_wallet_id || wallet.id === form.value.to_wallet_id))
const toOptions = computed(() => selectable.value.filter((wallet) => wallet.id !== form.value.from_wallet_id))
const fromBalance = computed(() => wallets.value.find((wallet) => wallet.id === form.value.from_wallet_id)?.balance ?? null)

function notify(message: string) {
  successMessage.value = message
  setTimeout(() => (successMessage.value = ''), 4000)
}

async function loadWallets() {
  try {
    const response = await walletService.getAll()
    wallets.value = response.data.data ?? response.data
  } catch (error: any) {
    errorMessage.value = getErrorMessage(error)
  }
}

async function load() {
  loading.value = true
  loadError.value = ''
  try {
    const { data } = await transferService.getAll({ page: page.value })
    items.value = data.data
    lastPage.value = data.meta.last_page
    total.value = data.meta.total
  } catch (error: any) {
    loadError.value = getErrorMessage(error)
  } finally {
    loading.value = false
  }
}

function onFromChange() {
  if (form.value.to_wallet_id === form.value.from_wallet_id) form.value.to_wallet_id = ''
}

function openCreate() {
  editingId.value = null
  modalError.value = ''
  form.value = blankForm()
  showModal.value = true
}

function openEdit(item: TransferItem) {
  editingId.value = item.id
  modalError.value = ''
  form.value = { from_wallet_id: item.from_wallet_id, to_wallet_id: item.to_wallet_id, amount: item.amount, description: item.description ?? '', transfer_date: item.date }
  showModal.value = true
}

function closeModal() {
  if (saving.value) return
  showModal.value = false
  editingId.value = null
}

function requestDelete() {
  deleteTarget.value = items.value.find((item) => item.id === editingId.value) ?? null
  showModal.value = false
}

async function saveTransfer() {
  if (saving.value) return
  saving.value = true
  modalError.value = ''
  try {
    const payload = { ...form.value, description: form.value.description.trim() || null } as TransferPayload
    if (editingId.value !== null) {
      await transferService.update(editingId.value, payload)
      notify('انتقال با موفقیت ویرایش شد.')
    } else {
      await transferService.create(payload)
      notify('انتقال با موفقیت ثبت شد.')
    }
    showModal.value = false
    await Promise.all([load(), loadWallets()])
  } catch (error: any) {
    modalError.value = getErrorMessage(error)
  } finally {
    saving.value = false
  }
}

async function confirmDelete() {
  if (deleting.value || !deleteTarget.value) return
  deleting.value = true
  errorMessage.value = ''
  try {
    await transferService.delete(deleteTarget.value.id)
    notify('انتقال با موفقیت حذف شد.')
    await Promise.all([load(), loadWallets()])
    if (!items.value.length && page.value > 1) page.value--
  } catch (error: any) {
    errorMessage.value = getErrorMessage(error)
  } finally {
    deleting.value = false
    deleteTarget.value = null
  }
}

watch(page, load)

onMounted(async () => {
  await Promise.all([loadWallets(), load()])
  if (route.query.new) {
    if (canTransfer.value) openCreate()
    router.replace({ query: {} })
  }
})
</script>

<template>
  <div class="page-header">
    <h1 class="page-title">انتقال بین کیف پول‌ها</h1>
    <p class="page-description">جابه‌جایی پول بین حساب‌ها بدون اثر روی درآمد و هزینه. برای ویرایش یا حذف روی هر ردیف بزنید.</p>
  </div>

  <div class="btn-row mb-4">
    <button class="btn btn-primary" :disabled="!canTransfer" @click="openCreate"><Plus :size="18" />انتقال جدید</button>
    <RouterLink to="/wallets" class="btn btn-secondary">کیف پول‌ها</RouterLink>
  </div>

  <div v-if="!loading && !canTransfer" class="alert alert-danger">برای انتقال حداقل دو کیف پول فعال لازم است. <RouterLink to="/wallets">مدیریت کیف پول‌ها</RouterLink></div>
  <div v-if="errorMessage" class="alert alert-danger">{{ errorMessage }}</div>
  <div v-if="successMessage" class="alert alert-success">{{ successMessage }}</div>

  <div class="card">
    <div class="card-header">
      <h2 class="card-title">سوابق انتقال <span class="text-muted text-sm">({{ formatNumber(total) }})</span></h2>
    </div>
    <div class="card-body p-0">
      <div v-if="loading" class="card-body"><div class="skeleton skeleton-lg"></div></div>
      <div v-else-if="loadError" class="empty-state">
        <p>{{ loadError }}</p>
        <button class="btn btn-primary" @click="load"><RefreshCw :size="18" />تلاش مجدد</button>
      </div>
      <div v-else-if="items.length === 0" class="empty-state">
        <div class="icon-box"><ArrowLeftRight :size="26" /></div>
        <p>هنوز انتقالی ثبت نشده است.</p>
        <button v-if="canTransfer" class="btn btn-primary" @click="openCreate"><Plus :size="18" />ثبت اولین انتقال</button>
      </div>
      <template v-else>
        <button v-for="item in items" :key="item.id" type="button" class="ledger-row ledger-row-button" @click="openEdit(item)">
          <span class="stamp">
            <span class="stamp-day">{{ dayOf(item.date) }}</span>
            <span class="stamp-month">{{ monthOf(item.date) }}</span>
          </span>
          <span class="ledger-main">
            <span class="ledger-title text-truncate">از {{ item.from_wallet }} به {{ item.to_wallet }}</span>
            <span v-if="item.description" class="ledger-sub text-truncate">{{ item.description }}</span>
          </span>
          <span class="ledger-amount">{{ formatNumber(item.amount) }}<span class="unit">تومان</span></span>
        </button>
      </template>
    </div>
    <div v-if="lastPage > 1" class="card-body d-flex align-center justify-between">
      <button class="btn btn-secondary" :disabled="page <= 1 || loading" @click="page--">قبلی</button>
      <span class="text-muted text-sm">صفحه {{ formatNumber(page) }} از {{ formatNumber(lastPage) }}</span>
      <button class="btn btn-secondary" :disabled="page >= lastPage || loading" @click="page++">بعدی</button>
    </div>
  </div>

  <div v-if="showModal" class="modal-overlay" @click.self="closeModal">
    <div class="modal">
      <div class="modal-header d-flex align-center justify-between">
        <h2 class="card-title">{{ editingId !== null ? 'ویرایش انتقال' : 'انتقال جدید' }}</h2>
        <button class="btn btn-secondary btn-icon" type="button" aria-label="بستن" :disabled="saving" @click="closeModal"><X :size="20" /></button>
      </div>
      <form @submit.prevent="saveTransfer">
        <div class="modal-body">
          <div v-if="modalError" class="alert alert-danger">{{ modalError }}</div>
          <div class="form-group">
            <label class="form-label">از کیف پول</label>
            <select v-model="form.from_wallet_id" class="form-control" required @change="onFromChange">
              <option value="" disabled>انتخاب کنید</option>
              <option v-for="wallet in selectable" :key="wallet.id" :value="wallet.id">{{ wallet.name }}</option>
            </select>
            <p v-if="fromBalance !== null" class="text-muted text-sm">موجودی فعلی: {{ formatMoney(fromBalance) }}</p>
          </div>
          <div class="form-group">
            <label class="form-label">به کیف پول</label>
            <select v-model="form.to_wallet_id" class="form-control" required>
              <option value="" disabled>انتخاب کنید</option>
              <option v-for="wallet in toOptions" :key="wallet.id" :value="wallet.id">{{ wallet.name }}</option>
            </select>
          </div>
          <div class="form-group">
            <label class="form-label">مبلغ (تومان)</label>
            <MoneyInput v-model="form.amount" required placeholder="۰" />
          </div>
          <div class="form-group">
            <label class="form-label">تاریخ</label>
            <JalaliDatePicker v-model="form.transfer_date" />
          </div>
          <div class="form-group">
            <label class="form-label">توضیحات (اختیاری)</label>
            <textarea v-model="form.description" class="form-control" rows="2" maxlength="1000" placeholder="توضیحات اختیاری..."></textarea>
          </div>
        </div>
        <div class="modal-footer">
          <button class="btn btn-primary" type="submit" :disabled="saving">{{ saving ? 'در حال ذخیره...' : 'ذخیره' }}</button>
          <button class="btn btn-secondary" type="button" :disabled="saving" @click="closeModal">انصراف</button>
          <button v-if="editingId !== null" class="btn btn-secondary text-danger ms-auto" type="button" :disabled="saving" @click="requestDelete"><Trash2 :size="18" />حذف</button>
        </div>
      </form>
    </div>
  </div>

  <div v-if="deleteTarget" class="modal-overlay" @click.self="deleting || (deleteTarget = null)">
    <div class="modal">
      <div class="modal-header"><h2 class="card-title">حذف انتقال</h2></div>
      <div class="modal-body">
        <p>انتقال {{ formatMoney(deleteTarget.amount) }} از «{{ deleteTarget.from_wallet }}» به «{{ deleteTarget.to_wallet }}» حذف شود؟</p>
        <p class="text-danger text-sm">با حذف انتقال، موجودی هر دو کیف پول دوباره محاسبه می‌شود و این عملیات غیرقابل بازگشت است.</p>
      </div>
      <div class="modal-footer">
        <button class="btn btn-danger" :disabled="deleting" @click="confirmDelete">{{ deleting ? 'در حال حذف...' : 'بله، حذف شود' }}</button>
        <button class="btn btn-secondary" :disabled="deleting" @click="deleteTarget = null">انصراف</button>
      </div>
    </div>
  </div>
</template>
'@

Push-Location (Join-Path $root 'backend')
composer dump-autoload
php artisan migrate
php artisan optimize:clear
Pop-Location

Write-Host 'Done. Now apply the 2 manual edits.'