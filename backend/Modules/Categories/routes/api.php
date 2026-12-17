<?php

use Illuminate\Support\Facades\Route;
use Modules\Categories\Http\Controllers\CategoriesController;

Route::middleware('auth:sanctum')->get('categories', [CategoriesController::class, 'index']);
