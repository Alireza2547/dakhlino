<script setup lang="ts">
import { ref } from 'vue'
import { useRouter, RouterLink } from 'vue-router'
import { Wallet } from 'lucide-vue-next'
import authService from '../services/authService'

const router = useRouter()
const email = ref('')
const password = ref('')
const loading = ref(false)
const errorMessage = ref('')

async function submit() {
  loading.value = true
  errorMessage.value = ''
  try {
    await authService.login(email.value, password.value)
    await router.push('/')
  } catch (error: any) {
    errorMessage.value = error.response?.data?.message ?? 'ورود انجام نشد.'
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
          <h1 class="page-title mt-3">ورود به دخلینو</h1>
          <p class="page-description">برای ورود اطلاعات حساب خود را وارد کنید.</p>
        </div>
        <div v-if="errorMessage" class="alert alert-danger">{{ errorMessage }}</div>
        <form @submit.prevent="submit">
          <div class="form-group">
            <label class="form-label">ایمیل</label>
            <input v-model="email" type="email" class="form-control" required autocomplete="email" placeholder="example@email.com"
            />
          </div>
          <div class="form-group">
            <label class="form-label">رمز عبور</label>
            <input v-model="password" type="password" class="form-control" required autocomplete="current-password" placeholder="رمز عبور"
            />
          </div>
          <button type="submit" class="btn btn-primary btn-block" :disabled="loading">
            {{ loading ? 'در حال ورود...' : 'ورود به حساب' }}
          </button>
        </form>
        <p class="text-center mt-3">
          حساب کاربری ندارید؟ <RouterLink to="/register">ثبت‌نام کنید</RouterLink>
        </p>
      </div>
    </div>
  </div>
</template>
