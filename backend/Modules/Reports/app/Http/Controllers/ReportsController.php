<?php

namespace Modules\Reports\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Modules\Reports\Http\Requests\ReportRequest;
use Modules\Reports\Services\ReportService;

class ReportsController extends Controller
{
    public function __construct(private ReportService $service) {}

    public function summary(ReportRequest $request): JsonResponse
    {
        $data = $request->validated();

        return response()->json($this->service->summary($request->user()->id, $data['from'], $data['to'], $data['wallet_id'] ?? null));
    }
}
