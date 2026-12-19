param(
    [string]$Root = (Get-Location).Path,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)

$backend = Join-Path $Root 'backend'
$frontend = Join-Path $Root 'frontend'

if (-not (Test-Path $backend) -or -not (Test-Path $frontend)) {
    throw 'Run this script from the project root (the folder containing backend and frontend) or pass -Root.'
}

if (-not (Test-Path (Join-Path $backend 'Modules\Debts\app\Services\DebtService.php'))) {
    throw 'The Debts module was not found. Run install-debts.ps1 first.'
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

Write-ProjectFile 'backend\Modules\Debts\app\Services\UpcomingDuesService.php' @'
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
'@

Write-ProjectFile 'backend\Modules\Debts\app\Http\Controllers\UpcomingDuesController.php' @'
<?php

namespace Modules\Debts\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Modules\Debts\Services\UpcomingDuesService;

class UpcomingDuesController extends Controller
{
    public function __construct(private UpcomingDuesService $service) {}

    public function __invoke(Request $request): JsonResponse
    {
        $days = max(1, min((int) $request->query('days', 7), 60));

        return response()->json($this->service->get($request->user()->id, $days));
    }
}
'@

$routesPath = Join-Path $backend 'Modules\Debts\routes\api.php'
$routes = [System.IO.File]::ReadAllText($routesPath)

if ($routes -match 'UpcomingDuesController') {
    Write-Host 'SKIP    backend\Modules\Debts\routes\api.php (already patched)' -ForegroundColor Yellow
} else {
    $useOld = 'use Modules\Debts\Http\Controllers\DebtsController;'
    $getOld = "Route::get('/', [DebtsController::class, 'index']);"

    if ($routes.Contains($useOld) -and $routes.Contains($getOld)) {
        $routes = $routes.Replace($useOld, $useOld + "`nuse Modules\Debts\Http\Controllers\UpcomingDuesController;")
        $routes = $routes.Replace($getOld, $getOld + "`n        Route::get('/upcoming', UpcomingDuesController::class);")
        [System.IO.File]::WriteAllText($routesPath, $routes, $utf8)
        Write-Host 'UPDATE  backend\Modules\Debts\routes\api.php' -ForegroundColor Green
    } else {
        Write-Host 'WARN    routes\api.php differs from the expected layout. Add manually:' -ForegroundColor Yellow
        Write-Host '          use Modules\Debts\Http\Controllers\UpcomingDuesController;'
        Write-Host "          Route::get('/upcoming', UpcomingDuesController::class);   (inside the debts prefix group)"
    }
}

Write-ProjectFile 'frontend\src\modules\debts\services\upcomingService.ts' @'
import api from '@/services/api'

export interface UpcomingDue {
  debt_id: number
  kind: 'payable' | 'receivable'
  title: string
  party: string
  date: string
  amount: number
  installment: number | null
  installments_total: number
  days_left: number
}

export interface UpcomingData {
  days: number
  data: UpcomingDue[]
  summary: {
    payable_total: number
    receivable_total: number
    overdue_count: number
  }
}

export default {
  async get(days = 7) {
    const { data } = await api.get<UpcomingData>('debts/upcoming', { params: { days } })
    return data
  },
}
'@

Write-ProjectFile 'frontend\src\modules\debts\components\UpcomingDues.vue' @'
<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { RouterLink } from 'vue-router'
import { ArrowUpRight, ArrowDownLeft, CalendarClock, RefreshCw } from 'lucide-vue-next'
import upcomingService, { type UpcomingData } from '../services/upcomingService'
import { formatDate, formatMoney, formatNumber } from '@/utils/format'
import { getErrorMessage } from '@/utils/error'

const props = withDefaults(defineProps<{ days?: number }>(), { days: 7 })

const result = ref<UpcomingData | null>(null)
const loading = ref(true)
const loadError = ref('')

function dueLabel(daysLeft: number) {
  if (daysLeft < 0) return `${formatNumber(Math.abs(daysLeft))} روز تأخیر`
  if (daysLeft === 0) return 'امروز'
  return `${formatNumber(daysLeft)} روز دیگر`
}

async function load() {
  loading.value = true
  loadError.value = ''
  try {
    result.value = await upcomingService.get(props.days)
  } catch (error: any) {
    loadError.value = getErrorMessage(error)
  } finally {
    loading.value = false
  }
}

onMounted(load)
</script>

<template>
  <div class="card">
    <div class="card-header d-flex align-center justify-between">
      <h2 class="card-title">سررسیدهای {{ formatNumber(days) }} روز آینده</h2>
      <RouterLink to="/debts" class="btn btn-outline">مشاهده همه</RouterLink>
    </div>
    <div class="card-body p-0">
      <div v-if="loading" class="card-body"><div class="skeleton skeleton-lg"></div></div>
      <div v-else-if="loadError" class="empty-state">
        <p>{{ loadError }}</p>
        <button class="btn btn-primary" @click="load"><RefreshCw :size="18" />تلاش مجدد</button>
      </div>
      <div v-else-if="!result || result.data.length === 0" class="empty-state">
        <div class="icon-box"><CalendarClock :size="26" /></div>
        <p>در این بازه سررسیدی ندارید.</p>
      </div>
      <template v-else>
        <div
          v-for="(due, index) in result.data"
          :key="`${due.debt_id}-${due.installment ?? 0}-${index}`"
          class="list-item"
        >
          <div
            class="icon-box icon-box-sm"
            :class="due.kind === 'payable' ? 'icon-box-danger' : 'icon-box-success'"
          >
            <component :is="due.kind === 'payable' ? ArrowUpRight : ArrowDownLeft" :size="18" />
          </div>
          <div class="flex-1">
            <div class="fw-bold text-truncate">{{ due.title }}</div>
            <div class="text-muted text-sm text-truncate">
              {{ due.party }} · {{ formatDate(due.date)
              }}<template v-if="due.installment">
                · قسط {{ formatNumber(due.installment) }} از
                {{ formatNumber(due.installments_total) }}</template
              >
            </div>
          </div>
          <div>
            <div
              class="fw-bold"
              :class="due.kind === 'payable' ? 'text-danger' : 'text-success'"
            >
              {{ formatMoney(due.amount) }}
            </div>
            <span :class="due.days_left < 0 ? 'badge badge-danger' : 'badge badge-secondary'">{{
              dueLabel(due.days_left)
            }}</span>
          </div>
        </div>
      </template>
    </div>
    <div
      v-if="result && result.data.length"
      class="card-body d-flex align-center justify-between gap-3"
    >
      <span class="text-sm text-danger">
        پرداختی: {{ formatMoney(result.summary.payable_total) }}
      </span>
      <span class="text-sm text-success">
        دریافتی: {{ formatMoney(result.summary.receivable_total) }}
      </span>
    </div>
  </div>
</template>
'@

Write-Host ''
Write-Host 'Done. Remaining manual step:' -ForegroundColor Cyan
Write-Host '  frontend\src\modules\dashboard\pages\Dashboard.vue'
Write-Host '    script:    import UpcomingDues from "@/modules/debts/components/UpcomingDues.vue"'
Write-Host '    template:  <UpcomingDues /> wherever the card should appear (optional prop: :days="14")'
