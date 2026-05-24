<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Receipt;

class ReceiptController extends Controller
{
    // GET /api/receipts/transaction/{transactionId}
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