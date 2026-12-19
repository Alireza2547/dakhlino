<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { RouterLink } from 'vue-router'
import { RefreshCw, Inbox } from 'lucide-vue-next'
import reportService, { type ReportData } from '../services/reportService'
import walletService from '@/modules/wallets/services/walletService'
import JalaliDatePicker from '@/components/JalaliDatePicker.vue'
import { formatMoney, formatNumber, formatDate } from '@/utils/format'
import { getErrorMessage } from '@/utils/error'
import { jalaliMonths, monthRange, lastMonthsRange, yearRange, faYear } from '@/utils/jalali'

type Preset = 'month' | 'prev' | 'three' | 'year' | 'custom'

const presets: { key: Preset; label: string }[] = [
  { key: 'month', label: 'این ماه' },
  { key: 'prev', label: 'ماه قبل' },
  { key: 'three', label: '۳ ماه' },
  { key: 'year', label: 'امسال' },
  { key: 'custom', label: 'دلخواه' },
]

const initial = monthRange(0)
const preset = ref<Preset>('month')
const from = ref(initial.from)
const to = ref(initial.to)
const walletId = ref<number | ''>('')
const wallets = ref<{ id: number; name: string }[]>([])
const data = ref<ReportData | null>(null)
const loading = ref(true)
const errorMessage = ref('')
const categoryType = ref<'expense' | 'income'>('expense')

const rangeInvalid = computed(() => !from.value || !to.value || from.value > to.value)
const categoryList = computed(() =>
  data.value
    ? categoryType.value === 'expense'
      ? data.value.expense_categories
      : data.value.income_categories
    : [],
)
const categoryTotal = computed(() => (data.value ? data.value.totals[categoryType.value] : 0))
const maxMonth = computed(() =>
  Math.max(1, ...(data.value?.months.flatMap((month) => [month.income, month.expense]) ?? [])),
)

const percentOf = (total: number) =>
  categoryTotal.value ? Math.round((total / categoryTotal.value) * 100) : 0
const monthLabel = (year: number, month: number) => `${jalaliMonths[month - 1]} ${faYear(year)}`
const signed = (value: number) =>
  `${value > 0 ? '+ ' : value < 0 ? '- ' : ''}${formatMoney(Math.abs(value))}`

function selectPreset(key: Preset) {
  preset.value = key
  const range = {
    month: () => monthRange(0),
    prev: () => monthRange(-1),
    three: () => lastMonthsRange(3),
    year: () => yearRange(),
    custom: () => null,
  }[key]()
  if (range) {
    from.value = range.from
    to.value = range.to
  }
}

async function loadWallets() {
  try {
    const response = await walletService.getAll()
    wallets.value = response.data.data ?? response.data
  } catch {
    wallets.value = []
  }
}

async function load() {
  if (rangeInvalid.value) {
    errorMessage.value =
      from.value && to.value
        ? 'تاریخ پایان باید بعد از تاریخ شروع باشد.'
        : 'تاریخ شروع و پایان را انتخاب کنید.'
    return
  }
  loading.value = true
  errorMessage.value = ''
  try {
    const response = await reportService.summary({
      from: from.value,
      to: to.value,
      wallet_id: walletId.value || undefined,
    })
    data.value = response.data
  } catch (error: any) {
    data.value = null
    errorMessage.value = getErrorMessage(error)
  } finally {
    loading.value = false
  }
}

watch([from, to, walletId], load)

onMounted(() => Promise.all([loadWallets(), load()]))
</script>

