<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { Plus, Trash2, X, RefreshCw, Tags } from 'lucide-vue-next'
import categoryService, { type CategoryItem, type CategoryType } from '../services/categoryService'
import { formatNumber } from '@/utils/format'
import { getErrorMessage } from '@/utils/error'

const items = ref<CategoryItem[]>([])
const loading = ref(true)
const loadError = ref('')
const activeType = ref<CategoryType>('expense')
const saving = ref(false)
const deleting = ref(false)
const showModal = ref(false)
const editingItem = ref<CategoryItem | null>(null)
const deleteTarget = ref<CategoryItem | null>(null)
const modalError = ref('')
const errorMessage = ref('')
const successMessage = ref('')
const form = ref<{ type: CategoryType; name: string }>({ type: 'expense', name: '' })

const typeLabels: Record<CategoryType, string> = { income: 'درآمد', expense: 'هزینه' }
const filtered = computed(() => items.value.filter((item) => item.type === activeType.value))
const countOf = (type: CategoryType) => items.value.filter((item) => item.type === type).length
const usedCount = computed(() => Number(editingItem.value?.transactions_count ?? 0))

function notify(message: string) {
  successMessage.value = message
  setTimeout(() => (successMessage.value = ''), 4000)
}

async function load() {
  loading.value = true
  loadError.value = ''
  try {
    const response = await categoryService.getAll()
    items.value = response.data.data ?? response.data
  } catch (error: any) {
    loadError.value = getErrorMessage(error)
  } finally {
    loading.value = false
  }
}

function openCreate() {
  editingItem.value = null
  modalError.value = ''
  form.value = { type: activeType.value, name: '' }
  showModal.value = true
}

function openEdit(item: CategoryItem) {
  editingItem.value = item
  modalError.value = ''
  form.value = { type: item.type, name: item.name }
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

async function saveCategory() {
  if (saving.value || !form.value.name.trim()) return
  saving.value = true
  modalError.value = ''
  try {
    const name = form.value.name.trim()
    if (editingItem.value) {
      await categoryService.update(editingItem.value.id, { name })
      notify('دسته‌بندی با موفقیت ویرایش شد.')
    } else {
      await categoryService.create({ name, type: form.value.type })
      activeType.value = form.value.type
      notify('دسته‌بندی با موفقیت ایجاد شد.')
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
    await categoryService.delete(deleteTarget.value.id)
    notify('دسته‌بندی با موفقیت حذف شد.')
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
    <h1 class="page-title">دسته‌بندی‌ها</h1>
    <p class="page-description">برای ویرایش یا حذف روی هر دسته‌بندی بزنید.</p>
  </div>

  <div class="btn-row mb-4">
    <button class="btn btn-primary" @click="openCreate"><Plus :size="18" />دسته‌بندی جدید</button>
  </div>

  <div v-if="errorMessage" class="alert alert-danger">{{ errorMessage }}</div>
  <div v-if="successMessage" class="alert alert-success">{{ successMessage }}</div>

  <div class="card">
    <div class="card-body">
      <div class="segmented mb-0">
        <button
          type="button"
          class="segmented-item"
          :class="{ 'is-expense': activeType === 'expense' }"
          @click="activeType = 'expense'"
        >
          هزینه‌ها ({{ formatNumber(countOf('expense')) }})
        </button>
        <button
          type="button"
          class="segmented-item"
          :class="{ 'is-income': activeType === 'income' }"
          @click="activeType = 'income'"
        >
          درآمدها ({{ formatNumber(countOf('income')) }})
        </button>
      </div>
    </div>
    <div class="card-body p-0">
      <div v-if="loading" class="card-body"><div class="skeleton skeleton-lg"></div></div>
      <div v-else-if="loadError" class="empty-state">
        <p>{{ loadError }}</p>
        <button class="btn btn-primary" @click="load"><RefreshCw :size="18" />تلاش مجدد</button>
      </div>
      <div v-else-if="filtered.length === 0" class="empty-state">
        <div class="icon-box"><Tags :size="26" /></div>
        <p>هنوز دسته‌بندی {{ typeLabels[activeType] }} ندارید.</p>
        <button class="btn btn-primary" @click="openCreate">
          <Plus :size="18" />ساخت دسته‌بندی
        </button>
      </div>
      <template v-else>
        <button
          v-for="item in filtered"
          :key="item.id"
          type="button"
          class="ledger-row ledger-row-button"
          @click="openEdit(item)"
        >
          <span
            class="icon-box icon-box-sm"
            :class="item.type === 'income' ? 'icon-box-success' : 'icon-box-danger'"
            ><Tags :size="18"
          /></span>
          <span class="ledger-main">
            <span class="ledger-title text-truncate">{{ item.name }}</span>
            <span class="ledger-sub">{{
              item.transactions_count
                ? formatNumber(Number(item.transactions_count)) + ' تراکنش'
                : 'بدون تراکنش'
            }}</span>
          </span>
        </button>
      </template>
    </div>
  </div>

  <div v-if="showModal" class="modal-overlay" @click.self="closeModal">
    <div class="modal">
      <div class="modal-header d-flex align-center justify-between">
        <h2 class="card-title">{{ editingItem ? 'ویرایش دسته‌بندی' : 'دسته‌بندی جدید' }}</h2>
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
      <form @submit.prevent="saveCategory">
        <div class="modal-body">
          <div v-if="modalError" class="alert alert-danger">{{ modalError }}</div>
          <div v-if="!editingItem" class="segmented">
            <button
              type="button"
              class="segmented-item"
              :class="{ 'is-expense': form.type === 'expense' }"
              @click="form.type = 'expense'"
            >
              هزینه
            </button>
            <button
              type="button"
              class="segmented-item"
              :class="{ 'is-income': form.type === 'income' }"
              @click="form.type = 'income'"
            >
              درآمد
            </button>
          </div>
          <p v-else class="text-muted text-sm">
            نوع دسته‌بندی ({{ typeLabels[form.type] }}) پس از ساخت قابل تغییر نیست.
          </p>
          <div class="form-group">
            <label class="form-label">نام دسته‌بندی</label>
            <input
              v-model="form.name"
              class="form-control"
              required
              maxlength="100"
              :placeholder="form.type === 'income' ? 'مثلاً حقوق' : 'مثلاً خوراک'"
            />
          </div>
          <p v-if="editingItem && usedCount > 0" class="text-muted text-sm">
            این دسته‌بندی در {{ formatNumber(usedCount) }} تراکنش استفاده شده و حذف نمی‌شود.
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
      <div class="modal-header"><h2 class="card-title">حذف دسته‌بندی</h2></div>
      <div class="modal-body">
        <p>دسته‌بندی «{{ deleteTarget.name }}» حذف شود؟</p>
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
