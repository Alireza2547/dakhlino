import type { RouteRecordRaw } from 'vue-router'

const transactionRoutes: RouteRecordRaw[] = [
  {
    path: 'transactions',
    name: 'transactions',
    component: () => import('./pages/TransactionsPage.vue'),
  },
]

export default transactionRoutes
