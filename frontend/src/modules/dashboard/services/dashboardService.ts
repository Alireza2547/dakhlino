import api from '@/services/api'

export interface DashboardWallet {
  id: number
  name: string
  type: string
  balance: number
}

export interface DashboardTransaction {
  id: number
  type: 'income' | 'expense'
  amount: number
  description: string | null
  category: string
  wallet: string
  date: string
}

export interface DashboardData {
  total_balance: number
  month_income: number
  month_expense: number
  wallets: DashboardWallet[]
  recent_transactions: DashboardTransaction[]
}

export default {
  async get() {
    const { data } = await api.get<DashboardData>('/dashboard')
    return data
  },
}
