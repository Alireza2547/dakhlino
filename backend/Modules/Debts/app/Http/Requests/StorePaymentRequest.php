<?php

namespace Modules\Debts\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StorePaymentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $userId = $this->user()->id;

        return [
            'amount' => ['required', 'integer', 'min:1', 'max:999999999999'],
            'paid_at' => ['required', 'date'],
            'wallet_id' => ['nullable', 'integer', Rule::exists('wallets', 'id')->where('user_id', $userId)->where('is_active', true)],
            'note' => ['nullable', 'string', 'max:255'],
        ];
    }

    public function messages(): array
    {
        return [
            'amount.required' => 'مبلغ را وارد کنید.',
            'amount.min' => 'مبلغ باید بیشتر از صفر باشد.',
            'paid_at.required' => 'تاریخ را وارد کنید.',
            'wallet_id.exists' => 'کیف پول انتخاب‌شده معتبر نیست.',
        ];
    }
}
