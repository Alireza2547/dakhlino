<?php

use Illuminate\Support\Facades\Route;
use Modules\Wallets\Http\Controllers\WalletController;

Route::resource('wallets', WalletController::class)->only('index')->names('wallets');
