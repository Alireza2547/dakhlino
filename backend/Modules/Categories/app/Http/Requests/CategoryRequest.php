<?php

namespace Modules\Categories\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Modules\Categories\Models\Category;

class CategoryRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $userId = $this->user()->id;
        $id = $this->route('category');
        $type = $id ? Category::where('user_id', $userId)->whereKey($id)->value('type') : $this->input('type');

        $rules = [
            'name' => ['required', 'string', 'max:100', Rule::unique('categories', 'name')->where('user_id', $userId)->where('type', $type)->ignore($id)],
        ];

        if (! $id) {
            $rules['type'] = ['required', Rule::in(['income', 'expense'])];
        }

        return $rules;
    }

    public function messages(): array
    {
        return [
            'name.required' => 'نام دسته‌بندی را وارد کنید.',
            'name.max' => 'نام دسته‌بندی نباید بیشتر از ۱۰۰ کاراکتر باشد.',
            'name.unique' => 'دسته‌بندی دیگری با این نام وجود دارد. نام متفاوتی انتخاب کنید.',
            'type.required' => 'نوع دسته‌بندی را انتخاب کنید.',
            'type.in' => 'نوع دسته‌بندی معتبر نیست.',
        ];
    }
}
