<?php

namespace App\Http\Requests\Note;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreNoteRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        return [
            'color' => ['sometimes', 'required', Rule::in(['default', 'yellow', 'green', 'blue', 'pink', 'purple', 'orange'])],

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
            'content' => [
                'bail',
                'required',
                'string',
                'max:10000',
            ],
            'is_pinned' => [
                'bail',
                'sometimes',
                'required',
                'boolean',
            ],
            'user_id' => [
                'prohibited',
            ],
        ];
    }
}