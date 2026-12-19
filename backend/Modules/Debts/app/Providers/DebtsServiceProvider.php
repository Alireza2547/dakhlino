<?php

namespace Modules\Debts\Providers;

use Nwidart\Modules\Support\ModuleServiceProvider;

class DebtsServiceProvider extends ModuleServiceProvider
{
    protected string $name = 'Debts';

    protected string $nameLower = 'debts';

    protected array $providers = [
        RouteServiceProvider::class,
    ];
}
