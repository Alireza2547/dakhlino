import type { RouteRecordRaw } from 'vue-router'

const walletRoutes: RouteRecordRaw[] = [
  { path: 'wallets', name: 'wallets', component: () => import('./pages/WalletsPage.vue') },
]

export default walletRoutes
