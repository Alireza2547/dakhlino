<?php

namespace Modules\Transfers\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class TransferRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $ownWallet = Rule::exists('wallets', 'id')->where('user_id', $this->user()->id);

        return [
            'from_wallet_id' => ['required', 'integer', $ownWallet],
            'to_wallet_id' => ['required', 'integer', 'different:from_wallet_id', $ownWallet],
            'amount' => ['required', 'integer', 'min:1', 'max:999999999999'],
            'description' => ['nullable', 'string', 'max:1000'],
            'transfer_date' => ['required', 'date'],
        ];
    }

    public function messages(): array
    {
        return [
            'from_wallet_id.required' => 'کیف پول مبدأ را انتخاب کنید.',
            'from_wallet_id.exists' => 'کیف پول مبدأ معتبر نیست.',
            'to_wallet_id.required' => 'کیف پول مقصد را انتخاب کنید.',
            'to_wallet_id.exists' => 'کیف پول مقصد معتبر نیست.',
            'to_wallet_id.different' => 'کیف پول مبدأ و مقصد نباید یکی باشند.',
            'amount.required' => 'مبلغ را وارد کنید.',
            'amount.integer' => 'مبلغ باید عدد صحیح و بدون اعشار باشد.',
            'amount.min' => 'مبلغ باید بیشتر از صفر باشد.',
            'transfer_date.required' => 'تاریخ را وارد کنید.',
            'transfer_date.date' => 'تاریخ معتبر نیست.',
        ];
    }
}