<?php

use Illuminate\Support\Facades\Route;
use Modules\Categories\Http\Controllers\CategoriesController;

Route::resource('categories', CategoriesController::class)->only('index')->names('categories');
