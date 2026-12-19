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
