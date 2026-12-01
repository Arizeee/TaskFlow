<?php

namespace App\Http\Requests\Habit;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreHabitRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        $targetRules = [
            'bail',
            'required',
            'integer',
            'min:1',
            'max:7',
        ];

        if ($this->input('frequency') === 'daily') {
            $targetRules[] = Rule::in([7]);
        }

        return [
            'color' => ['sometimes', 'required', Rule::in(['blue', 'violet', 'teal', 'amber', 'red', 'green'])],
            'icon' => ['sometimes', 'required', Rule::in(['run', 'book', 'water', 'journal', 'study', 'meditate', 'sleep', 'eat', 'save', 'music'])],

            'name' => [
                'bail',
                'required',
                'string',
                'max:100',
            ],
            'description' => [
                'bail',
                'nullable',
                'string',
                'max:10000',
            ],
            'frequency' => [
                'bail',
                'required',
                Rule::in(['daily', 'weekly']),
            ],
            'target_per_week' => $targetRules,
            'user_id' => ['prohibited'],
        ];
    }
}