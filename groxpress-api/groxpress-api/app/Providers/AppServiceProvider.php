<?php

namespace App\Providers;

use Illuminate\Support\ServiceProvider;
use Carbon\Carbon;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        //
    }

    public function boot(): void
    {
        // Malaysia Time (MYT)
        date_default_timezone_set('Asia/Kuala_Lumpur');

        // Optional: locale formatting (safe)
        Carbon::setLocale('en_MY');
    }
}