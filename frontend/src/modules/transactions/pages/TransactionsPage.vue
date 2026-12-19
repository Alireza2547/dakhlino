<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { Plus, Trash2, X, RefreshCw, Inbox } from 'lucide-vue-next'
import transactionService, {
  type TransactionItem,
  type TransactionPayload,
  type TransactionType,
} from '../services/transactionService'
import walletService from '@/modules/wallets/services/walletService'
import categoryService, { type CategoryItem } from '@/modules/categories/services/categoryService'
import MoneyInput from '@/components/MoneyInput.vue'
import JalaliDatePicker from '@/components/JalaliDatePicker.vue'
import { formatMoney, formatNumber, dayOf, monthOf } from '@/utils/format'
import { getErrorMessage } from '@/utils/error'

interface WalletOption {
  id: number
  name: string
  is_active: boolean
}

interface FormState {
  type: TransactionType
  amount: number | ''
  wallet_id: number | ''
  category_id: number | ''
  description: string
  transaction_date: string
}

const route = useRoute()
const router = useRouter()

const items = ref<TransactionItem[]>([])
const wallets = ref<WalletOption[]>([])
const categories = ref<CategoryItem[]>([])
const loading = ref(true)
const loadError = ref('')
const page = ref(1)
const lastPage = ref(1)
const total = ref(0)
const typeFilter = ref('')
const walletFilter = ref<number | ''>('')
const search = ref('')
const fromDate = ref('')
const toDate = ref('')
const saving = ref(false)
const deleting = ref(false)
const showModal = ref(false)
const editingId = ref<number | null>(null)
const deleteTarget = ref<TransactionItem | null>(null)
const modalError = ref('')
const errorMessage = ref('')
const successMessage = ref('')

const activeWallets = computed(() => wallets.value.filter((wallet) => wallet.is_active))
const hasFilters = computed(
  () =>
    !!(
      typeFilter.value ||
      walletFilter.value ||
      search.value.trim() ||
      fromDate.value ||
      toDate.value
    ),
)
const dateRangeInvalid = computed(
  () => !!fromDate.value && !!toDate.value && fromDate.value > toDate.value,
)

function blankForm(type: TransactionType): FormState {
  return {
    type,
    amount: '',
    wallet_id: activeWallets.value[0]?.id ?? '',
    category_id: '',
    description: '',
    transaction_date: new Date().toLocaleDateString('en-CA'),
  }
}

const form = ref<FormState>(blankForm('expense'))
const typeCategories = computed(() =>
  categories.value.filter((category) => category.type === form.value.type),
)

function notify(message: string) {
  successMessage.value = message
  setTimeout(() => (successMessage.value = ''), 4000)
}

async function loadLookups() {
  try {
    const [walletResponse, categoryResponse] = await Promise.all([
      walletService.getAll(),
      categoryService.getAll(),
    ])
    wallets.value = walletResponse.data.data ?? walletResponse.data
    categories.value = categoryResponse.data.data ?? categoryResponse.data
  } catch (error: any) {
    errorMessage.value = getErrorMessage(error)
  }
}

async function load() {
  if (dateRangeInvalid.value) return
  loading.value = true
  loadError.value = ''
  try {
    const { data } = await transactionService.getAll({
      page: page.value,
      type: typeFilter.value || undefined,
      wallet_id: walletFilter.value || undefined,
      search: search.value.trim() || undefined,
      from: fromDate.value || undefined,
      to: toDate.value || undefined,
    })
    items.value = data.data
    lastPage.value = data.meta.last_page
    total.value = data.meta.total
  } catch (error: any) {
    loadError.value = getErrorMessage(error)
  } finally {
    loading.value = false
  }
}

function clearFilters() {
  typeFilter.value = ''
  walletFilter.value = ''
  search.value = ''
  fromDate.value = ''
  toDate.value = ''
}

function setType(type: TransactionType) {
  form.value.type = type
  form.value.category_id = ''
}

function openCreate(type: TransactionType) {
  editingId.value = null
  modalError.value = ''
  form.value = blankForm(type)
  showModal.value = true
}

