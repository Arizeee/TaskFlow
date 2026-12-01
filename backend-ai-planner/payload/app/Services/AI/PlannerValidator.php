<?php

namespace App\Services\AI;

use App\Exceptions\PlannerException;
use App\Models\AiPlan;
use App\Models\Schedule;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Validator;

class PlannerValidator
{
    public function bounds(AiPlan $plan): array
    {
        return [
            CarbonImmutable::parse($plan->start_date->format('Y-m-d'), $plan->timezone)->startOfDay()->utc(),
            CarbonImmutable::parse($plan->end_date->format('Y-m-d'), $plan->timezone)->startOfDay()->addDay()->utc(),
        ];
    }

    /** Validate untrusted generated/edited rows; all database datetimes are UTC. */
    public function validate(AiPlan $plan, array $items, bool $locking = false): array
    {
        $validator = Validator::make(['items' => $items], [
            'items' => ['required', 'array', 'min:1', 'max:'.config('ai_planner.max_items')],
            'items.*.title' => ['required', 'string', 'max:255'],
            'items.*.description' => ['present', 'nullable', 'string', 'max:5000'],
            'items.*.activity_type' => ['required', 'string', 'max:80'],
            'items.*.priority' => ['required', 'in:low,medium,high'],
            'items.*.start_datetime' => ['required', 'date_format:Y-m-d H:i:s'],
            'items.*.end_datetime' => ['required', 'date_format:Y-m-d H:i:s'],
        ]);
        if ($validator->fails()) {
            throw new PlannerException('Format item jadwal tidak valid.', 422, $validator->errors()->toArray());
        }
        [$from, $until] = $this->bounds($plan);
        $preferences = $plan->preferences;
        $gap = (int) ($preferences['break_minutes'] ?? 0);
        $query = Schedule::where('user_id', $plan->user_id)
            ->where('start_datetime', '<', $until->addMinutes($gap)->format('Y-m-d H:i:s'))
            ->where('end_datetime', '>', $from->subMinutes($gap)->format('Y-m-d H:i:s'));
        if ($locking) { $query->lockForUpdate(); }
        $existing = $query->get(['id', 'start_datetime', 'end_datetime']);
        $intervals = [];
        $errors = [];
        foreach ($items as $index => $item) {
            $start = CarbonImmutable::createFromFormat('!Y-m-d H:i:s', $item['start_datetime'], 'UTC');
            $end = CarbonImmutable::createFromFormat('!Y-m-d H:i:s', $item['end_datetime'], 'UTC');
            $key = "items.{$index}";
            if ($start >= $end || $start < $from || $end > $until) {
                $errors[$key][] = 'Waktu tidak berurutan atau berada di luar rentang tanggal rencana.';
            }
            $localStart = $start->setTimezone($plan->timezone);
            $localEnd = $end->setTimezone($plan->timezone);
            if ($localStart->format('Y-m-d') !== $localEnd->format('Y-m-d') ||
                $localStart->format('H:i:s') < ($preferences['day_start'] ?? '07:00').':00' ||
                $localEnd->format('H:i:s') > ($preferences['day_end'] ?? '22:00').':00') {
                $errors[$key][] = 'Aktivitas harus berada dalam jam aktif harian pada timezone rencana.';
            }
            foreach ($existing as $schedule) {
                // Strict overlap plus optional rest interval; touching boundaries allowed at gap=0.
                if ($schedule->start_datetime->lt($end->addMinutes($gap)) && $schedule->end_datetime->gt($start->subMinutes($gap))) {
                    $errors[$key][] = "Benturan atau jeda istirahat kurang dengan schedule #{$schedule->id}.";
                }
            }
            foreach ($intervals as [$otherStart, $otherEnd, $otherIndex]) {
                if ($otherStart < $end->addMinutes($gap) && $otherEnd > $start->subMinutes($gap)) {
                    $errors[$key][] = "Benturan atau jeda istirahat kurang dengan item indeks {$otherIndex}.";
                }
            }
            $intervals[] = [$start, $end, $index];
        }
        if ($errors) { throw new PlannerException('Jadwal belum valid. Perbaiki item sebelum menyetujui.', 422, $errors); }
        return $items;
    }

    public function rows(AiPlan $plan): array
    {
        return $plan->items->map(fn ($item) => [
            'title' => $item->title, 'description' => $item->description, 'activity_type' => $item->activity_type,
            'priority' => $item->priority, 'start_datetime' => $item->start_datetime->utc()->format('Y-m-d H:i:s'),
            'end_datetime' => $item->end_datetime->utc()->format('Y-m-d H:i:s'),
        ])->all();
    }
}
