<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Fail before creating anything if the actual database differs.
        foreach (['users' => ['id'], 'schedules' => ['id', 'user_id', 'title', 'description', 'start_datetime', 'end_datetime', 'task_id', 'reminder_at']] as $table => $columns) {
            if (! Schema::hasTable($table) || ! Schema::hasColumns($table, $columns)) {
                throw new RuntimeException("Required schema missing: {$table}. Inspect the database before migrating.");
            }
        }
        if (Schema::hasTable('ai_plans') || Schema::hasTable('ai_plan_items')) {
            throw new RuntimeException('AI tables already exist. Inspect their schema; do not create duplicates.');
        }
        Schema::create('ai_plans', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('title');
            $table->text('prompt');
            $table->date('start_date');
            $table->date('end_date');
            $table->string('timezone', 64);
            $table->json('preferences');
            $table->enum('status', ['draft', 'approved', 'rejected'])->default('draft');
            $table->string('ai_provider', 32)->default('groq');
            $table->string('ai_model');
            $table->timestamp('generated_at');
            $table->timestamp('approved_at')->nullable();
            $table->timestamps();
            $table->index(['user_id', 'status']);
        });
        Schema::create('ai_plan_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('ai_plan_id')->constrained()->cascadeOnDelete();
            $table->foreignId('schedule_id')->nullable()->constrained()->nullOnDelete();
            $table->string('title');
            $table->text('description')->nullable();
            $table->string('activity_type', 80);
            $table->dateTime('start_datetime');
            $table->dateTime('end_datetime');
            $table->enum('priority', ['low', 'medium', 'high'])->default('medium');
            $table->timestamps();
            $table->index(['ai_plan_id', 'start_datetime']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ai_plan_items');
        Schema::dropIfExists('ai_plans');
    }
};
