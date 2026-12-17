<script setup lang="ts">
import { computed } from 'vue'

const model = defineModel<number | ''>({ required: true })
const display = computed(() =>
  model.value === '' ? '' : Number(model.value).toLocaleString('fa-IR'),
)

function digitsOf(value: string) {
  return value
    .replace(/[۰-۹]/g, (char) => String('۰۱۲۳۴۵۶۷۸۹'.indexOf(char)))
    .replace(/[٠-٩]/g, (char) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(char)))
    .replace(/\D/g, '')
}

function onInput(event: Event) {
  const input = event.target as HTMLInputElement
  const caret = input.selectionStart ?? input.value.length
  const before = digitsOf(input.value.slice(0, caret)).length
  const digits = digitsOf(input.value).slice(0, 12)
  const formatted = digits ? Number(digits).toLocaleString('fa-IR') : ''
  model.value = digits ? Number(digits) : ''
  input.value = formatted
  let position = 0
  let seen = 0
  while (position < formatted.length && seen < before) {
    if (digitsOf(formatted[position])) seen++
    position++
  }
  input.setSelectionRange(position, position)
}
</script>

<template>
  <input
    :value="display"
    class="form-control money-input"
    type="text"
    inputmode="numeric"
    autocomplete="off"
    @input="onInput"
  />
</template>
