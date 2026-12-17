<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import {
  Wallet,
  Plus,
  Pencil,
  Trash2,
  X,
  CreditCard,
  Banknote,
  PiggyBank,
  RefreshCw,
  Inbox,
} from 'lucide-vue-next'
import walletService, { type WalletPayload } from '../services/walletService'
import { formatMoney } from '@/utils/format'

interface WalletItem {
  id: number
  name: string
  type: 'cash' | 'bank' | 'savings'
  initial_balance: number
  description: string | null
  is_active: boolean
}

const wallets = ref<WalletItem[]>([])
const loading = ref(true)
const loadError = ref('')
const saving = ref(false)
const deleting = ref(false)
const showModal = ref(false)
const editingId = ref<number | null>(null)
const deleteTarget = ref<WalletItem | null>(null)
const search = ref('')
const modalError = ref('')
const errorMessage = ref('')
const successMessage = ref('')
const form = ref<WalletPayload>({ name: '', type: 'bank', initial_balance: 0, description: '' })

const typeLabels = { cash: 'نقدی', bank: 'حساب بانکی', savings: 'پس‌انداز' }
const typeIcons = { cash: Banknote, bank: CreditCard, savings: PiggyBank }

const filteredWallets = computed(() => {
  const query = search.value.trim().toLowerCase()
  return query
    ? wallets.value.filter((wallet) => wallet.name.toLowerCase().includes(query))
    : wallets.value
})
const totalBalance = computed(() =>
  wallets.value.reduce((sum, wallet) => sum + Number(wallet.initial_balance), 0),
)
const activeWallets = computed(() => wallets.value.filter((wallet) => wallet.is_active).length)

function getErrorMessage(error: any): string {
  if (!error.response)
    return 'ارتباط با سرور برقرار نشد. اتصال اینترنت خود را بررسی کنید و دوباره تلاش کنید.'
  if (error.response.status === 401) return 'نشست شما منقضی شده است. دوباره وارد حساب کاربری شوید.'
  const errors = error.response.data?.errors
  if (error.response.status === 422 && errors) return Object.values(errors).flat().join('، ')
  return error.response.data?.message ?? 'عملیات انجام نشد. لطفاً دوباره تلاش کنید.'
}

function notify(message: string) {
  successMessage.value = message
  setTimeout(() => (successMessage.value = ''), 4000)
}

function resetForm() {
  form.value = { name: '', type: 'bank', initial_balance: 0, description: '' }
}

async function loadWallets() {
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
  editingId.value = null
  modalError.value = ''
  resetForm()
  showModal.value = true
}

function openEdit(wallet: WalletItem) {
  editingId.value = wallet.id
  modalError.value = ''
  form.value = {
    name: wallet.name,
    type: wallet.type,
    initial_balance: wallet.initial_balance,
    description: wallet.description ?? '',
  }
  showModal.value = true
}

function closeModal() {
  if (saving.value) return
  showModal.value = false
  editingId.value = null
}

async function saveWallet() {
  if (saving.value || !form.value.name.trim()) return
  saving.value = true
  modalError.value = ''
  try {
    const data: WalletPayload = {
      name: form.value.name.trim(),
      type: form.value.type,
      description: form.value.description || null,
    }
    if (editingId.value !== null) {
      await walletService.update(editingId.value, data)
      notify('کیف پول با موفقیت ویرایش شد.')
    } else {
      data.initial_balance = Number(form.value.initial_balance || 0)
      await walletService.create(data)
      notify('کیف پول با موفقیت ایجاد شد.')
    }
    showModal.value = false
    resetForm()
    await loadWallets()
  } catch (error: any) {
    modalError.value = getErrorMessage(error)
  } finally {
    saving.value = false
  }
}

async function confirmDelete() {
  if (deleting.value || !deleteTarget.value) return
  const id = deleteTarget.value.id
  deleting.value = true
  errorMessage.value = ''
  try {
    await walletService.delete(id)
    wallets.value = wallets.value.filter((wallet) => wallet.id !== id)
    notify('کیف پول با موفقیت حذف شد.')
  } catch (error: any) {
    errorMessage.value = getErrorMessage(error)
  } finally {
    deleting.value = false
    deleteTarget.value = null
  }
}

onMounted(loadWallets)
</script>

