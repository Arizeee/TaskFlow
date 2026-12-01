<?php

return [
    'key' => env('GROQ_API_KEY'),
    'model' => env('GROQ_MODEL', 'openai/gpt-oss-20b'),
    'timeout' => 30,
    'max_days' => 14,
    'max_items' => 80,
    'max_context_schedules' => 200,
];
