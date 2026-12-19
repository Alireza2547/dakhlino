<?php

namespace Modules\Categories\Services;

use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Modules\Categories\Models\Category;

class CategoryService
{
    public function list(int $userId): Collection
    {
        return Category::where('user_id', $userId)
            ->select(['id', 'name', 'type'])
            ->selectSub(DB::table('transactions')->selectRaw('count(*)')->whereColumn('transactions.category_id', 'categories.id'), 'transactions_count')
            ->orderBy('name')
            ->get();
    }

    public function create(int $userId, array $data): Category
    {
        return Category::create([...$data, 'user_id' => $userId]);
    }

    public function update(int $userId, int $id, array $data): Category
    {
        $category = $this->find($userId, $id);
        $category->update(['name' => $data['name']]);

        return $category;
    }

    public function delete(int $userId, int $id): void
    {
        $category = $this->find($userId, $id);

        if (DB::table('transactions')->where('category_id', $id)->exists()) {
            throw ValidationException::withMessages(['category' => 'این دسته‌بندی در تراکنش‌ها استفاده شده و حذف نمی‌شود. ابتدا تراکنش‌های آن را به دسته‌بندی دیگری منتقل یا حذف کنید.']);
        }

        $category->delete();
    }

    private function find(int $userId, int $id): Category
    {
        return Category::where('user_id', $userId)->findOrFail($id);
    }
}
