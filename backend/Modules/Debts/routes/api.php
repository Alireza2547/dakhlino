<?php

use Illuminate\Support\Facades\Route;
use Modules\Debts\Http\Controllers\DebtsController;
use Modules\Debts\Http\Controllers\UpcomingDuesController;

Route::middleware('auth:sanctum')
    ->prefix('debts')
    ->group(function () {
        Route::get('/', [DebtsController::class, 'index']);
        Route::get('/upcoming', UpcomingDuesController::class);
        Route::post('/', [DebtsController::class, 'store']);
        Route::put('/{id}', [DebtsController::class, 'update']);
        Route::delete('/{id}', [DebtsController::class, 'destroy']);
        Route::post('/{id}/payments', [DebtsController::class, 'storePayment']);
        Route::delete('/{id}/payments/{paymentId}', [DebtsController::class, 'destroyPayment']);
    });
