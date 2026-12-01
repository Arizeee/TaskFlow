<?php

namespace App\Http\Middleware;

use App\Exceptions\PlannerException;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Throwable;

class PlannerErrors
{
    public function handle(Request $request, Closure $next): mixed
    {
        try { return $next($request); }
        catch (PlannerException $e) { return $e->render(); }
        catch (ValidationException $e) {
            return response()->json(['success' => false, 'message' => 'Validation failed', 'errors' => $e->errors()], 422);
        }
        catch (HttpExceptionInterface $e) {
            return response()->json(['success' => false, 'message' => $e->getStatusCode() === 429 ? 'Terlalu banyak permintaan AI. Coba lagi nanti.' : 'Permintaan AI tidak dapat diproses.'], $e->getStatusCode(), $e->getHeaders());
        }
        catch (Throwable $e) {
            report($e);
            return response()->json(['success' => false, 'message' => 'Terjadi kesalahan server pada AI Planner.'], 500);
        }
    }
}
