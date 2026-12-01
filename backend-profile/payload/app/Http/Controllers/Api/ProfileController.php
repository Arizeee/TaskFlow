<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Profile\UpdateProfileRequest;
use App\Http\Requests\Profile\UpdatePasswordRequest;
use App\Http\Requests\Profile\UploadProfilePhotoRequest;
use App\Http\Resources\ProfileResource;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;
use Throwable;

class ProfileController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        return $this->response($request, $request->user(), 'Profil berhasil dimuat.');
    }

    public function update(UpdateProfileRequest $request): JsonResponse
    {
        try {
            $user = DB::transaction(function () use ($request) {
                $user = $this->lockedUser($request);
                $data = $request->validated();
                if ($data['email'] !== $user->email) {
                    $this->verifyPassword($user, $data['current_password'] ?? '');
                    $user->email_verified_at = null;
                }
                $user->name = $data['name'];
                $user->email = $data['email'];
                $user->save();
                return $user;
            });
        } catch (QueryException $e) {
            if (($e->errorInfo[1] ?? null) === 1062) {
                throw ValidationException::withMessages(['email' => ['Email sudah digunakan.']]);
            }
            throw $e;
        }
        return $this->response($request, $user, 'Profil berhasil diperbarui.');
    }

    public function password(UpdatePasswordRequest $request): JsonResponse
    {
        DB::transaction(function () use ($request) {
            $user = $this->lockedUser($request);
            $this->verifyPassword($user, $request->validated('current_password'));
            $user->password = Hash::make($request->validated('password'));
            $user->remember_token = null;
            $user->save();
            $user->tokens()->delete();
            // Database session driver is used by the existing Laravel project.
            DB::table('sessions')->where('user_id', $user->id)->delete();
        });
        return response()->json(['success' => true, 'message' => 'Password diperbarui. Silakan login kembali.', 'data' => null]);
    }

    public function photo(UploadProfilePhotoRequest $request): JsonResponse
    {
        $path = $request->file('photo')->store('profile-photos/'.$request->user()->id, 'public');
        if (! $path) {
            return response()->json(['success' => false, 'message' => 'Foto tidak dapat disimpan.'], 500);
        }
        $oldPath = null;
        try {
            $user = DB::transaction(function () use ($request, $path, &$oldPath) {
                $user = $this->lockedUser($request);
                $oldPath = $user->profile_photo_path;
                $user->profile_photo_path = $path;
                $user->save();
                return $user;
            });
        } catch (Throwable $e) {
            Storage::disk('public')->delete($path);
            throw $e;
        }
        $this->deleteOwnedPhoto($oldPath, $user->id);
        return $this->response($request, $user, 'Foto profil diperbarui.');
    }

    public function deletePhoto(Request $request): JsonResponse
    {
        $oldPath = null;
        $user = DB::transaction(function () use ($request, &$oldPath) {
            $user = $this->lockedUser($request);
            $oldPath = $user->profile_photo_path;
            $user->profile_photo_path = null;
            $user->save();
            return $user;
        });
        $this->deleteOwnedPhoto($oldPath, $user->id);
        return $this->response($request, $user, 'Foto profil dihapus.');
    }

    private function lockedUser(Request $request): User
    {
        return User::whereKey($request->user()->id)->lockForUpdate()->firstOrFail();
    }

    private function verifyPassword(User $user, string $password): void
    {
        if (! Hash::check($password, $user->password)) {
            throw ValidationException::withMessages(['current_password' => ['Password saat ini tidak sesuai.']]);
        }
    }

    private function deleteOwnedPhoto(?string $path, int $userId): void
    {
        if ($path && str_starts_with($path, "profile-photos/{$userId}/") && ! str_contains($path, '..')) {
            Storage::disk('public')->delete($path);
        }
    }

    private function response(Request $request, User $user, string $message): JsonResponse
    {
        return response()->json(['success' => true, 'message' => $message, 'data' => (new ProfileResource($user))->resolve($request)]);
    }
}
