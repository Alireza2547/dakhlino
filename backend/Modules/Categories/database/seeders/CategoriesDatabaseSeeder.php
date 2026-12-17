<?php

namespace Modules\Categories\Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Modules\Categories\Models\Category;

class CategoriesDatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $defaults = [
            'income' => ['حقوق', 'فروش', 'سایر درآمدها'],
            'expense' => ['خوراک', 'حمل‌ونقل', 'قبوض', 'سایر هزینه‌ها'],
        ];

        User::all()->each(function ($user) use ($defaults) {
            foreach ($defaults as $type => $names) {
                foreach ($names as $name) {
                    Category::firstOrCreate(['user_id' => $user->id, 'name' => $name, 'type' => $type]);
                }
            }
        });
    }
}
