<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Schedule\IndexScheduleRequest;
use App\Http\Requests\Schedule\StoreScheduleRequest;
use App\Http\Requests\Schedule\UpdateScheduleRequest;
use App\Http\Resources\ScheduleResource;
use App\Models\Schedule;
use Carbon\CarbonImmutable;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ScheduleController extends Controller
{
    public function index(IndexScheduleRequest $request): JsonResponse
    {
        $filters = $request->validated();

        $query = $request->user()
            ->schedules()
            ->with('task');

        if (isset($filters['task_id'])) {
            $query->where('task_id', $filters['task_id']);
        }

        $fromDate = $filters['date'] ?? $filters['date_from'] ?? null;
        $toDate = $filters['date'] ?? $filters['date_to'] ?? null;

        /*
         * Return schedules overlapping the requested UTC date window.
         * An event ending exactly at the lower bound is excluded.
         * An event starting exactly at the upper bound is excluded.
         */
        if ($fromDate !== null) {
            $from = CarbonImmutable::createFromFormat(
                '!Y-m-d',
                $fromDate,
                'UTC'
            );

            $query->where(
                'end_datetime',
                '>',
                $from->format('Y-m-d H:i:s')
            );
        }

        if ($toDate !== null) {
            $until = CarbonImmutable::createFromFormat(
                '!Y-m-d',
                $toDate,
                'UTC'
            )->addDay();

            $query->where(
                'start_datetime',
                '<',
                $until->format('Y-m-d H:i:s')
            );
        }

        $schedules = $query
            ->orderBy('start_datetime')
            ->orderBy('id')
            ->paginate(
                (int) ($filters['per_page'] ?? 15),
                ['*'],
                'page',
                (int) ($filters['page'] ?? 1)
            )
            ->appends($filters);

        return response()->json([
            'success' => true,
            'message' => 'Schedules retrieved successfully.',
            'data' => ScheduleResource::collection(
                $schedules->getCollection()
            )->resolve($request),
            'meta' => [
                'current_page' => $schedules->currentPage(),
                'last_page' => $schedules->lastPage(),
                'per_page' => $schedules->perPage(),
                'total' => $schedules->total(),
                'from' => $schedules->firstItem(),
                'to' => $schedules->lastItem(),
            ],
            'links' => [
                'first' => $schedules->url(1),
                'last' => $schedules->url($schedules->lastPage()),
                'prev' => $schedules->previousPageUrl(),
                'next' => $schedules->nextPageUrl(),
            ],
        ], 200);
    }

    public function store(StoreScheduleRequest $request): JsonResponse
    {
        $schedule = $request->user()
            ->schedules()
            ->create($request->safe()->only([
                'category_id',
                'task_id',
                'title',
                'description',
                'start_datetime',
                'end_datetime',
                'reminder_at',
            ]));

        $schedule->refresh();
        $schedule->load('task');

        return response()->json([
            'success' => true,
            'message' => 'Schedule created successfully.',
            'data' => (new ScheduleResource($schedule))->resolve($request),
        ], 201);
    }

    public function show(Request $request, string $schedule): JsonResponse
    {
        $ownedSchedule = $this->findOwnedSchedule($request, $schedule);

        $ownedSchedule->load('task');

        return response()->json([
            'success' => true,
            'message' => 'Schedule retrieved successfully.',
            'data' => (new ScheduleResource($ownedSchedule))
                ->resolve($request),
        ], 200);
    }

    public function update(UpdateScheduleRequest $request): JsonResponse
    {
        $schedule = $request->ownedSchedule();

        $schedule->update($request->safe()->only([
            'category_id',
            'task_id',
            'title',
            'description',
            'start_datetime',
            'end_datetime',
            'reminder_at',
        ]));

        $schedule->refresh();
        $schedule->load('task');

        return response()->json([
            'success' => true,
            'message' => 'Schedule updated successfully.',
            'data' => (new ScheduleResource($schedule))->resolve($request),
        ], 200);
    }

    public function destroy(
        Request $request,
        string $schedule
    ): JsonResponse {
        $ownedSchedule = $this->findOwnedSchedule($request, $schedule);

        $ownedSchedule->delete();

        return response()->json([
            'success' => true,
            'message' => 'Schedule deleted successfully.',
            'data' => null,
        ], 200);
    }

    private function findOwnedSchedule(
        Request $request,
        string $id
    ): Schedule {
        $schedule = $request->user()
            ->schedules()
            ->find($id);

        if ($schedule === null) {
            throw new HttpResponseException(
                response()->json([
                    'success' => false,
                    'message' => 'Schedule not found.',
                ], 404)
            );
        }

        return $schedule;
    }
}