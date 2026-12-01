<?php

use App\Http\Controllers\Api\ProfileController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->prefix('profile')->group(function () {
    Route::get('/', [ProfileController::class, 'show']);
    Route::put('/', [ProfileController::class, 'update'])->middleware('throttle:10,1');
    Route::put('/password', [ProfileController::class, 'password'])->middleware('throttle:5,1');
    Route::post('/photo', [ProfileController::class, 'photo'])->middleware('throttle:10,1');
    Route::delete('/photo', [ProfileController::class, 'deletePhoto']);
});
