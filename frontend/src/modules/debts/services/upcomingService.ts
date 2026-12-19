import api from '@/services/api'

export interface UpcomingDue {
  debt_id: number
  kind: 'payable' | 'receivable'
  title: string
  party: string
  date: string
  amount: number
  installment: number | null
  installments_total: number
  days_left: number
}

export interface UpcomingData {
  days: number
  data: UpcomingDue[]
  summary: {
    payable_total: number
    receivable_total: number
    overdue_count: number
  }
}

export default {
  async get(days = 7) {
    const { data } = await api.get<UpcomingData>('debts/upcoming', { params: { days } })
    return data
  },
}
