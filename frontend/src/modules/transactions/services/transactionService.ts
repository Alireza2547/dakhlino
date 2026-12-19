import api from '@/services/api'

export type TransactionType = 'income' | 'expense'

export interface TransactionItem {
  id: number
  type: TransactionType
  amount: number
  description: string | null
  wallet_id: number
  category_id: number
  wallet: string
  category: string
  date: string
}

export interface TransactionPayload {
  type: TransactionType
  amount: number
  wallet_id: number
  category_id: number
  description: string | null
  transaction_date: string
}

export interface TransactionFilters {
  page?: number
  type?: string
  wallet_id?: number | string
  search?: string
  from?: string
  to?: string
}

export default {
  getAll: (params: TransactionFilters) => api.get('transactions', { params }),
  create: (payload: TransactionPayload) => api.post('transactions', payload),
  update: (id: number, payload: TransactionPayload) => api.put(`transactions/${id}`, payload),
  delete: (id: number) => api.delete(`transactions/${id}`),
}
