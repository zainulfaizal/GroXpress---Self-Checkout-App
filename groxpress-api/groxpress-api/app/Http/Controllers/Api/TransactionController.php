<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

use App\Models\Transaction;
use App\Models\TransactionItem;
use App\Models\Product;
use App\Models\Receipt;

class TransactionController extends Controller
{
    // POST /api/checkout  (protected)
    public function checkout(Request $request)
    {
        $request->validate([
            'user_id' => 'nullable|exists:users,id',
            'payment_method' => 'required|string|max:50',
            'items' => 'required|array|min:1',
            'items.*.product_id' => 'required|exists:products,id',
            'items.*.quantity' => 'required|integer|min:1',
        ]);

        $authUserId = $request->user()->id;

        // If frontend sends user_id, enforce match (security)
        if ($request->filled('user_id') && (int)$request->user_id !== (int)$authUserId) {
            return response()->json([
                'success' => false,
                'message' => 'Forbidden: user mismatch',
            ], 403);
        }

        DB::beginTransaction();

        try {
            $totalAmount = 0;

            $transaction = Transaction::create([
                'user_id' => $authUserId,
                'payment_method' => $request->payment_method,
                'payment_status' => 'paid',
                'total_amount' => 0,
            ]);

            foreach ($request->items as $item) {
                $product = Product::where('id', $item['product_id'])
                    ->lockForUpdate()
                    ->firstOrFail();

                if (!$product->is_active) {
                    throw new \Exception("Product inactive: {$product->name}");
                }

                if ($product->stock < $item['quantity']) {
                    throw new \Exception("Insufficient stock for {$product->name}");
                }

                $subtotal = (float) $product->price * (int) $item['quantity'];
                $totalAmount += $subtotal;

                TransactionItem::create([
                    'transaction_id' => $transaction->id,
                    'product_id' => $product->id,
                    'quantity' => (int) $item['quantity'],
                    'price' => $product->price,
                    'subtotal' => $subtotal,
                ]);

                $product->decrement('stock', (int) $item['quantity']);
            }

            $transaction->update(['total_amount' => $totalAmount]);

            $qrToken = Str::random(64);

            Receipt::create([
                'transaction_id' => $transaction->id,
                'receipt_qr_code' => $qrToken,
                'issued_at' => now(),
            ]);

            DB::commit();

            return response()->json([
                'success' => true,
                'transaction_id' => $transaction->id,
                'total_amount' => (float) $totalAmount,
                'qr_token' => $qrToken,
            ]);
        } catch (\Exception $e) {
            DB::rollBack();

            return response()->json([
                'success' => false,
                'message' => $e->getMessage(),
            ], 400);
        }
    }

    // GET /api/transactions/{transactionId} (protected)
    public function show(Request $request, $transactionId)
    {
        $authUserId = $request->user()->id;
        $role = strtolower($request->user()->role ?? 'customer');

        $transaction = Transaction::with(['items.product', 'user', 'receipt'])
            ->find($transactionId);

        if (!$transaction) {
            return response()->json(['success' => false, 'message' => 'Transaction not found'], 404);
        }

        // Customer can only view own transaction. Admin/staff/manager can view all.
        if ($role === 'customer' && (int)$transaction->user_id !== (int)$authUserId) {
            return response()->json(['success' => false, 'message' => 'Forbidden'], 403);
        }

        return response()->json(['success' => true, 'data' => $transaction]);
    }

    // GET /api/users/{userId}/transactions (protected)
    public function userHistory(Request $request, $userId)
    {
        $authUserId = $request->user()->id;
        $role = strtolower($request->user()->role ?? 'customer');

        // Customer can only request own history. Admin/staff/manager can view any.
        if ($role === 'customer' && (int)$userId !== (int)$authUserId) {
            return response()->json(['success' => false, 'message' => 'Forbidden'], 403);
        }

        $transactions = Transaction::with('receipt')
            ->where('user_id', $userId)
            ->orderByDesc('created_at')
            ->paginate(20);

        return response()->json(['success' => true, 'data' => $transactions]);
    }
}