function openEdit(item: TransactionItem) {
  editingId.value = item.id
  modalError.value = ''
  form.value = {
    type: item.type,
    amount: item.amount,
    wallet_id: item.wallet_id,
    category_id: item.category_id,
    description: item.description ?? '',
    transaction_date: item.date,
  }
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

async function saveTransaction() {
  if (saving.value) return
  saving.value = true
  modalError.value = ''
  try {
    const payload = {
      ...form.value,
      description: form.value.description.trim() || null,
    } as TransactionPayload
    if (editingId.value !== null) {
      await transactionService.update(editingId.value, payload)
      notify('تراکنش با موفقیت ویرایش شد.')
    } else {
      await transactionService.create(payload)
      notify('تراکنش با موفقیت ثبت شد.')
    }
    showModal.value = false
    await load()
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
    await transactionService.delete(deleteTarget.value.id)
    notify('تراکنش با موفقیت حذف شد.')
    await load()
    if (!items.value.length && page.value > 1) page.value--
  } catch (error: any) {
    errorMessage.value = getErrorMessage(error)
  } finally {
    deleting.value = false
    deleteTarget.value = null
  }
}

let timer: number | undefined

watch([typeFilter, walletFilter, search, fromDate, toDate], () => {
  clearTimeout(timer)
  timer = window.setTimeout(() => (page.value === 1 ? load() : (page.value = 1)), 300)
})

watch(page, load)

onMounted(async () => {
  await Promise.all([loadLookups(), load()])
  const type = route.query.new
  if (type === 'income' || type === 'expense') {
    openCreate(type)
    router.replace({ query: {} })
  }
})
</script>

<template>
  <div class="page-header">
    <h1 class="page-title">تراکنش‌ها</h1>
    <p class="page-description">
      ثبت و مدیریت درآمدها و هزینه‌ها. برای ویرایش یا حذف روی هر ردیف بزنید.
    </p>
  </div>

  <div class="btn-row mb-4">
    <button class="btn btn-success" @click="openCreate('income')">
      <Plus :size="18" />ثبت درآمد
    </button>
    <button class="btn btn-danger" @click="openCreate('expense')">
      <Plus :size="18" />ثبت هزینه
    </button>
  </div>

  <div v-if="errorMessage" class="alert alert-danger">{{ errorMessage }}</div>
  <div v-if="successMessage" class="alert alert-success">{{ successMessage }}</div>

  <div class="card mb-4">
    <div class="card-body">
      <div class="segmented">
        <button
          type="button"
          class="segmented-item"
          :class="{ 'is-active': typeFilter === '' }"
          @click="typeFilter = ''"
        >
          همه
        </button>
        <button
          type="button"
          class="segmented-item"
          :class="{ 'is-income': typeFilter === 'income' }"
          @click="typeFilter = 'income'"
        >
          درآمد
        </button>
        <button
          type="button"
          class="segmented-item"
          :class="{ 'is-expense': typeFilter === 'expense' }"
          @click="typeFilter = 'expense'"
        >
          هزینه
        </button>
      </div>
      <div class="grid grid-auto">
        <select v-model="walletFilter" class="form-control" aria-label="کیف پول">
          <option value="">همه کیف پول‌ها</option>
          <option v-for="wallet in wallets" :key="wallet.id" :value="wallet.id">
            {{ wallet.name }}
          </option>
        </select>
        <input v-model="search" class="form-control" placeholder="جستجو در توضیحات..." />
      </div>
      <div class="grid grid-auto mt-3">
        <JalaliDatePicker v-model="fromDate" clearable placeholder="از تاریخ" />
        <JalaliDatePicker v-model="toDate" clearable placeholder="تا تاریخ" />
      </div>
      <div v-if="dateRangeInvalid" class="alert alert-danger mt-3 mb-0">
        تاریخ پایان باید بعد از تاریخ شروع باشد.
      </div>
      <button v-if="hasFilters" type="button" class="btn btn-secondary mt-3" @click="clearFilters">
        <X :size="18" />حذف همه‌ی فیلترها
      </button>
    </div>
  </div>

  <div class="card">
    <div class="card-header">
      <h2 class="card-title">
        دفتر تراکنش‌ها <span class="text-muted text-sm">({{ formatNumber(total) }})</span>
      </h2>
    </div>
    <div class="card-body p-0">
      <div v-if="loading" class="card-body"><div class="skeleton skeleton-lg"></div></div>
      <div v-else-if="loadError" class="empty-state">
        <p>{{ loadError }}</p>
        <button class="btn btn-primary" @click="load"><RefreshCw :size="18" />تلاش مجدد</button>
      </div>
      <div v-else-if="items.length === 0" class="empty-state">
        <div class="icon-box"><Inbox :size="26" /></div>
        <p>{{ hasFilters ? 'تراکنشی با این فیلترها پیدا نشد.' : 'هنوز تراکنشی ثبت نشده است.' }}</p>
        <button v-if="!hasFilters" class="btn btn-primary" @click="openCreate('expense')">
          <Plus :size="18" />ثبت اولین تراکنش
        </button>
      </div>
      <template v-else>
        <button
          v-for="item in items"
          :key="item.id"
          type="button"
          class="ledger-row ledger-row-button"
          @click="openEdit(item)"
        >
          <span class="stamp" :class="item.type === 'income' ? 'stamp-income' : 'stamp-expense'">
            <span class="stamp-day">{{ dayOf(item.date) }}</span>
            <span class="stamp-month">{{ monthOf(item.date) }}</span>
          </span>
          <span class="ledger-main">
            <span class="ledger-title text-truncate">{{ item.description || item.category }}</span>
            <span class="ledger-sub text-truncate">{{ item.category }} · {{ item.wallet }}</span>
          </span>
          <span
            class="ledger-amount"
            :class="item.type === 'income' ? 'text-success' : 'text-danger'"
            >{{ item.type === 'income' ? '+' : '-' }}{{ formatNumber(item.amount)
            }}<span class="unit">تومان</span></span
          >
        </button>
      </template>
    </div>
    <div v-if="lastPage > 1" class="card-body d-flex align-center justify-between">
      <button class="btn btn-secondary" :disabled="page <= 1 || loading" @click="page--">
        قبلی
      </button>
      <span class="text-muted text-sm"
        >صفحه {{ formatNumber(page) }} از {{ formatNumber(lastPage) }}</span
      >
      <button class="btn btn-secondary" :disabled="page >= lastPage || loading" @click="page++">
        بعدی
      </button>
    </div>
  </div>

  <div v-if="showModal" class="modal-overlay" @click.self="closeModal">
    <div class="modal">
      <div class="modal-header d-flex align-center justify-between">
        <h2 class="card-title">{{ editingId !== null ? 'ویرایش تراکنش' : 'ثبت تراکنش جدید' }}</h2>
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
      <form @submit.prevent="saveTransaction">
        <div class="modal-body">
          <div v-if="modalError" class="alert alert-danger">{{ modalError }}</div>
          <div class="segmented">
            <button
              type="button"
              class="segmented-item"
              :class="{ 'is-income': form.type === 'income' }"
              @click="setType('income')"
            >
              درآمد
            </button>
            <button
              type="button"
              class="segmented-item"
              :class="{ 'is-expense': form.type === 'expense' }"
              @click="setType('expense')"
            >
              هزینه
            </button>
          </div>
          <div class="form-group">
            <label class="form-label">مبلغ (تومان)</label>
            <MoneyInput v-model="form.amount" required placeholder="۰" />
          </div>
          <div class="form-group">
            <label class="form-label">کیف پول</label>
            <select v-model="form.wallet_id" class="form-control" required>
              <option value="" disabled>انتخاب کنید</option>
              <option v-for="wallet in activeWallets" :key="wallet.id" :value="wallet.id">
                {{ wallet.name }}
              </option>
            </select>
            <p v-if="!activeWallets.length" class="text-muted text-sm">
              ابتدا یک کیف پول بسازید. <RouterLink to="/wallets">ساخت کیف پول</RouterLink>
            </p>
          </div>
          <div class="form-group">
            <label class="form-label">دسته‌بندی</label>
            <select v-model="form.category_id" class="form-control" required>
              <option value="" disabled>انتخاب کنید</option>
              <option v-for="category in typeCategories" :key="category.id" :value="category.id">
                {{ category.name }}
              </option>
            </select>
            <p v-if="!typeCategories.length" class="text-muted text-sm">
              برای این نوع تراکنش دسته‌بندی‌ای وجود ندارد.
              <RouterLink to="/categories">ساخت دسته‌بندی</RouterLink>
            </p>
          </div>
          <div class="form-group">
            <label class="form-label">تاریخ</label>
            <JalaliDatePicker v-model="form.transaction_date" />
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
        </div>
        <div class="modal-footer">
          <button class="btn btn-primary" type="submit" :disabled="saving">
            {{ saving ? 'در حال ذخیره...' : 'ذخیره' }}
          </button>
          <button class="btn btn-secondary" type="button" :disabled="saving" @click="closeModal">
            انصراف
          </button>
          <button
            v-if="editingId !== null"
            class="btn btn-secondary text-danger ms-auto"
            type="button"
            :disabled="saving"
            @click="requestDelete"
          >
            <Trash2 :size="18" />حذف
          </button>
        </div>
      </form>
    </div>
  </div>

  <div v-if="deleteTarget" class="modal-overlay" @click.self="deleting || (deleteTarget = null)">
    <div class="modal">
      <div class="modal-header"><h2 class="card-title">حذف تراکنش</h2></div>
      <div class="modal-body">
        <p>
          تراکنش «{{ deleteTarget.description || deleteTarget.category }}» به مبلغ
          {{ formatMoney(deleteTarget.amount) }} حذف شود؟
        </p>
        <p class="text-danger text-sm">
          با حذف تراکنش، موجودی کیف پول دوباره محاسبه می‌شود و این عملیات غیرقابل بازگشت است.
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