<template>
  <div class="page-header">
    <h1 class="page-title">گزارش‌ها</h1>
    <p class="page-description">
      <template v-if="!rangeInvalid">از {{ formatDate(from) }} تا {{ formatDate(to) }}</template
      ><template v-else>بازه‌ی زمانی را انتخاب کنید</template>
    </p>
  </div>

  <div class="card mb-4">
    <div class="card-body">
      <div class="segmented">
        <button
          v-for="item in presets"
          :key="item.key"
          type="button"
          class="segmented-item"
          :class="{ 'is-active': preset === item.key }"
          @click="selectPreset(item.key)"
        >
          {{ item.label }}
        </button>
      </div>
      <div class="grid grid-auto">
        <template v-if="preset === 'custom'">
          <div>
            <label class="form-label">از تاریخ</label>
            <JalaliDatePicker v-model="from" />
          </div>
          <div>
            <label class="form-label">تا تاریخ</label>
            <JalaliDatePicker v-model="to" />
          </div>
        </template>
        <div>
          <label class="form-label">کیف پول</label>
          <select v-model="walletId" class="form-control" aria-label="کیف پول">
            <option value="">همه کیف پول‌ها</option>
            <option v-for="wallet in wallets" :key="wallet.id" :value="wallet.id">
              {{ wallet.name }}
            </option>
          </select>
        </div>
      </div>
    </div>
  </div>

  <div v-if="errorMessage" class="alert alert-danger">{{ errorMessage }}</div>

  <template v-if="loading">
    <div class="grid grid-3 mb-4">
      <div v-for="n in 3" :key="n" class="skeleton"></div>
    </div>
    <div class="grid grid-2">
      <div v-for="n in 2" :key="n" class="skeleton skeleton-lg"></div>
    </div>
  </template>

  <div v-else-if="!data && !rangeInvalid" class="card">
    <div class="empty-state">
      <button class="btn btn-primary" @click="load"><RefreshCw :size="18" />تلاش مجدد</button>
    </div>
  </div>

  <div v-else-if="data && data.totals.count === 0" class="card">
    <div class="empty-state">
      <div class="icon-box"><Inbox :size="26" /></div>
      <p>در این بازه تراکنشی ثبت نشده است.</p>
      <RouterLink to="/transactions" class="btn btn-primary">رفتن به تراکنش‌ها</RouterLink>
    </div>
  </div>

  <template v-else-if="data">
    <div class="grid grid-3 mb-4">
      <div class="card card-primary">
        <div class="card-body">
          <div class="stat-label">خالص (درآمد منهای هزینه)</div>
          <div class="stat-value">{{ signed(data.totals.net) }}</div>
          <div class="stat-label mt-3">{{ formatNumber(data.totals.count) }} تراکنش</div>
        </div>
      </div>
      <div class="card">
        <div class="card-body">
          <div class="stat-label">مجموع درآمد</div>
          <div class="stat-value text-success">{{ formatMoney(data.totals.income) }}</div>
        </div>
      </div>
      <div class="card">
        <div class="card-body">
          <div class="stat-label">مجموع هزینه</div>
          <div class="stat-value text-danger">{{ formatMoney(data.totals.expense) }}</div>
        </div>
      </div>
    </div>

    <div class="grid grid-2">
      <div class="card">
        <div class="card-header"><h2 class="card-title">به تفکیک دسته‌بندی</h2></div>
        <div class="card-body">
          <div class="segmented mb-0">
            <button
              type="button"
              class="segmented-item"
              :class="{ 'is-expense': categoryType === 'expense' }"
              @click="categoryType = 'expense'"
            >
              هزینه‌ها
            </button>
            <button
              type="button"
              class="segmented-item"
              :class="{ 'is-income': categoryType === 'income' }"
              @click="categoryType = 'income'"
            >
              درآمدها
            </button>
          </div>
        </div>
        <div class="card-body p-0">
          <div v-if="categoryList.length === 0" class="empty-state">
            <p>
              در این بازه {{ categoryType === 'expense' ? 'هزینه‌ای' : 'درآمدی' }} ثبت نشده است.
            </p>
          </div>
          <div v-for="item in categoryList" :key="item.id" class="bar-row">
            <div class="bar-row-head">
              <span class="fw-bold text-truncate">{{ item.name }}</span>
              <span class="fw-bold">{{ formatMoney(item.total) }}</span>
            </div>
            <progress
              class="meter meter-sm"
              :class="categoryType === 'income' ? 'meter-success' : 'meter-danger'"
              :value="percentOf(item.total)"
              max="100"
            ></progress>
            <div class="text-muted text-sm">
              {{ formatNumber(percentOf(item.total)) }}٪ · {{ formatNumber(item.count) }} تراکنش
            </div>
          </div>
        </div>
      </div>

      <div class="card">
        <div class="card-header"><h2 class="card-title">روند ماهانه</h2></div>
        <div class="card-body p-0">
          <div v-for="item in data.months" :key="`${item.year}-${item.month}`" class="bar-row">
            <div class="bar-row-head">
              <span class="fw-bold">{{ monthLabel(item.year, item.month) }}</span>
              <span
                class="text-sm fw-bold"
                :class="item.income - item.expense >= 0 ? 'text-success' : 'text-danger'"
                >{{ signed(item.income - item.expense) }}</span
              >
            </div>
            <progress
              class="meter meter-sm meter-success"
              :value="item.income"
              :max="maxMonth"
            ></progress>
            <progress
              class="meter meter-sm meter-danger"
              :value="item.expense"
              :max="maxMonth"
            ></progress>
            <div class="d-flex justify-between text-muted text-sm">
              <span>درآمد {{ formatMoney(item.income) }}</span>
              <span>هزینه {{ formatMoney(item.expense) }}</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  </template>
</template>
