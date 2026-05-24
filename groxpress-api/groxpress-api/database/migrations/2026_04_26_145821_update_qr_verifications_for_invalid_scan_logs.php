<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Database\Schema\Blueprint;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('qr_verifications', function (Blueprint $table) {
            if (!Schema::hasColumn('qr_verifications', 'scanned_qr_token')) {
                $table->text('scanned_qr_token')->nullable()->after('receipt_id');
            }

            if (!Schema::hasColumn('qr_verifications', 'message')) {
                $table->text('message')->nullable()->after('verification_status');
            }
        });

        // Allow invalid random QR scans to be recorded without receipt_id.
        DB::statement('ALTER TABLE qr_verifications MODIFY receipt_id BIGINT UNSIGNED NULL');
    }

    public function down(): void
    {
        Schema::table('qr_verifications', function (Blueprint $table) {
            if (Schema::hasColumn('qr_verifications', 'scanned_qr_token')) {
                $table->dropColumn('scanned_qr_token');
            }
        });

        // Do not force receipt_id back to NOT NULL because old invalid scan logs may exist.
    }
};