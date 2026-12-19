<?php

namespace Modules\Transfers\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Modules\Transfers\Http\Requests\TransferRequest;
use Modules\Transfers\Http\Resources\TransferResource;
use Modules\Transfers\Services\TransferService;

class TransfersController extends Controller
{
    public function __construct(private TransferService $service) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        return TransferResource::collection($this->service->paginate($request->user()->id));
    }

    public function store(TransferRequest $request): JsonResponse
    {
        $transfer = $this->service->create($request->user()->id, $request->validated());

        return (new TransferResource($transfer))->response()->setStatusCode(201);
    }

    public function update(TransferRequest $request, int $id): TransferResource
    {
        return new TransferResource($this->service->update($request->user()->id, $id, $request->validated()));
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $this->service->delete($request->user()->id, $id);

        return response()->json(['message' => 'انتقال حذف شد.']);
    }
}