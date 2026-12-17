<?php

namespace Modules\Wallets\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Modules\Wallets\Http\Requests\StoreWalletRequest;
use Modules\Wallets\Http\Requests\UpdateWalletRequest;
use Modules\Wallets\Models\Wallet;

class WalletController extends Controller
{
    public function index(): JsonResponse
    {
        $wallets = Wallet::query()
            ->where('user_id', auth()->id())
            ->latest()
            ->get();

        return response()->json([
            'data' => $wallets,
        ]);
    }

    public function store(StoreWalletRequest $request): JsonResponse
    {
        $wallet = Wallet::create([
            ...$request->validated(),
            'user_id' => $request->user()->id,
        ]);

        return response()->json([
            'message' => 'کیف پول با موفقیت ایجاد شد.',
            'data' => $wallet,
        ], 201);
    }

    public function show(int $id): JsonResponse
    {
        $wallet = Wallet::query()
            ->where('user_id', auth()->id())
            ->findOrFail($id);

        return response()->json([
            'data' => $wallet,
        ]);
    }

    public function update(
        UpdateWalletRequest $request,
        int $id
    ): JsonResponse {
        $wallet = Wallet::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);

        $wallet->update($request->validated());

        return response()->json([
            'message' => 'کیف پول با موفقیت ویرایش شد.',
            'data' => $wallet->fresh(),
        ]);
    }

    public function destroy(int $id): JsonResponse
    {
        $wallet = Wallet::query()
            ->where('user_id', auth()->id())
            ->findOrFail($id);

        $wallet->delete();

        return response()->json([
            'message' => 'کیف پول با موفقیت حذف شد.',
        ]);
    }
}
