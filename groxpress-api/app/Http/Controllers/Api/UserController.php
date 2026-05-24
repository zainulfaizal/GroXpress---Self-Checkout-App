<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Support\Facades\DB;
use App\Models\Transaction;

// Handles logged-in user profile and customer analytics.
class UserController extends Controller
{
    // Return current logged-in user profile.
    public function me(Request $request)
    {
        return response()->json([
            'success' => true,
            'user' => $request->user(),
        ]);
    }

    // Update current user name and email.

    public function updateProfile(Request $request)
    {
        $user = $request->user();

        $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'email' => [
                'required',
                'email',
                'max:190',
                Rule::unique('users', 'email')->ignore($user->id),
            ],
        ]);

        $user->name = (string) $request->input('name');
        $user->email = (string) $request->input('email');
        $user->save();

        return response()->json([
            'success' => true,
            'user' => $user->fresh(),
        ]);
    }

    private function userAovBetween(int $userId, ?\Carbon\Carbon $from, ?\Carbon\Carbon $to = null): float
    {
        $query = Transaction::where('user_id', $userId)->where('payment_status', 'paid');

        if ($from) {
            $query->where('created_at', '>=', $from);
        }

        if ($to) {
            $query->where('created_at', '<=', $to);
        }

        $orders = (int) (clone $query)->count();
        $total = (float) (clone $query)->sum('total_amount');

        return $orders > 0 ? round($total / $orders, 2) : 0.0;
    }

    private function topProductTieNote($products): ?string
    {
        if ($products->count() < 2) {
            return null;
        }

        $top = $products->first();
        $sameQty = $products->filter(fn ($p) => (int) $p['total_qty'] === (int) $top['total_qty']);

        if ($sameQty->count() <= 1) {
            return null;
        }

        $sameRevenue = $sameQty->filter(fn ($p) => (float) $p['total_revenue'] === (float) $top['total_revenue']);

        if ($sameRevenue->count() === 1) {
            return "Several products have the same sold quantity. {$top['name']} was selected because it generated the highest revenue among the tied products.";
        }

        $sameRecent = $sameRevenue->filter(fn ($p) => (string) ($p['latest_sale_at'] ?? '') === (string) ($top['latest_sale_at'] ?? ''));

        if ($sameRecent->count() === 1) {
            return "Several products are tied by sold quantity and revenue. {$top['name']} was selected because it had the most recent sale among the tied products.";
        }

        return "Several products are tied by sold quantity, revenue, and recent sale. {$top['name']} was selected alphabetically.";
    }

    private function topPaymentTieNote($payments): ?string
    {
        if ($payments->count() < 2) {
            return null;
        }

        $top = $payments->first();
        $sameCount = $payments->filter(fn ($p) => (int) $p['count'] === (int) $top['count']);

        if ($sameCount->count() <= 1) {
            return null;
        }

        $sameTotal = $sameCount->filter(fn ($p) => (float) $p['total'] === (float) $top['total']);

        if ($sameTotal->count() === 1) {
            return "Several payment methods have the same usage count. {$top['payment_method']} was selected because it generated the highest total paid amount among the tied methods.";
        }

        $sameRecent = $sameTotal->filter(fn ($p) => (string) ($p['latest_used_at'] ?? '') === (string) ($top['latest_used_at'] ?? ''));

        if ($sameRecent->count() === 1) {
            return "Several payment methods are tied by usage count and total paid amount. {$top['payment_method']} was selected because it was used most recently.";
        }

        return "Several payment methods are tied by usage count, total paid amount, and recent usage. {$top['payment_method']} was selected alphabetically.";
    }

    // Return customer analytics based on their paid transactions.

    public function analytics(Request $request)
    {
        $user = $request->user();

        $paidTransactions = Transaction::where('user_id', $user->id)
            ->where('payment_status', 'paid');

        $totalSpent = (float) (clone $paidTransactions)->sum('total_amount');
        $orderCount = (int) (clone $paidTransactions)->count();
        $averageOrderValue = $orderCount > 0 ? round($totalSpent / $orderCount, 2) : 0.0;
        $weeklyAverageOrderValue = $this->userAovBetween($user->id, now()->subDays(6)->startOfDay());
        $monthlyAverageOrderValue = $this->userAovBetween($user->id, now()->subDays(29)->startOfDay());

        $trendRaw = Transaction::selectRaw('DATE(created_at) as day, COUNT(*) as orders, COALESCE(SUM(total_amount), 0) as total')
            ->where('user_id', $user->id)
            ->where('payment_status', 'paid')
            ->whereDate('created_at', '>=', now()->subDays(6)->toDateString())
            ->groupBy('day')
            ->orderBy('day')
            ->get()
            ->keyBy('day');

        $spendingTrend = [];

        for ($i = 6; $i >= 0; $i--) {
            $date = now()->subDays($i)->toDateString();
            $row = $trendRaw->get($date);

            $spendingTrend[] = [
                'date' => $date,
                'orders' => $row ? (int) $row->orders : 0,
                'total' => $row ? (float) $row->total : 0.0,
            ];
        }

        $topProducts = DB::table('transaction_items as ti')
            ->join('transactions as t', 't.id', '=', 'ti.transaction_id')
            ->join('products as p', 'p.id', '=', 'ti.product_id')
            ->where('t.user_id', $user->id)
            ->where('t.payment_status', 'paid')
            ->selectRaw('
                p.id,
                p.name,
                p.barcode,
                p.category,
                p.stock,
                COALESCE(SUM(ti.quantity), 0) as total_qty,
                COALESCE(SUM(ti.subtotal), 0) as total_revenue,
                MAX(t.created_at) as latest_sale_at
            ')
            ->groupBy('p.id', 'p.name', 'p.barcode', 'p.category', 'p.stock')
            ->orderByDesc('total_qty')
            ->orderByDesc('total_revenue')
            ->orderByDesc('latest_sale_at')
            ->orderBy('p.name')
            ->limit(5)
            ->get()
            ->map(function ($row) {
                return [
                    'id' => (int) $row->id,
                    'name' => $row->name,
                    'barcode' => $row->barcode,
                    'category' => $row->category,
                    'stock' => (int) $row->stock,
                    'total_qty' => (int) $row->total_qty,
                    'total_revenue' => (float) $row->total_revenue,
                    'latest_sale_at' => $row->latest_sale_at,
                ];
            })
            ->values();

        $paymentBreakdown = Transaction::where('user_id', $user->id)
            ->where('payment_status', 'paid')
            ->selectRaw('payment_method, COUNT(*) as count, COALESCE(SUM(total_amount), 0) as total, MAX(created_at) as latest_used_at')
            ->groupBy('payment_method')
            ->orderByDesc('count')
            ->orderByDesc('total')
            ->orderByDesc('latest_used_at')
            ->orderBy('payment_method')
            ->get()
            ->map(function ($row) {
                return [
                    'payment_method' => $row->payment_method,
                    'count' => (int) $row->count,
                    'total' => (float) $row->total,
                    'latest_used_at' => $row->latest_used_at,
                ];
            })
            ->values();

        $purchasedCategories = DB::table('transaction_items as ti')
    ->join('transactions as t', 't.id', '=', 'ti.transaction_id')
    ->join('products as p', 'p.id', '=', 'ti.product_id')
    ->where('t.user_id', $user->id)
    ->where('t.payment_status', 'paid')
    ->selectRaw("
        CASE
            WHEN p.category IS NULL OR p.category = '' THEN 'General'
            ELSE p.category
        END as category,
        COALESCE(SUM(ti.quantity), 0) as total_qty,
        COALESCE(SUM(ti.subtotal), 0) as total_spent,
        MAX(t.created_at) as latest_purchase
    ")
    ->groupBy('p.category')
    ->orderByDesc('total_qty')
    ->orderByDesc('total_spent')
    ->orderByDesc('latest_purchase')
    ->orderBy('category')
    ->limit(5)
    ->get()
    ->map(function ($row) {
        return [
            'category' => $row->category ?? 'General',
            'total' => (int) $row->total_qty,
            'total_qty' => (int) $row->total_qty,
            'total_spent' => (float) $row->total_spent,
            'latest_purchase' => $row->latest_purchase,
        ];
    })
    ->values();

        return response()->json([
            'success' => true,
            'data' => [
                'summary' => [
                    'total_spent' => $totalSpent,
                    'order_count' => $orderCount,
                    'average_order_value' => $averageOrderValue,
                    'weekly_average_order_value' => $weeklyAverageOrderValue,
                    'monthly_average_order_value' => $monthlyAverageOrderValue,
                    'most_used_payment_method' => $paymentBreakdown->first()['payment_method'] ?? '-',
                    'top_product_rule' => 'Top product is chosen based on highest quantity sold. If products are tied, revenue, recent sales, and alphabetical product name are used as tie-breakers.',
                    'top_product_tie_note' => $this->topProductTieNote($topProducts),
                    'top_payment_method_rule' => 'Top payment method is chosen based on highest usage count. If methods are tied, total paid amount, recent usage, and alphabetical payment method name are used as tie-breakers.',
                    'top_payment_method_tie_note' => $this->topPaymentTieNote($paymentBreakdown),
                ],
                'spending_trend' => $spendingTrend,
                'top_products' => $topProducts,
                'purchased_categories' => $purchasedCategories,
                'payment_breakdown' => $paymentBreakdown,
            ],
        ]);
    }
}
