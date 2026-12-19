<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import {
  Plus,
  Trash2,
  X,
  RefreshCw,
  Landmark,
  Banknote,
  PiggyBank,
  CreditCard,
} from 'lucide-vue-next'
import walletService, { type WalletPayload } from '../services/walletService'
import MoneyInput from '@/components/MoneyInput.vue'
import { formatMoney, formatNumber } from '@/utils/format'
import { getErrorMessage } from '@/utils/error'
import { RouterLink } from 'vue-router'

type WalletType = 'cash' | 'bank' | 'savings'

interface WalletItem {
  id: number
  name: string
  type: WalletType
  initial_balance: number
  balance: number
  description: string | null
  is_active: boolean
  transactions_count: number
}

interface FormState {
  name: string
  type: WalletType
  initial_balance: number | ''
  description: string
  is_active: boolean
}

const wallets = ref<WalletItem[]>([])
const loading = ref(true)
const loadError = ref('')
const search = ref('')
const saving = ref(false)
const deleting = ref(false)
const showModal = ref(false)
const editingItem = ref<WalletItem | null>(null)
const deleteTarget = ref<WalletItem | null>(null)
const modalError = ref('')
const errorMessage = ref('')
const successMessage = ref('')
const form = ref<FormState>(blankForm())

const typeLabels: Record<WalletType, string> = {
  cash: 'نقدی',
  bank: 'حساب بانکی',
  savings: 'پس‌انداز',
}
const typeIcons = { cash: Banknote, bank: CreditCard, savings: PiggyBank }

const filtered = computed(() => {
  const query = search.value.trim().toLowerCase()
  return query
    ? wallets.value.filter((wallet) => wallet.name.toLowerCase().includes(query))
    : wallets.value
})
const totalBalance = computed(() =>
  wallets.value
    .filter((wallet) => wallet.is_active)
    .reduce((sum, wallet) => sum + Number(wallet.balance), 0),
)
const usedCount = computed(() => Number(editingItem.value?.transactions_count ?? 0))

function blankForm(): FormState {
  return { name: '', type: 'bank', initial_balance: '', description: '', is_active: true }
}

function notify(message: string) {
  successMessage.value = message
  setTimeout(() => (successMessage.value = ''), 4000)
}

async function load() {
  loading.value = true
  loadError.value = ''
  try {
    const response = await walletService.getAll()
    wallets.value = response.data.data ?? response.data
  } catch (error: any) {
    loadError.value = getErrorMessage(error)
  } finally {
    loading.value = false
  }
}

function openCreate() {
  editingItem.value = null
  modalError.value = ''
  form.value = blankForm()
  showModal.value = true
}

function openEdit(wallet: WalletItem) {
  editingItem.value = wallet
  modalError.value = ''
  form.value = {
    name: wallet.name,
    type: wallet.type,
    initial_balance: Number(wallet.initial_balance),
    description: wallet.description ?? '',
    is_active: wallet.is_active,
  }
  showModal.value = true
}

function closeModal() {
  if (saving.value) return
  showModal.value = false
  editingItem.value = null
}

function requestDelete() {
  deleteTarget.value = editingItem.value
  showModal.value = false
}

async function saveWallet() {
  if (saving.value || !form.value.name.trim()) return
  saving.value = true
  modalError.value = ''
  try {
    const payload: WalletPayload = {
      name: form.value.name.trim(),
      type: form.value.type,
      description: form.value.description.trim() || null,
    }
    if (editingItem.value) {
      payload.is_active = form.value.is_active
      await walletService.update(editingItem.value.id, payload)
      notify('کیف پول با موفقیت ویرایش شد.')
    } else {
      payload.initial_balance = Number(form.value.initial_balance || 0)
      await walletService.create(payload)
      notify('کیف پول با موفقیت ایجاد شد.')
    }
    showModal.value = false
    editingItem.value = null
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
    await walletService.delete(deleteTarget.value.id)
    notify('کیف پول با موفقیت حذف شد.')
    await load()
  } catch (error: any) {
    errorMessage.value = getErrorMessage(error)
  } finally {
    deleting.value = false
    deleteTarget.value = null
  }
}

onMounted(load)
</script>

