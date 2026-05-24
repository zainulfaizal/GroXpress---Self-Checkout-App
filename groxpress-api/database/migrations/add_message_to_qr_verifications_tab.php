<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('qr_verifications', function (Blueprint $table) {
            if (!Schema::hasColumn('qr_verifications', 'message')) {
                $table->text('message')->nullable()->after('verification_status');
            }
        });
    }

    public function down(): void
    {
        Schema::table('qr_verifications', function (Blueprint $table) {
            if (Schema::hasColumn('qr_verifications', 'message')) {
                $table->dropColumn('message');
            }
        });
    }
};
