import api from '@/services/api'

export interface CategoryItem {
  id: number
  name: string
  type: 'income' | 'expense'
}

export default {
  getAll: () => api.get('categories'),
}
