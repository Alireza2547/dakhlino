<?php

namespace Modules\Transactions\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class TransactionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $userId = $this->user()->id;

        return [
            'type' => ['required', Rule::in(['income', 'expense'])],
            'amount' => ['required', 'integer', 'min:1', 'max:999999999999'],
            'wallet_id' => ['required', 'integer', Rule::exists('wallets', 'id')->where('user_id', $userId)],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('user_id', $userId)->where('type', $this->input('type'))],
            'description' => ['nullable', 'string', 'max:1000'],
            'transaction_date' => ['required', 'date'],
        ];
    }

    public function messages(): array
    {
        return [
            'type.required' => 'نوع تراکنش را انتخاب کنید.',
            'type.in' => 'نوع تراکنش معتبر نیست.',
            'amount.required' => 'مبلغ را وارد کنید.',
            'amount.integer' => 'مبلغ باید عدد صحیح و بدون اعشار باشد.',
            'amount.min' => 'مبلغ باید بیشتر از صفر باشد.',
            'wallet_id.required' => 'کیف پول را انتخاب کنید.',
            'wallet_id.exists' => 'کیف پول انتخاب‌شده معتبر نیست.',
            'category_id.required' => 'دسته‌بندی را انتخاب کنید.',
            'category_id.exists' => 'دسته‌بندی انتخاب‌شده با نوع تراکنش سازگار نیست.',
            'transaction_date.required' => 'تاریخ را وارد کنید.',
            'transaction_date.date' => 'تاریخ معتبر نیست.',
        ];
    }
}
