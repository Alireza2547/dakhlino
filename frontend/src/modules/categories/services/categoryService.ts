import api from '@/services/api'

export type CategoryType = 'income' | 'expense'

export interface CategoryItem {
  id: number
  name: string
  type: CategoryType
  transactions_count?: number
}

export interface CategoryPayload {
  name: string
  type?: CategoryType
}

export default {
  getAll: () => api.get('categories'),
  create: (payload: CategoryPayload) => api.post('categories', payload),
  update: (id: number, payload: CategoryPayload) => api.put(`categories/${id}`, payload),
  delete: (id: number) => api.delete(`categories/${id}`),
}
