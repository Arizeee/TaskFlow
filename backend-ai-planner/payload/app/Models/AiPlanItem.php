<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AiPlanItem extends Model
{
    protected $fillable = ['title', 'description', 'activity_type', 'start_datetime', 'end_datetime', 'priority'];

    protected function casts(): array
    {
        return ['start_datetime' => 'immutable_datetime', 'end_datetime' => 'immutable_datetime'];
    }

    public function plan(): BelongsTo { return $this->belongsTo(AiPlan::class, 'ai_plan_id'); }
    public function schedule(): BelongsTo { return $this->belongsTo(Schedule::class); }
}
