<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;

class ThrottlePlannerGeneration
{
    public function handle(Request $request, Closure $next): mixed
    {
        $key = 'ai-planner-generate:'.$request->user()->id;
        if (RateLimiter::tooManyAttempts($key, 3)) {
            return response()->json([
                'success' => false,
                'message' => 'Terlalu banyak permintaan AI. Coba lagi nanti.',
            ], 429, ['Retry-After' => RateLimiter::availableIn($key)]);
        }
        RateLimiter::hit($key, 60);
        return $next($request);
    }
}
