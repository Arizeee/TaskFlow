<?php

namespace App\Http\Requests\AI;

use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class GeneratePlanRequest extends FormRequest
{
    public function authorize(): bool { return $this->user() !== null; }

    public function rules(): array
    {
        return [
            'prompt' => ['required', 'string', 'min:10', 'max:6000'],
            'start_date' => ['required', 'date_format:Y-m-d'],
            'end_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:start_date'],
            'timezone' => ['required', 'timezone:all', 'max:64'],
            'preferences' => ['sometimes', 'array:day_start,day_end,break_minutes,default_duration_minutes,notes'],
            'preferences.day_start' => ['required_with:preferences.day_end', 'date_format:H:i'],
            'preferences.day_end' => ['required_with:preferences.day_start', 'date_format:H:i'],
            'preferences.break_minutes' => ['sometimes', 'integer', 'between:0,120'],
            'preferences.default_duration_minutes' => ['sometimes', 'integer', 'between:5,480'],
            'preferences.notes' => ['nullable', 'string', 'max:2000'],
        ];
    }

    public function after(): array
    {
        return [function (Validator $validator): void {
            if ($validator->errors()->isNotEmpty()) { return; }
            $days = CarbonImmutable::parse($this->start_date)->diffInDays(CarbonImmutable::parse($this->end_date)) + 1;
            if ($days > config('ai_planner.max_days')) {
                $validator->errors()->add('end_date', 'Maksimal 14 hari per rencana.');
            }
            if ($this->input('preferences.day_start', '07:00') >= $this->input('preferences.day_end', '22:00')) {
                $validator->errors()->add('preferences.day_end', 'Waktu akhir harian harus setelah waktu mulai; rentang harian tidak melintasi tengah malam.');
            }
        }];
    }
}
