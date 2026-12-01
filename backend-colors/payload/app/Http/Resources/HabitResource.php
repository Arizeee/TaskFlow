<?php

namespace App\Http\Resources;

use App\Models\Habit;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Habit */
class HabitResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'color' => $this->color,
            'icon' => $this->icon,

            'id' => $this->id,
            'name' => $this->name,
            'description' => $this->description,
            'frequency' => $this->frequency,
            'target_per_week' => $this->target_per_week,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}