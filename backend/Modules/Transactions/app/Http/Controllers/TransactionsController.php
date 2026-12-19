<?php

namespace Modules\Transactions\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Modules\Transactions\Http\Requests\TransactionRequest;
use Modules\Transactions\Http\Resources\TransactionResource;
use Modules\Transactions\Services\TransactionService;

class TransactionsController extends Controller
{
    public function __construct(private TransactionService $service) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['from' => ['nullable', 'date'], 'to' => ['nullable', 'date']]);
        $filters = $request->only(['type', 'wallet_id', 'category_id', 'from', 'to', 'search']);

        return TransactionResource::collection($this->service->paginate($request->user()->id, $filters));
    }

    public function store(TransactionRequest $request): JsonResponse
    {
        $transaction = $this->service->create($request->user()->id, $request->validated());

        return (new TransactionResource($transaction))->response()->setStatusCode(201);
    }

    public function update(TransactionRequest $request, int $id): TransactionResource
    {
        return new TransactionResource($this->service->update($request->user()->id, $id, $request->validated()));
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $this->service->delete($request->user()->id, $id);

        return response()->json(['message' => 'تراکنش حذف شد.']);
    }
}
