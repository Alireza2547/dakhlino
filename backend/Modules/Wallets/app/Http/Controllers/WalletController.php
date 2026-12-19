<?php

namespace Modules\Wallets\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Modules\Wallets\Http\Requests\StoreWalletRequest;
use Modules\Wallets\Http\Requests\UpdateWalletRequest;
use Modules\Wallets\Services\WalletService;

class WalletController extends Controller
{
    public function __construct(private WalletService $service) {}

    public function index(Request $request): JsonResponse
    {
        return response()->json(['data' => $this->service->list($request->user()->id)]);
    }

    public function store(StoreWalletRequest $request): JsonResponse
    {
        $wallet = $this->service->create($request->user()->id, $request->validated());

        return response()->json(['message' => 'کیف پول با موفقیت ایجاد شد.', 'data' => $wallet], 201);
    }

    public function show(Request $request, int $id): JsonResponse
    {
        return response()->json(['data' => $this->service->find($request->user()->id, $id)]);
    }

    public function update(UpdateWalletRequest $request, int $id): JsonResponse
    {
        $wallet = $this->service->update($request->user()->id, $id, $request->validated());

        return response()->json(['message' => 'کیف پول با موفقیت ویرایش شد.', 'data' => $wallet]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $this->service->delete($request->user()->id, $id);

        return response()->json(['message' => 'کیف پول با موفقیت حذف شد.']);
    }
}
