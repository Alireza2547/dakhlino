import type { RouteRecordRaw } from 'vue-router'

const transferRoutes: RouteRecordRaw[] = [
  { path: 'transfers', name: 'transfers', component: () => import('./pages/TransfersPage.vue') },
]

export default transferRoutes