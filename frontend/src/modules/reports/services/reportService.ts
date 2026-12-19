import api from '@/services/api'

export interface CategoryTotal {
  id: number
  name: string
  total: number
  count: number
}

export interface MonthTotal {
  year: number
  month: number
  income: number
  expense: number
}

export interface ReportData {
  totals: { income: number; expense: number; net: number; count: number }
  income_categories: CategoryTotal[]
  expense_categories: CategoryTotal[]
  months: MonthTotal[]
}

export interface ReportParams {
  from: string
  to: string
  wallet_id?: number | string
}

export default {
  summary: (params: ReportParams) => api.get<ReportData>('reports/summary', { params }),
}