<template>
  <div class="page-header">
    <h1 class="page-title">کیف پول‌ها</h1>
    <p class="page-description">برای ویرایش، غیرفعال‌سازی یا حذف روی هر کیف پول بزنید.</p>
  </div>

  <div class="btn-row mb-4">
    <button class="btn btn-primary" @click="openCreate"><Plus :size="18" />کیف پول جدید</button>
    <RouterLink to="/transfers?new=1" class="btn btn-secondary"
      ><ArrowLeftRight :size="18" />انتقال بین کیف پول‌ها</RouterLink
    >
  </div>

  <div v-if="errorMessage" class="alert alert-danger">{{ errorMessage }}</div>
  <div v-if="successMessage" class="alert alert-success">{{ successMessage }}</div>

  <div v-if="!loading && !loadError && wallets.length" class="card card-primary mb-4">
    <div class="card-body">
      <div class="stat-label">مجموع موجودی کیف پول‌های فعال</div>
      <div class="stat-value">{{ formatMoney(totalBalance) }}</div>
    </div>
  </div>

  <div class="card">
    <div v-if="wallets.length > 5" class="card-body">
      <input v-model="search" class="form-control" placeholder="جستجوی کیف پول..." />
    </div>
    <div class="card-body p-0">
      <div v-if="loading" class="card-body"><div class="skeleton skeleton-lg"></div></div>
      <div v-else-if="loadError" class="empty-state">
        <p>{{ loadError }}</p>
        <button class="btn btn-primary" @click="load"><RefreshCw :size="18" />تلاش مجدد</button>
      </div>
      <div v-else-if="filtered.length === 0" class="empty-state">
        <div class="icon-box"><Landmark :size="26" /></div>
        <p>{{ search ? 'کیف پولی با این نام پیدا نشد.' : 'هنوز کیف پولی ایجاد نکرده‌اید.' }}</p>
        <button v-if="!search" class="btn btn-primary" @click="openCreate">
          <Plus :size="18" />ایجاد اولین کیف پول
        </button>
      </div>
      <template v-else>
        <button
          v-for="wallet in filtered"
          :key="wallet.id"
          type="button"
          class="ledger-row ledger-row-button"
          :class="{ 'ledger-row-muted': !wallet.is_active }"
          @click="openEdit(wallet)"
        >
          <span class="icon-box icon-box-sm"
            ><component :is="typeIcons[wallet.type]" :size="18"
          /></span>
          <span class="ledger-main">
            <span class="ledger-title text-truncate">{{ wallet.name }}</span>
            <span class="ledger-sub text-truncate"
              >{{ typeLabels[wallet.type]
              }}<template v-if="!wallet.is_active"> · غیرفعال</template></span
            >
          </span>
          <span class="ledger-amount" :class="{ 'text-danger': wallet.balance < 0 }"
            >{{ formatNumber(wallet.balance) }}<span class="unit">تومان</span></span
          >
        </button>
      </template>
    </div>
  </div>

  <div v-if="showModal" class="modal-overlay" @click.self="closeModal">
    <div class="modal">
      <div class="modal-header d-flex align-center justify-between">
        <h2 class="card-title">{{ editingItem ? 'ویرایش کیف پول' : 'ایجاد کیف پول جدید' }}</h2>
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
      <form @submit.prevent="saveWallet">
        <div class="modal-body">
          <div v-if="modalError" class="alert alert-danger">{{ modalError }}</div>
          <div class="form-group">
            <label class="form-label">نام کیف پول</label>
            <input
              v-model="form.name"
              class="form-control"
              required
              maxlength="100"
              placeholder="مثلاً حساب بانک ملت"
            />
          </div>
          <div class="form-group">
            <label class="form-label">نوع کیف پول</label>
            <select v-model="form.type" class="form-control">
              <option value="bank">حساب بانکی</option>
              <option value="cash">نقدی</option>
              <option value="savings">پس‌انداز</option>
            </select>
          </div>
          <div class="form-group">
            <label class="form-label">موجودی اولیه (تومان)</label>
            <MoneyInput
              v-model="form.initial_balance"
              :disabled="editingItem !== null"
              placeholder="۰"
            />
            <p v-if="editingItem" class="text-muted text-sm">
              موجودی اولیه پس از ایجاد قابل ویرایش نیست. موجودی فعلی:
              {{ formatMoney(editingItem.balance) }}
            </p>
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
          <div v-if="editingItem" class="form-group">
            <label class="form-check"
              ><input v-model="form.is_active" type="checkbox" />کیف پول فعال باشد</label
            >
            <p class="text-muted text-sm">
              کیف پول غیرفعال در ثبت تراکنش و موجودی کل داشبورد نمایش داده نمی‌شود.
            </p>
          </div>
          <p v-if="editingItem && usedCount > 0" class="text-muted text-sm">
            این کیف پول {{ formatNumber(usedCount) }} تراکنش دارد و حذف نمی‌شود. اگر دیگر از آن
            استفاده نمی‌کنید، غیرفعالش کنید.
          </p>
        </div>
        <div class="modal-footer">
          <button class="btn btn-primary" type="submit" :disabled="saving">
            {{ saving ? 'در حال ذخیره...' : 'ذخیره' }}
          </button>
          <button class="btn btn-secondary" type="button" :disabled="saving" @click="closeModal">
            انصراف
          </button>
          <button
            v-if="editingItem && usedCount === 0"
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
      <div class="modal-header"><h2 class="card-title">حذف کیف پول</h2></div>
      <div class="modal-body">
        <p>کیف پول «{{ deleteTarget.name }}» حذف شود؟</p>
        <p class="text-danger text-sm">این عملیات غیرقابل بازگشت است.</p>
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
