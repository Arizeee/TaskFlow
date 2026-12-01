<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('notes', function (Blueprint $table) {
            $table->string('color', 20)->default('default');
        });
        Schema::table('habits', function (Blueprint $table) {
            $table->string('color', 20)->default('blue');
            $table->string('icon', 20)->default('run');
        });
        Schema::table('schedules', function (Blueprint $table) {
            $table->foreignId('category_id')->nullable()->constrained('categories')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('schedules', function (Blueprint $table) {
            $table->dropConstrainedForeignId('category_id');
        });
        Schema::table('habits', function (Blueprint $table) {
            $table->dropColumn(['color', 'icon']);
        });
        Schema::table('notes', function (Blueprint $table) {
            $table->dropColumn('color');
        });
    }
};
