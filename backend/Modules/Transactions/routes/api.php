<?php

use Illuminate\Support\Facades\Route;
use Modules\Transactions\Http\Controllers\TransactionsController;

Route::middleware('auth:sanctum')->apiResource('transactions', TransactionsController::class)->except('show');
