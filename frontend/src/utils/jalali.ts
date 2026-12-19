import { toJalaali, toGregorian, jalaaliMonthLength } from 'jalaali-js'

export const jalaliMonths = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
]

const pad = (value: number) => String(value).padStart(2, '0')
const iso = ({ gy, gm, gd }: { gy: number; gm: number; gd: number }) =>
  `${gy}-${pad(gm)}-${pad(gd)}`

function current() {
  const now = new Date()
  return toJalaali(now.getFullYear(), now.getMonth() + 1, now.getDate())
}

function shiftMonth(jy: number, jm: number, offset: number) {
  let year = jy
  let month = jm + offset
  while (month < 1) {
    month += 12
    year--
  }
  while (month > 12) {
    month -= 12
    year++
  }
  return { year, month }
}

export function monthRange(offset = 0) {
  const { jy, jm } = current()
  const { year, month } = shiftMonth(jy, jm, offset)
  return {
    from: iso(toGregorian(year, month, 1)),
    to: iso(toGregorian(year, month, jaalaaliLength(year, month))),
  }
}

export function lastMonthsRange(count: number) {
  return { from: monthRange(-(count - 1)).from, to: monthRange(0).to }
}

export function yearRange() {
  const { jy } = current()
  return { from: iso(toGregorian(jy, 1, 1)), to: iso(toGregorian(jy, 12, jaalaaliLength(jy, 12))) }
}

export function faYear(year: number) {
  return year.toLocaleString('fa-IR', { useGrouping: false })
}

function jaalaaliLength(year: number, month: number) {
  return jalaaliMonthLength(year, month)
}
