<?php

use Illuminate\Support\Facades\Route;
use Modules\Dashboard\Http\Controllers\DashboardController;

Route::resource('dashboards', DashboardController::class)->only('index')->names('dashboard');
