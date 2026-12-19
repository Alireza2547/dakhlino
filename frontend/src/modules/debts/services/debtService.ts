import api from '@/services/api'

export type DebtKind = 'payable' | 'receivable'
export type DebtStatus = 'active' | 'overdue' | 'settled'
export type InstallmentStatus = 'paid' | 'partial' | 'overdue' | 'pending'

export interface DebtInstallment {
  id: number
  number: number
  amount: number
  paid_amount: number
  due_date: string
  status: InstallmentStatus
}

export interface DebtPaymentItem {
  id: number
  amount: number
  paid_at: string
  note: string | null
  wallet: string | null
}

export interface DebtItem {
  id: number
  kind: DebtKind
  title: string
  party: string
  total_amount: number
  paid_amount: number
  remaining: number
  status: DebtStatus
  start_date: string
  due_date: string | null
  description: string | null
  next_due: { date: string; amount: number } | null
  installments: DebtInstallment[]
  payments: DebtPaymentItem[]
}

export interface DebtSummary {
  payable_remaining: number
  receivable_remaining: number
  overdue_count: number
}

export interface DebtPayload {
  kind?: DebtKind
  title: string
  party: string
  total_amount?: number
  initial_paid?: number
  start_date?: string
  due_date?: string | null
  installment_count?: number
  first_due_date?: string
  description: string | null
}

export interface PaymentPayload {
  amount: number
  paid_at: string
  wallet_id: number | null
  note: string | null
}

export default {
  getAll: (kind?: DebtKind) => api.get('debts', { params: { kind } }),
  create: (payload: DebtPayload) => api.post('debts', payload),
  update: (id: number, payload: DebtPayload) => api.put(`debts/${id}`, payload),
  delete: (id: number) => api.delete(`debts/${id}`),
  addPayment: (id: number, payload: PaymentPayload) => api.post(`debts/${id}/payments`, payload),
  deletePayment: (id: number, paymentId: number) => api.delete(`debts/${id}/payments/${paymentId}`),
}
