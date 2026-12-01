<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Note\IndexNoteRequest;
use App\Http\Requests\Note\StoreNoteRequest;
use App\Http\Requests\Note\UpdateNotePinRequest;
use App\Http\Requests\Note\UpdateNoteRequest;
use App\Http\Resources\NoteResource;
use App\Models\Note;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NoteController extends Controller
{
    public function index(IndexNoteRequest $request): JsonResponse
    {
        $filters = $request->validated();

        $query = $request->user()
            ->notes()
            ->with('task');

        if (isset($filters['search']) && $filters['search'] !== '') {
            $search = $filters['search'];

            $query->where(function (Builder $query) use ($search): void {
                $query->where('title', 'like', '%' . $search . '%')
                    ->orWhere('content', 'like', '%' . $search . '%');
            });
        }

        if (isset($filters['task_id'])) {
            $query->where('task_id', $filters['task_id']);
        }

        if (array_key_exists('is_pinned', $filters)) {
            $query->where(
                'is_pinned',
                $request->boolean('is_pinned')
            );
        }

        $notes = $query
            ->orderByDesc('is_pinned')
            ->orderByDesc('updated_at')
            ->orderByDesc('id')
            ->paginate(
                (int) ($filters['per_page'] ?? 15),
                ['*'],
                'page',
                (int) ($filters['page'] ?? 1)
            )
            ->appends($filters);

        return response()->json([
            'success' => true,
            'message' => 'Notes retrieved successfully.',
            'data' => NoteResource::collection(
                $notes->getCollection()
            )->resolve($request),
            'meta' => [
                'current_page' => $notes->currentPage(),
                'last_page' => $notes->lastPage(),
                'per_page' => $notes->perPage(),
                'total' => $notes->total(),
                'from' => $notes->firstItem(),
                'to' => $notes->lastItem(),
            ],
            'links' => [
                'first' => $notes->url(1),
                'last' => $notes->url($notes->lastPage()),
                'prev' => $notes->previousPageUrl(),
                'next' => $notes->nextPageUrl(),
            ],
        ], 200);
    }

    public function store(StoreNoteRequest $request): JsonResponse
    {
        $note = $request->user()
            ->notes()
            ->create($request->safe()->only([
                'color',
                'task_id',
                'title',
                'content',
                'is_pinned',
            ]));

        $note->refresh();
        $note->load('task');

        return response()->json([
            'success' => true,
            'message' => 'Note created successfully.',
            'data' => (new NoteResource($note))->resolve($request),
        ], 201);
    }

    public function show(Request $request, string $note): JsonResponse
    {
        $ownedNote = $this->findOwnedNote($request, $note);

        $ownedNote->load('task');

        return response()->json([
            'success' => true,
            'message' => 'Note retrieved successfully.',
            'data' => (new NoteResource($ownedNote))->resolve($request),
        ], 200);
    }

    public function update(UpdateNoteRequest $request): JsonResponse
    {
        $note = $request->ownedNote();

        $note->update($request->safe()->only([
            'color',
            'task_id',
            'title',
            'content',
            'is_pinned',
        ]));

        $note->refresh();
        $note->load('task');

        return response()->json([
            'success' => true,
            'message' => 'Note updated successfully.',
            'data' => (new NoteResource($note))->resolve($request),
        ], 200);
    }

    public function updatePin(UpdateNotePinRequest $request): JsonResponse
    {
        $note = $request->ownedNote();

        $note->update($request->safe()->only(['is_pinned']));

        $note->refresh();
        $note->load('task');

        return response()->json([
            'success' => true,
            'message' => 'Note pin status updated successfully.',
            'data' => (new NoteResource($note))->resolve($request),
        ], 200);
    }

    public function destroy(Request $request, string $note): JsonResponse
    {
        $ownedNote = $this->findOwnedNote($request, $note);

        $ownedNote->delete();

        return response()->json([
            'success' => true,
            'message' => 'Note deleted successfully.',
            'data' => null,
        ], 200);
    }

    private function findOwnedNote(Request $request, string $id): Note
    {
        $note = $request->user()
            ->notes()
            ->find($id);

        if ($note === null) {
            throw new HttpResponseException(
                response()->json([
                    'success' => false,
                    'message' => 'Note not found.',
                ], 404)
            );
        }

        return $note;
    }
}