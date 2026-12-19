<?php

use Illuminate\Support\Facades\Route;
use Modules\Transfers\Http\Controllers\TransfersController;

Route::middleware('auth:sanctum')->apiResource('transfers', TransfersController::class)->except('show');