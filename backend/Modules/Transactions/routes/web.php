<?php

use Illuminate\Support\Facades\Route;
use Modules\Transactions\Http\Controllers\TransactionsController;

Route::resource('transactions', TransactionsController::class)->only('index')->names('transactions');
