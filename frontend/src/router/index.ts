import { createRouter, createWebHistory } from 'vue-router'
import AppLayout from '@/layouts/AppLayout.vue'
import authRoutes from '@/modules/auth/routes'
import walletRoutes from '@/modules/wallets/routes'
import transactionRoutes from '@/modules/transactions/routes'
import categoryRoutes from '@/modules/categories/routes.ts'
import reportRoutes from '@/modules/reports/routes.ts'
import transferRoutes from '@/modules/transfers/routes.ts'
import debtRoutes from '@/modules/debts/routes.ts'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    ...authRoutes,
    {
      path: '/',
      component: AppLayout,
      meta: { requiresAuth: true },
      children: [
        {
          path: '',
          name: 'dashboard',
          component: () => import('@/modules/dashboard/pages/Dashboard.vue'),
        },
        ...walletRoutes,
        ...transactionRoutes,
        ...categoryRoutes,
        ...reportRoutes,
        ...transferRoutes,
        ...debtRoutes,
      ],
    },
    { path: '/:pathMatch(.*)*', redirect: '/' },
  ],
})

router.beforeEach((to) => {
  const token = localStorage.getItem('token')
  if (to.meta.requiresAuth && !token) return '/login'
  if ((to.path === '/login' || to.path === '/register') && token) return '/'
})

export default router