<template>
  <div class="page-header">
    <h1 class="page-title">کیف پول‌ها</h1>
    <p class="page-description">مدیریت حساب‌ها و موجودی‌های مالی</p>
  </div>

  <div class="btn-row mb-4">
    <button class="btn btn-primary" @click="openCreate"><Plus :size="18" />کیف پول جدید</button>
    <button class="btn btn-secondary" :disabled="loading" @click="loadWallets">
      <RefreshCw :size="18" />بروزرسانی
    </button>
  </div>

  <div v-if="errorMessage" class="alert alert-danger">{{ errorMessage }}</div>
  <div v-if="successMessage" class="alert alert-success">{{ successMessage }}</div>

  <template v-if="loading">
    <div class="grid grid-3 mb-4">
      <div v-for="n in 3" :key="n" class="skeleton"></div>
    </div>
    <div class="skeleton skeleton-lg"></div>
  </template>

  <div v-else-if="loadError" class="card">
    <div class="card-body empty-state">
      <p>{{ loadError }}</p>
      <button class="btn btn-primary" @click="loadWallets">
        <RefreshCw :size="18" />تلاش مجدد
      </button>
    </div>
  </div>

  <template v-else>
    <div class="grid grid-3 mb-4">
      <div class="card card-primary">
        <div class="card-body">
          <div class="stat-label">مجموع موجودی اولیه</div>
          <div class="stat-value">{{ formatMoney(totalBalance) }}</div>
        </div>
      </div>
      <div class="card">
        <div class="card-body">
          <div class="d-flex align-center gap-2">
            <div class="icon-box icon-box-sm"><CreditCard :size="20" /></div>
            <span class="stat-label">تعداد کیف پول‌ها</span>
          </div>
          <div class="stat-value">{{ wallets.length.toLocaleString('fa-IR') }}</div>
        </div>
      </div>
      <div class="card">
        <div class="card-body">
          <div class="d-flex align-center gap-2">
            <div class="icon-box icon-box-sm icon-box-success"><Banknote :size="20" /></div>
            <span class="stat-label">کیف پول‌های فعال</span>
          </div>
          <div class="stat-value">{{ activeWallets.toLocaleString('fa-IR') }}</div>
        </div>
      </div>
    </div>

    <div class="card">
      <div class="card-header">
        <h2 class="card-title mb-3">لیست کیف پول‌ها</h2>
        <input
          v-if="wallets.length"
          v-model="search"
          class="form-control"
          placeholder="جستجوی کیف پول..."
        />
      </div>
      <div class="card-body p-0">
        <div v-if="filteredWallets.length === 0" class="empty-state">
          <div class="icon-box"><component :is="search ? Inbox : Wallet" :size="28" /></div>
          <p>{{ search ? 'کیف پولی با این نام پیدا نشد.' : 'هنوز کیف پولی ایجاد نکرده‌اید.' }}</p>
          <button v-if="!search" class="btn btn-primary" @click="openCreate">
            <Plus :size="18" />ایجاد اولین کیف پول
          </button>
        </div>
        <div v-for="wallet in filteredWallets" :key="wallet.id" class="list-item">
          <div class="icon-box icon-box-sm">
            <component :is="typeIcons[wallet.type]" :size="18" />
          </div>
          <div class="flex-1">
            <div class="fw-bold text-truncate">{{ wallet.name }}</div>
            <div class="text-muted text-sm text-truncate">
              {{ typeLabels[wallet.type]
              }}<template v-if="wallet.description"> · {{ wallet.description }}</template>
            </div>
            <div class="d-flex align-center gap-2 mt-3">
              <span class="fw-bold">{{ formatMoney(Number(wallet.initial_balance)) }}</span>
              <span :class="wallet.is_active ? 'badge badge-success' : 'badge badge-secondary'">{{
                wallet.is_active ? 'فعال' : 'غیرفعال'
              }}</span>
            </div>
          </div>
          <div class="d-flex gap-2">
            <button
              class="btn btn-outline btn-icon"
              title="ویرایش"
              aria-label="ویرایش"
              @click="openEdit(wallet)"
            >
              <Pencil :size="18" />
            </button>
            <button
              class="btn btn-danger btn-icon"
              title="حذف"
              aria-label="حذف"
              @click="deleteTarget = wallet"
            >
              <Trash2 :size="18" />
            </button>
          </div>
        </div>
      </div>
    </div>
  </template>

  <div v-if="showModal" class="modal-overlay" @click.self="closeModal">
    <div class="modal">
      <div class="modal-header d-flex align-center justify-between">
        <h2 class="card-title">
          {{ editingId !== null ? 'ویرایش کیف پول' : 'ایجاد کیف پول جدید' }}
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
            <input
              v-model.number="form.initial_balance"
              class="form-control"
              type="number"
              min="0"
              inputmode="numeric"
              :disabled="editingId !== null"
            />
            <p v-if="editingId !== null" class="text-muted text-sm">
              موجودی اولیه پس از ایجاد کیف پول قابل ویرایش نیست.
            </p>
          </div>
          <div class="form-group">
            <label class="form-label">توضیحات (اختیاری)</label>
            <textarea
              v-model="form.description"
              class="form-control"
              rows="3"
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
