<?php

namespace App\Http\Requests\AI;

use App\Exceptions\PlannerException;
use App\Models\AiPlan;
use Illuminate\Foundation\Http\FormRequest;

class UpdatePlanItemRequest extends FormRequest
{
    public function authorize(): bool
    {
        if (! $this->user()) { return false; }
        $plan = AiPlan::where('user_id', $this->user()->id)->find($this->route('plan'));
        if (! $plan || ! $plan->items()->whereKey($this->route('item'))->exists()) {
            throw new PlannerException('Rencana atau item tidak ditemukan.', 404);
        }
        return true;
    }

    public function rules(): array
    {
        // Full replacement. Datetimes are UTC, not the user's wall-clock time.
        return [
            'title' => ['required', 'string', 'max:255'],
            'description' => ['present', 'nullable', 'string', 'max:5000'],
            'activity_type' => ['required', 'string', 'max:80'],
            'start_datetime' => ['required', 'date_format:Y-m-d H:i:s'],
            'end_datetime' => ['required', 'date_format:Y-m-d H:i:s', 'after:start_datetime'],
            'priority' => ['required', 'in:low,medium,high'],
        ];
    }
}
