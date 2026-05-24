<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('customer_support_messages')) {
            return;
        }

        Schema::create('customer_support_messages', function (Blueprint $table) {
            $table->id();
            $table->unsignedBigInteger('ticket_id');
            $table->unsignedBigInteger('sender_user_id');
            $table->text('message');
            $table->timestamps();

            // IMPORTANT:
            // your real table is customer_support, not customer_supports
            $table->foreign('ticket_id')
                ->references('id')
                ->on('customer_support')
                ->onDelete('cascade');

            $table->foreign('sender_user_id')
                ->references('id')
                ->on('users')
                ->onDelete('cascade');

            $table->index(['ticket_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('customer_support_messages');
    }
};