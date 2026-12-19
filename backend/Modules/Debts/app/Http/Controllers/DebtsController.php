<?php

namespace Modules\Debts\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Modules\Debts\Http\Requests\StoreDebtRequest;
use Modules\Debts\Http\Requests\StorePaymentRequest;
use Modules\Debts\Http\Requests\UpdateDebtRequest;
use Modules\Debts\Services\DebtService;

class DebtsController extends Controller
{
    public function __construct(private DebtService $service) {}

    public function index(Request $request): JsonResponse
    {
        $kind = in_array($request->query('kind'), ['payable', 'receivable'], true) ? $request->query('kind') : null;

        return response()->json($this->service->list($request->user()->id, $kind));
    }

    public function store(StoreDebtRequest $request): JsonResponse
    {
        return response()->json([
            'message' => 'مورد با موفقیت ثبت شد.',
            'data' => $this->service->create($request->user()->id, $request->validated()),
        ], 201);
    }

    public function update(UpdateDebtRequest $request, int $id): JsonResponse
    {
        return response()->json([
            'message' => 'مورد با موفقیت ویرایش شد.',
            'data' => $this->service->update($request->user()->id, $id, $request->validated()),
        ]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $this->service->delete($request->user()->id, $id);

        return response()->json(['message' => 'مورد حذف شد.']);
    }

    public function storePayment(StorePaymentRequest $request, int $id): JsonResponse
    {
        return response()->json([
            'message' => 'پرداخت ثبت شد.',
            'data' => $this->service->addPayment($request->user()->id, $id, $request->validated()),
        ], 201);
    }

    public function destroyPayment(Request $request, int $id, int $paymentId): JsonResponse
    {
        return response()->json([
            'message' => 'پرداخت حذف شد.',
            'data' => $this->service->deletePayment($request->user()->id, $id, $paymentId),
        ]);
    }
}
