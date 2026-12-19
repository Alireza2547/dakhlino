import api from '@/services/api'

export interface TransferItem {
  id: number
  from_wallet_id: number
  to_wallet_id: number
  from_wallet: string
  to_wallet: string
  amount: number
  description: string | null
  date: string
}

export interface TransferPayload {
  from_wallet_id: number
  to_wallet_id: number
  amount: number
  description: string | null
  transfer_date: string
}

export default {
  getAll: (params: { page?: number }) => api.get('transfers', { params }),
  create: (payload: TransferPayload) => api.post('transfers', payload),
  update: (id: number, payload: TransferPayload) => api.put(`transfers/${id}`, payload),
  delete: (id: number) => api.delete(`transfers/${id}`),
}