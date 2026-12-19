<?php

namespace Modules\Reports\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ReportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'from' => ['required', 'date'],
            'to' => ['required', 'date', 'after_or_equal:from'],
            'wallet_id' => ['nullable', 'integer', Rule::exists('wallets', 'id')->where('user_id', $this->user()->id)],
        ];
    }

    public function messages(): array
    {
        return [
            'from.required' => 'تاریخ شروع را انتخاب کنید.',
            'to.required' => 'تاریخ پایان را انتخاب کنید.',
            'to.after_or_equal' => 'تاریخ پایان باید بعد از تاریخ شروع باشد.',
            'wallet_id.exists' => 'کیف پول انتخاب‌شده معتبر نیست.',
        ];
    }
}
