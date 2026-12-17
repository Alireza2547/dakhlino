<script setup lang="ts">
import { ref } from 'vue'
import { useRouter, RouterLink } from 'vue-router'
import { Wallet } from 'lucide-vue-next'
import authService from '../services/authService'

const router = useRouter()
const name = ref('')
const email = ref('')
const password = ref('')
const passwordConfirmation = ref('')
const loading = ref(false)
const errorMessage = ref('')

async function submit() {
  errorMessage.value = ''
  if (password.value !== passwordConfirmation.value) {
    errorMessage.value = 'تکرار رمز عبور مطابقت ندارد.'
    return
  }
  loading.value = true
  try {
    await authService.register(name.value, email.value, password.value, passwordConfirmation.value)
    await router.push('/')
  } catch (error: any) {
    const errors = error.response?.data?.errors
    errorMessage.value = errors
      ? Object.values(errors).flat().join('، ')
      : (error.response?.data?.message ?? 'ثبت‌نام انجام نشد.')
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="container d-flex align-center justify-center min-vh-100">
    <div class="card w-100 mw-sm">
      <div class="card-body">
        <div class="text-center mb-3">
          <div class="icon-box"><Wallet :size="28" /></div>
          <h1 class="page-title mt-3">ثبت‌نام در دخلینو</h1>
          <p class="page-description">حساب کاربری خود را ایجاد کنید.</p>
        </div>
        <div v-if="errorMessage" class="alert alert-danger">{{ errorMessage }}</div>
        <form @submit.prevent="submit">
          <div class="form-group">
            <label class="form-label">نام و نام خانوادگی</label>
            <input v-model="name" class="form-control" required maxlength="100" autocomplete="name" placeholder="نام شما"
            />
          </div>
          <div class="form-group">
            <label class="form-label">ایمیل</label>
            <input v-model="email" type="email" class="form-control" required autocomplete="email" placeholder="example@email.com"
            />
          </div>
          <div class="form-group">
            <label class="form-label">رمز عبور</label>
            <input v-model="password" type="password" class="form-control" required minlength="8" autocomplete="new-password" placeholder="حداقل ۸ کاراکتر"
            />
          </div>
          <div class="form-group">
            <label class="form-label">تکرار رمز عبور</label>
            <input v-model="passwordConfirmation" type="password" class="form-control" required autocomplete="new-password" placeholder="تکرار رمز عبور"
            />
          </div>
          <button type="submit" class="btn btn-primary btn-block" :disabled="loading">
            {{ loading ? 'در حال ثبت‌نام...' : 'ایجاد حساب کاربری' }}
          </button>
        </form>
        <p class="text-center mt-3">
          قبلاً ثبت‌نام کرده‌اید؟ <RouterLink to="/login">وارد شوید</RouterLink>
        </p>
      </div>
    </div>
  </div>
</template>
