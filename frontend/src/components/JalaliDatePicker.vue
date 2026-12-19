<script setup lang="ts">
import { computed, ref } from 'vue'
import { CalendarDays, ChevronRight, ChevronLeft } from 'lucide-vue-next'
import { toJalaali, toGregorian, jalaaliMonthLength } from 'jalaali-js'

const props = defineProps<{ clearable?: boolean; placeholder?: string }>()
const model = defineModel<string>({ required: true })
const open = ref(false)

const months = [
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
const weekDays = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج']

const pad = (value: number) => String(value).padStart(2, '0')
const fa = (value: number | string) =>
  String(value).replace(/\d/g, (digit) => '۰۱۲۳۴۵۶۷۸۹'[Number(digit)])
const todayIso = () => new Date().toLocaleDateString('en-CA')

function parse(value: string) {
  const [gy, gm, gd] = value.split('-').map(Number)
  return toJalaali(gy, gm, gd)
}

const today = parse(todayIso())
const selected = computed(() => parse(model.value || todayIso()))
const view = ref({ jy: selected.value.jy, jm: selected.value.jm })

const display = computed(() =>
  model.value
    ? fa(`${selected.value.jy}/${pad(selected.value.jm)}/${pad(selected.value.jd)}`)
    : (props.placeholder ?? 'انتخاب تاریخ'),
)

const cells = computed(() => {
  const { gy, gm, gd } = toGregorian(view.value.jy, view.value.jm, 1)
  const offset = (new Date(gy, gm - 1, gd).getDay() + 1) % 7
  const length = jalaaliMonthLength(view.value.jy, view.value.jm)
  return [...Array<null>(offset).fill(null), ...Array.from({ length }, (_, index) => index + 1)]
})

const isSelected = (day: number) =>
  !!model.value &&
  selected.value.jy === view.value.jy &&
  selected.value.jm === view.value.jm &&
  selected.value.jd === day
const isToday = (day: number) =>
  today.jy === view.value.jy && today.jm === view.value.jm && today.jd === day

function shift(step: number) {
  let jy = view.value.jy
  let jm = view.value.jm + step
  if (jm < 1) {
    jm = 12
    jy--
  }
  if (jm > 12) {
    jm = 1
    jy++
  }
  view.value = { jy, jm }
}

function toggle() {
  if (!open.value) view.value = { jy: selected.value.jy, jm: selected.value.jm }
  open.value = !open.value
}

function pick(day: number) {
  const { gy, gm, gd } = toGregorian(view.value.jy, view.value.jm, day)
  model.value = `${gy}-${pad(gm)}-${pad(gd)}`
  open.value = false
}

function pickToday() {
  model.value = todayIso()
  open.value = false
}

function clear() {
  model.value = ''
  open.value = false
}
</script>

<template>
  <div @keydown.esc="open = false">
    <button
      type="button"
      class="form-control datepicker-input"
      :aria-expanded="open"
      @click="toggle"
    >
      <CalendarDays :size="18" />{{ display }}
    </button>
    <div v-if="open" class="calendar">
      <div class="calendar-head">
        <button type="button" class="calendar-nav" aria-label="ماه قبل" @click="shift(-1)">
          <ChevronRight :size="20" />
        </button>
        <span class="calendar-title">{{ months[view.jm - 1] }} {{ fa(view.jy) }}</span>
        <button type="button" class="calendar-nav" aria-label="ماه بعد" @click="shift(1)">
          <ChevronLeft :size="20" />
        </button>
      </div>
      <div class="calendar-grid">
        <span v-for="day in weekDays" :key="day" class="calendar-weekday">{{ day }}</span>
        <template v-for="(cell, index) in cells" :key="index">
          <span v-if="cell === null"></span>
          <button
            v-else
            type="button"
            class="calendar-day"
            :class="{
              'calendar-day-active': isSelected(cell),
              'calendar-day-today': isToday(cell),
            }"
            @click="pick(cell)"
          >
            {{ fa(cell) }}
          </button>
        </template>
      </div>
      <div class="calendar-foot btn-row">
        <button type="button" class="btn btn-secondary" @click="pickToday">امروز</button>
        <button v-if="clearable && model" type="button" class="btn btn-secondary" @click="clear">
          پاک کردن
        </button>
      </div>
    </div>
  </div>
</template>
