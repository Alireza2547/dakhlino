<?php

use Illuminate\Support\Facades\Route;
use Modules\Reports\Http\Controllers\ReportsController;

Route::resource('reports', ReportsController::class)->only('index')->names('reports');
