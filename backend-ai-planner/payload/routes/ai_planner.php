<?php

use App\Http\Controllers\Api\AiPlannerController;
use App\Http\Middleware\PlannerErrors;
use App\Http\Middleware\SerializeScheduleWrites;
use App\Http\Middleware\ThrottlePlannerGeneration;
use Illuminate\Support\Facades\Route;

// Only wraps existing schedule writes; no controller, URL or response is replaced.
foreach (Route::getRoutes() as $route) {
    if (preg_match('#^api/schedules(?:/[^/]+)?$#', $route->uri()) && array_intersect($route->methods(), ['POST', 'PUT', 'PATCH', 'DELETE'])) {
        $route->middleware(SerializeScheduleWrites::class);
    }
}

Route::middleware(['auth:sanctum', PlannerErrors::class])->prefix('ai/plans')->group(function () {
    Route::post('generate', [AiPlannerController::class, 'generate'])->middleware(ThrottlePlannerGeneration::class);
    Route::get('/', [AiPlannerController::class, 'index']);
    Route::get('{plan}', [AiPlannerController::class, 'show'])->whereNumber('plan');
    Route::put('{plan}/items/{item}', [AiPlannerController::class, 'updateItem'])->whereNumber(['plan', 'item']);
    Route::delete('{plan}/items/{item}', [AiPlannerController::class, 'deleteItem'])->whereNumber(['plan', 'item']);
    Route::post('{plan}/approve', [AiPlannerController::class, 'approve'])->whereNumber('plan');
    Route::delete('{plan}', [AiPlannerController::class, 'destroy'])->whereNumber('plan');
});
