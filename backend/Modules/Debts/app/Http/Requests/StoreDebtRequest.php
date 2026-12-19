<?php

namespace Modules\Debts\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreDebtRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'kind' => ['required', Rule::in(['payable', 'receivable'])],
            'title' => ['required', 'string', 'max:150'],
            'party' => ['required', 'string', 'max:100'],
            'total_amount' => ['required', 'integer', 'min:1', 'max:999999999999'],
            'initial_paid' => ['nullable', 'integer', 'min:0', 'lt:total_amount'],
            'start_date' => ['required', 'date'],
            'due_date' => ['nullable', 'date', 'after_or_equal:start_date'],
            'installment_count' => ['nullable', 'integer', 'min:2', 'max:120', 'lte:total_amount'],
            'first_due_date' => ['required_with:installment_count', 'nullable', 'date', 'after_or_equal:start_date'],
            'description' => ['nullable', 'string', 'max:1000'],
        ];
    }

    public function messages(): array
    {
        return [
            'kind.required' => 'نوع را انتخاب کنید.',
            'title.required' => 'عنوان را وارد کنید.',
            'party.required' => 'نام طرف حساب را وارد کنید.',
            'total_amount.required' => 'مبلغ کل را وارد کنید.',
            'total_amount.min' => 'مبلغ باید بیشتر از صفر باشد.',
            'initial_paid.lt' => 'مبلغ پرداخت‌شده باید کمتر از مبلغ کل باشد.',
            'start_date.required' => 'تاریخ شروع را وارد کنید.',
            'due_date.after_or_equal' => 'سررسید نمی‌تواند قبل از تاریخ شروع باشد.',
            'installment_count.min' => 'تعداد اقساط حداقل ۲ است.',
            'installment_count.max' => 'تعداد اقساط حداکثر ۱۲۰ است.',
            'installment_count.lte' => 'تعداد اقساط نمی‌تواند از مبلغ کل بیشتر باشد.',
            'first_due_date.required_with' => 'تاریخ اولین قسط را وارد کنید.',
            'first_due_date.after_or_equal' => 'تاریخ اولین قسط نمی‌تواند قبل از تاریخ شروع باشد.',
        ];
    }
}
