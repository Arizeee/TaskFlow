<?php

namespace App\Http\Requests\Schedule;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreScheduleRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        return [
            'category_id' => ['sometimes', 'nullable', 'integer', Rule::exists('categories', 'id')->where('user_id', $this->user()->id)],

            'task_id' => [
                'bail',
                'nullable',
                'integer',
                Rule::exists('tasks', 'id')
                    ->where('user_id', $this->user()->id),
            ],
            'title' => [
                'bail',
                'required',
                'string',
                'max:255',
            ],
            'description' => [
                'bail',
                'nullable',
                'string',
                'max:10000',
            ],
            'start_datetime' => [
                'bail',
                'required',
                'date_format:Y-m-d H:i:s',
            ],
            'end_datetime' => [
                'bail',
                'required',
                'date_format:Y-m-d H:i:s',
                'after:start_datetime',
            ],
            'reminder_at' => [
                'bail',
                'nullable',
                'date_format:Y-m-d H:i:s',
                'before_or_equal:start_datetime',
            ],
            'user_id' => [
                'prohibited',
            ],
        ];
    }
}