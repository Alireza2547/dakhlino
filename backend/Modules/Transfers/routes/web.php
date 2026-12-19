<?php

use Illuminate\Support\Facades\Route;
use Modules\Transfers\Http\Controllers\TransfersController;

Route::resource('transfers', TransfersController::class)->only('index')->names('transfers');
