<?php

use Illuminate\Support\Facades\Route;
use Modules\Reports\Http\Controllers\ReportsController;

Route::middleware('auth:sanctum')->get('reports/summary', [ReportsController::class, 'summary']);
