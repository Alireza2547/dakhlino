<script setup lang="ts">
import { RouterLink, RouterView, useRouter } from 'vue-router'
import {
  LayoutDashboard,
  ArrowLeftRight,
  Landmark,
  Tags,
  BarChart3,
  LogOut,
  HandCoins,
} from 'lucide-vue-next'
import authService from '@/modules/auth/services/authService'

const router = useRouter()

const items = [
  { to: '/', label: 'داشبورد', icon: LayoutDashboard },
  { to: '/transactions', label: 'تراکنش‌ها', icon: ArrowLeftRight },
  { to: '/wallets', label: 'کیف پول‌ها', icon: Landmark },
  { to: '/debts', label: 'بدهی و طلب', icon: HandCoins },
  { to: '/categories', label: 'دسته‌ها', icon: Tags },
  { to: '/reports', label: 'گزارش‌ها', icon: BarChart3 },
]

async function logout() {
  try {
    await authService.logout()
  } finally {
    await router.push('/login')
  }
}
</script>

<template>
  <div>
    <aside class="sidebar">
      <div class="brand"><span class="brand-mark">د</span>دخلینو</div>
      <nav class="sidebar-nav">
        <RouterLink
          v-for="item in items"
          :key="item.to"
          :to="item.to"
          class="nav-link"
          exact-active-class="active"
          ><component :is="item.icon" :size="20" />{{ item.label }}</RouterLink
        >
      </nav>
      <button class="btn btn-secondary btn-block" @click="logout">
        <LogOut :size="18" />خروج از حساب
      </button>
    </aside>

    <header class="topbar">
      <div class="brand"><span class="brand-mark">د</span>دخلینو</div>
      <button class="btn btn-secondary btn-icon" aria-label="خروج از حساب" @click="logout">
        <LogOut :size="18" />
      </button>
    </header>

    <main class="app-content">
      <div class="container"><RouterView /></div>
    </main>

    <nav class="bottom-nav">
      <RouterLink
        v-for="item in items"
        :key="item.to"
        :to="item.to"
        class="nav-link"
        exact-active-class="active"
        ><component :is="item.icon" :size="22" />{{ item.label }}</RouterLink
      >
    </nav>
  </div>
</template>
