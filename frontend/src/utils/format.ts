const locale = 'fa-IR-u-ca-persian'
const toDate = (value: string) => new Date(value + 'T00:00:00')

export function formatNumber(value: number) {
  return value.toLocaleString('fa-IR')
}

export function formatMoney(value: number) {
  return formatNumber(value) + ' تومان'
}

export function formatDate(value: string) {
  return toDate(value).toLocaleDateString(locale, {
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  })
}

export function dayOf(value: string) {
  return toDate(value).toLocaleDateString(locale, { day: 'numeric' })
}

export function monthOf(value: string) {
  return toDate(value).toLocaleDateString(locale, { month: 'long' })
}
