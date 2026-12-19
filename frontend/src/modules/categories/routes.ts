import type { RouteRecordRaw } from 'vue-router'

const categoryRoutes: RouteRecordRaw[] = [
  { path: 'categories', name: 'categories', component: () => import('./pages/CategoriesPage.vue') },
]

export default categoryRoutes
