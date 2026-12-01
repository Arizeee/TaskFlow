<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class AiPlan extends Model
{
    protected $fillable = ['title', 'prompt', 'start_date', 'end_date', 'timezone', 'preferences', 'ai_provider', 'ai_model', 'generated_at'];

    protected function casts(): array
    {
        return ['preferences' => 'array', 'start_date' => 'date', 'end_date' => 'date', 'generated_at' => 'datetime', 'approved_at' => 'datetime'];
    }

    public function user(): BelongsTo { return $this->belongsTo(User::class); }
    public function items(): HasMany { return $this->hasMany(AiPlanItem::class)->orderBy('start_datetime')->orderBy('id'); }
}
