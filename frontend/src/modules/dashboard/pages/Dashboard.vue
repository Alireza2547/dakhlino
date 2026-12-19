<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { RouterLink } from 'vue-router'
import { Plus, Landmark, Inbox, RefreshCw } from 'lucide-vue-next'
import dashboardService, { type DashboardData } from '../services/dashboardService'
import UpcomingDues from '@/modules/debts/components/UpcomingDues.vue'
import { formatMoney, formatNumber, dayOf, monthOf } from '@/utils/format'

const data = ref<DashboardData | null>(null)
const loading = ref(true)
const errorMessage = ref('')

const walletTypes: Record<string, string> = {
  bank: 'حساب بانکی',
  cash: 'پول نقد',
  savings: 'پس‌انداز',
}
const monthName = new Intl.DateTimeFormat('fa-IR-u-ca-persian', {
  month: 'long',
  year: 'numeric',
}).format(new Date())

const spentPct = computed(() => {
  if (!data.value) return 0
  const { month_income: income, month_expense: expense } = data.value
  if (income > 0) return Math.min(100, Math.round((expense / income) * 100))
  return expense > 0 ? 100 : 0
})

const overspent = computed(() => !!data.value && data.value.month_expense > data.value.month_income)

const flowMessage = computed(() => {
  if (!data.value) return ''
  const { month_income: income, month_expense: expense } = data.value
  if (income === 0 && expense === 0) return 'هنوز تراکنشی در این ماه ثبت نشده است.'
  if (income === 0) return 'برای این ماه درآمدی ثبت نشده است.'
  if (overspent.value) return 'هزینه‌های این ماه از درآمد بیشتر شده است.'
  return `${spentPct.value.toLocaleString('fa-IR')}٪ از درآمد این ماه خرج شده است.`
})

async function load() {
  loading.value = true
  errorMessage.value = ''
  try {
    data.value = await dashboardService.get()
  } catch (error: any) {
    errorMessage.value = error.response
      ? 'دریافت اطلاعات انجام نشد. چند لحظه بعد دوباره تلاش کنید.'
      : 'ارتباط با سرور برقرار نشد. اتصال اینترنت خود را بررسی کنید.'
  } finally {
    loading.value = false
  }
}

onMounted(load)
</script>

<template>
  <section class="hero mb-4">
    <div class="hero-label">موجودی کل</div>
    <div class="hero-value">
      {{ data ? formatNumber(data.total_balance) : '—' }}<span class="hero-unit">تومان</span>
    </div>
    <div class="btn-row hero-actions">
      <RouterLink to="/transactions?new=income" class="btn btn-accent"
        ><Plus :size="18" />ثبت درآمد</RouterLink
      >
      <RouterLink to="/transactions?new=expense" class="btn btn-light-outline"
        ><Plus :size="18" />ثبت هزینه</RouterLink
      >
    </div>
  </section>

  <template v-if="loading">
    <div class="skeleton mb-4"></div>
    <div class="grid grid-2">
      <div class="skeleton skeleton-lg"></div>
      <div class="skeleton skeleton-lg"></div>
    </div>
  </template>

  <div v-else-if="errorMessage" class="card">
    <div class="empty-state">
      <p>{{ errorMessage }}</p>
      <button class="btn btn-primary" @click="load"><RefreshCw :size="18" />تلاش مجدد</button>
    </div>
  </div>

  <template v-else-if="data">
    <div class="card mb-4">
      <div class="card-body">
        <div class="flow">
          <div>
            <div class="stat-label">درآمد {{ monthName }}</div>
            <div class="stat-value text-success">+ {{ formatMoney(data.month_income) }}</div>
          </div>
          <div>
            <div class="stat-label">هزینه {{ monthName }}</div>
            <div class="stat-value text-danger">- {{ formatMoney(data.month_expense) }}</div>
          </div>
        </div>
        <progress
          class="meter"
          :class="{ 'meter-danger': overspent }"
          :value="spentPct"
          max="100"
        ></progress>
        <p class="text-muted text-sm mt-3 mb-0">{{ flowMessage }}</p>
      </div>
    </div>

    <UpcomingDues class="mb-4" />

    <div class="grid grid-2">
      <div class="card">
        <div class="card-header d-flex align-center justify-between">
          <h2 class="card-title">کیف پول‌ها</h2>
          <RouterLink to="/wallets" class="text-sm">مدیریت</RouterLink>
        </div>
        <div class="card-body p-0">
          <div v-if="data.wallets.length === 0" class="empty-state">
            <div class="icon-box"><Landmark :size="26" /></div>
            <p>هنوز کیف پولی ندارید. اولین حساب خود را بسازید.</p>
            <RouterLink to="/wallets" class="btn btn-primary"
              ><Plus :size="18" />افزودن کیف پول</RouterLink
            >
          </div>
          <div v-for="wallet in data.wallets" :key="wallet.id" class="leader">
            <span class="leader-name"
              >{{ wallet.name }}
              <span class="chip">{{ walletTypes[wallet.type] ?? wallet.type }}</span></span
            >
            <span class="leader-dots"></span>
            <span class="leader-value">{{ formatMoney(wallet.balance) }}</span>
          </div>
        </div>
      </div>

      <div class="card">
        <div class="card-header d-flex align-center justify-between">
          <h2 class="card-title">آخرین تراکنش‌ها</h2>
          <RouterLink to="/transactions" class="text-sm">مشاهده همه</RouterLink>
        </div>
        <div class="card-body p-0">
          <div v-if="data.recent_transactions.length === 0" class="empty-state">
            <div class="icon-box"><Inbox :size="26" /></div>
            <p>هنوز تراکنشی ثبت نشده است.</p>
            <RouterLink to="/transactions?new=expense" class="btn btn-primary"
              ><Plus :size="18" />ثبت اولین تراکنش</RouterLink
            >
          </div>
          <div v-for="item in data.recent_transactions" :key="item.id" class="ledger-row">
            <span class="stamp" :class="item.type === 'income' ? 'stamp-income' : 'stamp-expense'">
              <span class="stamp-day">{{ dayOf(item.date) }}</span>
              <span class="stamp-month">{{ monthOf(item.date) }}</span>
            </span>
            <span class="ledger-main">
              <span class="ledger-title text-truncate">{{
                item.description || item.category
              }}</span>
              <span class="ledger-sub text-truncate">{{ item.category }} · {{ item.wallet }}</span>
            </span>
            <span
              class="ledger-amount"
              :class="item.type === 'income' ? 'text-success' : 'text-danger'"
              >{{ item.type === 'income' ? '+' : '-' }}{{ formatNumber(item.amount)
              }}<span class="unit">تومان</span></span
            >
          </div>
        </div>
      </div>
    </div>
  </template>
</template>
