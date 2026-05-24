<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Receipt;

// Handles receipt lookup by transaction ID or QR token.
class ReceiptController extends Controller
{
    // GET /api/receipts/transaction/{transactionId}
    // Get receipt by transaction ID.
    public function byTransaction($transactionId)
    {
        $receipt = Receipt::with([
                'transaction.items.product',
                'transaction.user'
            ])
            ->where('transaction_id', $transactionId)
            ->first();

        if (!$receipt) {
            return response()->json(['success' => false, 'message' => 'Receipt not found'], 404);
        }

        return response()->json(['success' => true, 'data' => $receipt]);
    }

    // GET /api/receipts/qr/{qrToken}
    // Get receipt details by QR token.
    public function byQrToken($qrToken)
    {
        $receipt = Receipt::with([
                'transaction.items.product',
                'transaction.user',
                'verification'
            ])
            ->where('receipt_qr_code', $qrToken)
            ->first();

        if (!$receipt) {
            return response()->json(['success' => false, 'message' => 'Receipt not found'], 404);
        }

        return response()->json(['success' => true, 'data' => $receipt]);
    }
}