<?php

namespace Modules\Categories\Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Modules\Categories\Services\CategoryService;

class CategoriesDatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $service = app(CategoryService::class);

        User::pluck('id')->each(fn ($id) => $service->createDefaults($id));
    }
}
