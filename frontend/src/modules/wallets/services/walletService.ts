import api from '@/services/api'

export interface WalletPayload {
  name: string
  type: 'cash' | 'bank' | 'savings'
  initial_balance?: number
  description?: string | null
  is_active?: boolean
}

export default {
  getAll: () => api.get('wallets'),
  create: (payload: WalletPayload) => api.post('wallets', payload),
  update: (id: number, payload: WalletPayload) => api.put(`wallets/${id}`, payload),
  delete: (id: number) => api.delete(`wallets/${id}`),
}
