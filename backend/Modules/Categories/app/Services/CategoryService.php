<?php

namespace Modules\Categories\Services;

use Illuminate\Database\Eloquent\Collection;
use Modules\Categories\Models\Category;

class CategoryService
{
    public function list(int $userId): Collection
    {
        return Category::where('user_id', $userId)->orderBy('name')->get(['id', 'name', 'type']);
    }
}
