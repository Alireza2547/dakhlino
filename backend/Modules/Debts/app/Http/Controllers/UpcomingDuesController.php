<?php

namespace Modules\Debts\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Modules\Debts\Services\UpcomingDuesService;

class UpcomingDuesController extends Controller
{
    public function __construct(private UpcomingDuesService $service) {}

    public function __invoke(Request $request): JsonResponse
    {
        $days = max(1, min((int) $request->query('days', 7), 60));

        return response()->json($this->service->get($request->user()->id, $days));
    }
}
