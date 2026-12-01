<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AiPlanResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id, 'title' => $this->title, 'prompt' => $this->prompt,
            'start_date' => $this->start_date->format('Y-m-d'), 'end_date' => $this->end_date->format('Y-m-d'),
            'timezone' => $this->timezone, 'preferences' => $this->preferences, 'status' => $this->status,
            'ai_provider' => $this->ai_provider, 'ai_model' => $this->ai_model,
            'generated_at' => $this->generated_at?->toISOString(), 'approved_at' => $this->approved_at?->toISOString(),
            'items_count' => $this->whenCounted('items'),
            'items' => $this->whenLoaded('items', fn () => $this->items->map(fn ($item) => [
                'id' => $item->id, 'schedule_id' => $item->schedule_id, 'title' => $item->title,
                'description' => $item->description, 'activity_type' => $item->activity_type,
                'priority' => $item->priority, 'start_datetime' => $item->start_datetime->toISOString(),
                'end_datetime' => $item->end_datetime->toISOString(),
            ])),
            'created_at' => $this->created_at?->toISOString(), 'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
