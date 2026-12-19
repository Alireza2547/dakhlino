<?php

namespace Modules\Categories\Listeners;

use Illuminate\Auth\Events\Registered;
use Modules\Categories\Services\CategoryService;

class CreateDefaultCategories
{
    public function __construct(private CategoryService $service) {}

    public function handle(Registered $event): void
    {
        $this->service->createDefaults((int) $event->user->getAuthIdentifier());
    }
}
