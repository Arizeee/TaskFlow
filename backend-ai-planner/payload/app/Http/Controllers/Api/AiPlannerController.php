<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\PlannerException;
use App\Http\Controllers\Controller;
use App\Http\Requests\AI\GeneratePlanRequest;
use App\Http\Requests\AI\UpdatePlanItemRequest;
use App\Http\Resources\AiPlanResource;
use App\Models\AiPlan;
use App\Models\User;
use App\Services\AI\GroqPlannerService;
use App\Services\AI\PlannerValidator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AiPlannerController extends Controller
{
    public function __construct(private GroqPlannerService $groq, private PlannerValidator $validator) {}

    public function generate(GeneratePlanRequest $request): JsonResponse
    {
        $input = $request->validated();
        $plan = new AiPlan([
            'title' => 'Draft', 'prompt' => $input['prompt'], 'start_date' => $input['start_date'],
            'end_date' => $input['end_date'], 'timezone' => $input['timezone'],
            'preferences' => array_replace(['day_start' => '07:00', 'day_end' => '22:00', 'break_minutes' => 15, 'default_duration_minutes' => 60], $input['preferences'] ?? []),
            'ai_provider' => 'groq', 'ai_model' => config('ai_planner.model'), 'generated_at' => now(),
        ]);
        $plan->user_id = $request->user()->id;
        // Never hold database locks while waiting for an external provider.
        $result = $this->groq->generate($plan);
        DB::transaction(function () use ($request, $plan, $result) {
            $this->lockUser($request);
            $this->validator->validate($plan, $result['items'], true);
            $plan->title = $result['title'];
            $plan->status = 'draft';
            $plan->generated_at = now();
            $plan->save();
            $plan->items()->createMany($result['items']);
        });
        return $this->success($request, $plan->load('items'), 'Draft AI dibuat. Periksa sebelum menyetujui.', 201);
    }

    public function index(Request $request): JsonResponse
    {
        $input = $request->validate(['page' => 'sometimes|integer|min:1', 'per_page' => 'sometimes|integer|between:1,100']);
        $plans = AiPlan::where('user_id', $request->user()->id)->withCount('items')->latest('id')->paginate($input['per_page'] ?? 15);
        return response()->json([
            'success' => true, 'message' => 'Daftar rencana AI.',
            'data' => AiPlanResource::collection($plans->getCollection())->resolve($request),
            'meta' => ['current_page' => $plans->currentPage(), 'last_page' => $plans->lastPage(), 'per_page' => $plans->perPage(), 'total' => $plans->total()],
        ]);
    }

    public function show(Request $request, string $plan): JsonResponse
    {
        return $this->success($request, $this->owned($request, $plan)->load('items'), 'Detail rencana AI.');
    }

    public function updateItem(UpdatePlanItemRequest $request, string $plan, string $item): JsonResponse
    {
        $record = DB::transaction(function () use ($request, $plan, $item) {
            $this->lockUser($request);
            $record = $this->owned($request, $plan, true);
            $this->draftOnly($record);
            $row = $record->items()->find($item);
            if (! $row) { throw new PlannerException('Item tidak ditemukan.', 404); }
            $row->update($request->validated());
            $record->load('items');
            $this->validator->validate($record, $this->validator->rows($record), true);
            $record->touch();
            return $record;
        });
        return $this->success($request, $record, 'Item draft diperbarui.');
    }

    public function deleteItem(Request $request, string $plan, string $item): JsonResponse
    {
        $record = DB::transaction(function () use ($request, $plan, $item) {
            $this->lockUser($request);
            $record = $this->owned($request, $plan, true);
            $this->draftOnly($record);
            $row = $record->items()->find($item);
            if (! $row) { throw new PlannerException('Item tidak ditemukan.', 404); }
            $row->delete();
            $record->touch();
            return $record->load('items');
        });
        return $this->success($request, $record, 'Item draft dihapus.');
    }

    public function approve(Request $request, string $plan): JsonResponse
    {
        $record = DB::transaction(function () use ($request, $plan) {
            $this->lockUser($request);
            $record = $this->owned($request, $plan, true)->load('items');
            // Idempotent replay, even if a resulting schedule was later deleted manually.
            if ($record->status === 'approved') { return $record; }
            $this->draftOnly($record);
            $this->validator->validate($record, $this->validator->rows($record), true);
            foreach ($record->items as $item) {
                $schedule = $request->user()->schedules()->create([
                    'task_id' => null, 'title' => $item->title, 'description' => $item->description,
                    'start_datetime' => $item->start_datetime, 'end_datetime' => $item->end_datetime,
                    'reminder_at' => null,
                ]);
                $item->schedule_id = $schedule->id;
                $item->save();
            }
            $record->status = 'approved';
            $record->approved_at = now();
            $record->save();
            return $record;
        });
        return $this->success($request, $record, 'Rencana disetujui. Jadwal tersimpan.');
    }

    public function destroy(Request $request, string $plan): JsonResponse
    {
        DB::transaction(function () use ($request, $plan) {
            $this->lockUser($request);
            $this->owned($request, $plan, true)->delete();
        });
        // FK points from item to schedule: deleting a plan never deletes active schedules.
        return response()->json(['success' => true, 'message' => 'Rencana dihapus. Jadwal yang telah disetujui tetap tersedia.', 'data' => null]);
    }

    private function owned(Request $request, string $id, bool $locking = false): AiPlan
    {
        $query = AiPlan::where('user_id', $request->user()->id);
        if ($locking) { $query->lockForUpdate(); }
        return $query->find($id) ?? throw new PlannerException('Rencana tidak ditemukan.', 404);
    }

    private function lockUser(Request $request): void
    {
        User::whereKey($request->user()->id)->lockForUpdate()->firstOrFail();
    }

    private function draftOnly(AiPlan $plan): void
    {
        if ($plan->status !== 'draft') { throw new PlannerException('Hanya draft yang dapat diubah atau disetujui.', 409); }
    }

    private function success(Request $request, AiPlan $plan, string $message, int $status = 200): JsonResponse
    {
        return response()->json(['success' => true, 'message' => $message, 'data' => (new AiPlanResource($plan))->resolve($request)], $status);
    }
}
