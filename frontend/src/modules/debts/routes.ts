import type { RouteRecordRaw } from 'vue-router'

const debtRoutes: RouteRecordRaw[] = [
  { path: 'debts', name: 'debts', component: () => import('./pages/DebtsPage.vue') },
]

export default debtRoutes
