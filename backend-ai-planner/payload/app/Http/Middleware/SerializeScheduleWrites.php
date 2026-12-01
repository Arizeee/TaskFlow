<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class SerializeScheduleWrites
{
    public function handle(Request $request, Closure $next): mixed
    {
        // Same lock as AI approval, including when no schedules exist yet.
        return DB::transaction(function () use ($request, $next) {
            User::whereKey($request->user()->id)->lockForUpdate()->firstOrFail();
            return $next($request);
        });
    }
}
