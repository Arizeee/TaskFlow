<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Habit\CheckInHabitRequest;
use App\Http\Requests\Habit\IndexHabitLogRequest;
use App\Http\Requests\Habit\IndexHabitRequest;
use App\Http\Requests\Habit\StoreHabitRequest;
use App\Http\Requests\Habit\UpdateHabitRequest;
use App\Http\Resources\HabitLogResource;
use App\Http\Resources\HabitResource;
use App\Models\Habit;
use App\Services\HabitStatisticsService;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;

class HabitController extends Controller
{
    public function index(IndexHabitRequest $request): JsonResponse
    {
        $filters = $request->validated();

        $query = $request->user()->habits();

        if (isset($filters['search']) && $filters['search'] !== '') {
            $search = $filters['search'];

            $query->where(function (Builder $query) use ($search): void {
                $query->where('name', 'like', '%' . $search . '%')
                    ->orWhere('description', 'like', '%' . $search . '%');
            });
        }

        if (isset($filters['frequency'])) {
            $query->where('frequency', $filters['frequency']);
        }

        $habits = $query
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate(
                (int) ($filters['per_page'] ?? 15),
                ['*'],
                'page',
                (int) ($filters['page'] ?? 1)
            )
            ->appends($filters);

        return response()->json([
            'success' => true,
            'message' => 'Habits retrieved successfully.',
            'data' => HabitResource::collection(
                $habits->getCollection()
            )->resolve($request),
            ...$this->pagination($habits),
        ], 200);
    }

    public function store(StoreHabitRequest $request): JsonResponse
    {
        $habit = $request->user()
            ->habits()
            ->create($request->safe()->only([
                'color',
                'icon',
                'name',
                'description',
                'frequency',
                'target_per_week',
            ]));

        $habit->refresh();

        return response()->json([
            'success' => true,
            'message' => 'Habit created successfully.',
            'data' => (new HabitResource($habit))->resolve($request),
        ], 201);
    }

    public function show(Request $request, string $habit): JsonResponse
    {
        $ownedHabit = $this->findOwnedHabit($request, $habit);

        return response()->json([
            'success' => true,
            'message' => 'Habit retrieved successfully.',
            'data' => (new HabitResource($ownedHabit))->resolve($request),
        ], 200);
    }

    public function update(UpdateHabitRequest $request): JsonResponse
    {
        $habit = $request->ownedHabit();

        $habit->update($request->safe()->only([
            'color',
            'icon',
            'name',
            'description',
            'frequency',
            'target_per_week',
        ]));

        $habit->refresh();

        return response()->json([
            'success' => true,
            'message' => 'Habit updated successfully.',
            'data' => (new HabitResource($habit))->resolve($request),
        ], 200);
    }

    public function destroy(Request $request, string $habit): JsonResponse
    {
        $ownedHabit = $this->findOwnedHabit($request, $habit);

        $ownedHabit->delete();

        return response()->json([
            'success' => true,
            'message' => 'Habit deleted successfully.',
            'data' => null,
        ], 200);
    }

    public function checkIn(CheckInHabitRequest $request): JsonResponse
    {
        $habit = $request->ownedHabit();
        $data = $request->validated();

        $date = $data['checkin_date'] ?? now('UTC')->toDateString();
        $status = $data['status'] ?? 'completed';

        try {
            $log = $habit->logs()->create([
                'checkin_date' => $date,
                'status' => $status,
            ]);
        } catch (UniqueConstraintViolationException $exception) {
            return response()->json([
                'success' => false,
                'message' => 'This habit already has a check-in for this date.',
            ], 409);
        }

        $log->refresh();

        return response()->json([
            'success' => true,
            'message' => 'Habit checked in successfully.',
            'data' => (new HabitLogResource($log))->resolve($request),
        ], 201);
    }

    public function logs(IndexHabitLogRequest $request): JsonResponse
    {
        $filters = $request->validated();

        $query = $request->ownedHabit()->logs();

        if (isset($filters['date_from'])) {
            $query->where('checkin_date', '>=', $filters['date_from']);
        }

        if (isset($filters['date_to'])) {
            $query->where('checkin_date', '<=', $filters['date_to']);
        }

        if (isset($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        $logs = $query
            ->orderByDesc('checkin_date')
            ->orderByDesc('id')
            ->paginate(
                (int) ($filters['per_page'] ?? 15),
                ['*'],
                'page',
                (int) ($filters['page'] ?? 1)
            )
            ->appends($filters);

        return response()->json([
            'success' => true,
            'message' => 'Habit logs retrieved successfully.',
            'data' => HabitLogResource::collection(
                $logs->getCollection()
            )->resolve($request),
            ...$this->pagination($logs),
        ], 200);
    }

    public function statistics(
        Request $request,
        string $habit,
        HabitStatisticsService $service
    ): JsonResponse {
        $ownedHabit = $this->findOwnedHabit($request, $habit);

        return response()->json([
            'success' => true,
            'message' => 'Habit statistics retrieved successfully.',
            'data' => $service->calculate($ownedHabit),
        ], 200);
    }

    private function findOwnedHabit(Request $request, string $id): Habit
    {
        $habit = $request->user()
            ->habits()
            ->find($id);

        if ($habit === null) {
            throw new HttpResponseException(
                response()->json([
                    'success' => false,
                    'message' => 'Habit not found.',
                ], 404)
            );
        }

        return $habit;
    }

    private function pagination(LengthAwarePaginator $paginator): array
    {
        return [
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
                'from' => $paginator->firstItem(),
                'to' => $paginator->lastItem(),
            ],
            'links' => [
                'first' => $paginator->url(1),
                'last' => $paginator->url($paginator->lastPage()),
                'prev' => $paginator->previousPageUrl(),
                'next' => $paginator->nextPageUrl(),
            ],
        ];
    }
}