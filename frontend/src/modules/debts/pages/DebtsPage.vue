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
