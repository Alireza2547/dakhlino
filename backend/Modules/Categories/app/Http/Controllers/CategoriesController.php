<?php

namespace Modules\Categories\Http\Controllers;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Modules\Categories\Http\Requests\CategoryRequest;
use Modules\Categories\Services\CategoryService;

class CategoriesController extends Controller
{
    public function __construct(private CategoryService $service) {}

    public function index(Request $request): JsonResponse
    {
        return response()->json(['data' => $this->service->list($request->user()->id)]);
    }

    public function store(CategoryRequest $request): JsonResponse
    {
        return response()->json(['data' => $this->service->create($request->user()->id, $request->validated())], 201);
    }

    public function update(CategoryRequest $request, int $id): JsonResponse
    {
        return response()->json(['data' => $this->service->update($request->user()->id, $id, $request->validated())]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $this->service->delete($request->user()->id, $id);

        return response()->json(['message' => 'دسته‌بندی حذف شد.']);
    }
}
