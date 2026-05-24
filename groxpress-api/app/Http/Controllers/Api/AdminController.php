<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Product;
use App\Models\Transaction;
use App\Models\QrVerification;
use App\Models\Receipt;
use App\Models\CustomerSupport;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

// Handles admin dashboard, analytics, product management, and sales monitoring.
class AdminController extends Controller
{
    // Make sure only admin, staff, or manager can access this function.
    private function ensureStaff(Request $request)
    {
        $user = $request->user();
        $role = strtolower(trim((string) ($user->role ?? 'customer')));
        $allowed = in_array($role, ['admin', 'staff', 'manager'], true);

        if (!$allowed) {
            return response()->json([
                'success' => false,
                'message' => 'Forbidden: admin/staff/manager only',
            ], 403);
        }

        return null;
    }

    // Keep product image paths clean so Flutter can build the full image URL.

    private function normalizeImageUrl($value): ?string
    {
        $raw = trim((string) ($value ?? ''));
        if ($raw === '') return null;

        // If an old IP-based URL was stored, convert it back to a relative storage path.
        // Example: http://192.168.0.84:8000/storage/products/a.jpg -> /storage/products/a.jpg
        $path = parse_url($raw, PHP_URL_PATH);
        if (is_string($path) && str_starts_with($path, '/storage/')) {
            return $path;
        }

        // Keep already-relative storage paths.
        if (str_starts_with($raw, '/storage/')) {
            return $raw;
        }

        // Keep external HTTPS image URLs only if you still manually use them.
        // Uploaded gallery images will use /storage/products/...
        if (filter_var($raw, FILTER_VALIDATE_URL)) {
            return $raw;
        }

        return null;
    }

    // Convert stored file path into public Laravel storage path.

    private function publicImageUrl(string $path): string
    {
        return '/storage/' . ltrim($path, '/');
    }

    // Calculate average order value for a selected date range.

    private function aovBetween(?\Carbon\Carbon $from, ?\Carbon\Carbon $to = null): float
    {
        $query = Transaction::where('payment_status', 'paid');

        if ($from) $query->where('created_at', '>=', $from);
        if ($to) $query->where('created_at', '<=', $to);

        $orders = (int) (clone $query)->count();
        $revenue = (float) (clone $query)->sum('total_amount');

        return $orders > 0 ? round($revenue / $orders, 2) : 0.0;
    }

    // Explain why one product is selected when top products have the same value.

    private function topProductTieNote($products): ?string
    {
        if ($products->count() < 2) return null;

        $top = $products->first();
        $sameQty = $products->filter(fn ($p) => (int) $p['total_qty'] === (int) $top['total_qty']);

        if ($sameQty->count() <= 1) return null;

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

    // Explain why one payment method is selected when usage numbers are tied.

    private function topPaymentTieNote($payments): ?string
    {
        if ($payments->count() < 2) return null;

        $top = $payments->first();
        $sameCount = $payments->filter(fn ($p) => (int) $p['count'] === (int) $top['count']);

        if ($sameCount->count() <= 1) return null;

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

    // GET /api/admin/dashboard
    // Return summary data for the admin dashboard.
    public function dashboard(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        // Use today's date for daily dashboard metrics.
        $today = now()->toDateString();

        $totalProducts = Product::count();

        $transactionsToday = Transaction::whereDate('created_at', $today)->count();
        $revenueToday = (float) Transaction::where('payment_status', 'paid')
            ->whereDate('created_at', $today)
            ->sum('total_amount');

        // Only recent receipts can still be pending verification.
        $recentReceipts = Receipt::where('issued_at', '>=', now()->subMinutes(10))->pluck('id');
        $verifiedValid = QrVerification::whereIn('receipt_id', $recentReceipts)
            ->where('verification_status', 'valid')
            ->pluck('receipt_id');

        $pendingVerifications = Receipt::where('issued_at', '>=', now()->subMinutes(10))
            ->whereNotIn('id', $verifiedValid)
            ->count();

        $open = CustomerSupport::where('status', 'open')->count();
        $inProgress = CustomerSupport::where('status', 'in_progress')->count();
        $resolved = CustomerSupport::where('status', 'resolved')->count();

        $recent = CustomerSupport::orderByDesc('created_at')->take(3)->get();

        return response()->json([
            'success' => true,
            'data' => [
                'metrics' => [
                    'total_products' => $totalProducts,
                    'transactions_today' => $transactionsToday,
                    'revenue_today' => $revenueToday,
                    'pending_verifications' => $pendingVerifications,
                ],
                'tickets' => [
                    'open' => $open,
                    'in_progress' => $inProgress,
                    'resolved' => $resolved,
                    'recent' => $recent,
                ]
            ]
        ]);
    }

    // GET /api/admin/analytics
    // Return admin analytics such as revenue, AOV, top products, and payment usage.
    public function analytics(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        // Analytics only counts paid transactions.
        $paidTransactions = Transaction::where('payment_status', 'paid');

        $totalRevenue = (float) (clone $paidTransactions)->sum('total_amount');
        $totalOrders = (int) (clone $paidTransactions)->count();
        $averageOrderValue = $totalOrders > 0 ? round($totalRevenue / $totalOrders, 2) : 0.0;

        // Calculate weekly and monthly average order value.
        $weeklyAverageOrderValue = $this->aovBetween(now()->subDays(6)->startOfDay());
        $monthlyAverageOrderValue = $this->aovBetween(now()->subDays(29)->startOfDay());

        // Revenue trend - last 7 days
        $trendRaw = Transaction::selectRaw('DATE(created_at) as day, COUNT(*) as orders, COALESCE(SUM(total_amount), 0) as revenue')
            ->where('payment_status', 'paid')
            ->whereDate('created_at', '>=', now()->subDays(6)->toDateString())
            ->groupBy('day')
            ->orderBy('day')
            ->get()
            ->keyBy('day');

        $revenueTrend = [];
        for ($i = 6; $i >= 0; $i--) {
            $date = now()->subDays($i)->toDateString();
            $row = $trendRaw->get($date);

            $revenueTrend[] = [
                'date' => $date,
                'orders' => $row ? (int) $row->orders : 0,
                'revenue' => $row ? (float) $row->revenue : 0.0,
            ];
        }

        // Top products ranking rule:
        // 1) highest quantity sold, 2) highest revenue, 3) most recent sale, 4) alphabetical name.
        $topProducts = DB::table('transaction_items as ti')
            ->join('transactions as t', 't.id', '=', 'ti.transaction_id')
            ->join('products as p', 'p.id', '=', 'ti.product_id')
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

        // Payment method ranking rule:
        // 1) highest usage count, 2) highest total paid, 3) most recent usage, 4) alphabetical name.
        $paymentBreakdown = Transaction::selectRaw('
                payment_method,
                COUNT(*) as count,
                COALESCE(SUM(total_amount), 0) as total,
                MAX(created_at) as latest_used_at
            ')
            ->where('payment_status', 'paid')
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

        $lowStockProducts = Product::where('is_active', true)
            ->where('stock', '<=', 10)
            ->orderBy('stock')
            ->limit(8)
            ->get(['id', 'barcode', 'name', 'category', 'stock', 'price'])
            ->map(function ($p) {
                return [
                    'id' => (int) $p->id,
                    'barcode' => $p->barcode,
                    'name' => $p->name,
                    'category' => $p->category,
                    'stock' => (int) $p->stock,
                    'price' => (float) $p->price,
                ];
            })
            ->values();

        $supportSummary = [
            'open' => CustomerSupport::where('status', 'open')->count(),
            'in_progress' => CustomerSupport::where('status', 'in_progress')->count(),
            'resolved' => CustomerSupport::where('status', 'resolved')->count(),
            'total' => CustomerSupport::count(),
        ];

        return response()->json([
            'success' => true,
            'data' => [
                'summary' => [
                    'total_revenue' => $totalRevenue,
                    'total_orders' => $totalOrders,
                    'average_order_value' => $averageOrderValue,
                    'weekly_average_order_value' => $weeklyAverageOrderValue,
                    'monthly_average_order_value' => $monthlyAverageOrderValue,
                    'top_product_rule' => 'Top product is chosen based on highest quantity sold. If products are tied, revenue, recent sales, and alphabetical product name are used as tie-breakers.',
                    'top_product_tie_note' => $this->topProductTieNote($topProducts),
                    'top_payment_method_rule' => 'Top payment method is chosen based on highest usage count. If methods are tied, total paid amount, recent usage, and alphabetical payment method name are used as tie-breakers.',
                    'top_payment_method_tie_note' => $this->topPaymentTieNote($paymentBreakdown),
                ],
                'revenue_trend' => $revenueTrend,
                'top_products' => $topProducts,
                'payment_breakdown' => $paymentBreakdown,
                'low_stock_products' => $lowStockProducts,
                'support_summary' => $supportSummary,
            ],
        ]);
    }

// GET /api/admin/products?q=keyword
// Return all products for admin product management, with optional search.
public function listProducts(Request $request)
{
    if ($deny = $this->ensureStaff($request)) return $deny;

    $q = trim((string) $request->query('q', ''));

    // Start product query and show latest updated products first.
    $query = Product::query()->orderByDesc('updated_at');

    if ($q !== '') {
        $keywords = preg_split('/\s+/', strtolower($q)) ?: [];

        $query->where(function ($main) use ($q, $keywords) {
            // direct full query match
            $main->where('name', 'like', "%{$q}%")
                ->orWhere('barcode', 'like', "%{$q}%")
                ->orWhere('category', 'like', "%{$q}%");

            // individual word matching for more forgiving search
            foreach ($keywords as $word) {
                $word = trim($word);
                if ($word === '') continue;

                $main->orWhere('name', 'like', "%{$word}%")
                    ->orWhere('barcode', 'like', "%{$word}%")
                    ->orWhere('category', 'like', "%{$word}%");
            }
        });
    }

    $products = $query->get([
        'id',
        'barcode',
        'name',
        'category',
        'image_url',
        'price',
        'stock',
        'is_active',
        'created_at',
        'updated_at',
    ]);

    return response()->json([
        'success' => true,
        'debug_q' => $q, // temporary debug, can remove later
        'count' => $products->count(), // temporary debug, can remove later
        'data' => $products,
    ]);
}

    // GET /api/admin/sales/summary
    // Return simple sales summary for admin overview.
    public function salesSummary(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $totalProducts = Product::count();
        $totalRevenue = (float) Transaction::where('payment_status', 'paid')->sum('total_amount');
        $transactionsToday = Transaction::whereDate('created_at', now()->toDateString())->count();

        $recentReceipts = Receipt::where('issued_at', '>=', now()->subMinutes(10))->pluck('id');
        $verifiedValid = QrVerification::whereIn('receipt_id', $recentReceipts)
            ->where('verification_status', 'valid')
            ->pluck('receipt_id');

        $pendingVerifications = Receipt::where('issued_at', '>=', now()->subMinutes(10))
            ->whereNotIn('id', $verifiedValid)
            ->count();

        return response()->json([
            'total_products' => $totalProducts,
            'total_revenue' => $totalRevenue,
            'transactions_today' => $transactionsToday,
            'pending_verifications' => $pendingVerifications,
        ]);
    }

    // GET /api/admin/sales/records
    // Return paid transaction records with optional filters.
    public function salesRecords(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $q = Transaction::with('user')
            ->where('payment_status', 'paid')
            ->orderByDesc('created_at');

        if ($request->filled('date_from')) {
            $q->whereDate('created_at', '>=', $request->date_from);
        }
        if ($request->filled('date_to')) {
            $q->whereDate('created_at', '<=', $request->date_to);
        }
        if ($request->filled('payment_method')) {
            $q->where('payment_method', $request->payment_method);
        }
        if ($request->filled('user_id')) {
            $q->where('user_id', $request->user_id);
        }

        return response()->json([
            'success' => true,
            'data' => $q->paginate(20),
        ]);
    }

    // GET /api/admin/transactions/monitor
    // Return transaction list for admin monitoring.
    public function monitorTransactions(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $q = Transaction::with('user')
            ->orderByDesc('created_at');

        if ($request->filled('status')) {
            $q->where('payment_status', $request->status);
        }

        return response()->json([
            'success' => true,
            'data' => $q->paginate(30),
        ]);
    }

    // POST /api/admin/products
    // Create a new product from admin input.
    public function createProduct(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        // Validate admin product form before saving.
        $request->validate([
            'barcode' => 'required|string|max:50|unique:products,barcode',
            'name' => 'required|string|max:255',
            'category' => 'required|string|max:255',
            'image_url' => 'nullable|string|max:2048',
            'price' => 'required|numeric|min:0',
            'stock' => 'required|integer|min:0',
            'is_active' => 'nullable|boolean',
        ]);

        $product = Product::create([
            'barcode' => trim((string) $request->barcode),
            'name' => trim((string) $request->name),
            'category' => trim((string) $request->category),
            'image_url' => $this->normalizeImageUrl($request->image_url),
            'price' => $request->price,
            'stock' => $request->stock,
            'is_active' => $request->boolean('is_active', true),
        ]);

        return response()->json([
            'success' => true,
            'data' => $product,
        ], 201);
    }

    // PUT /api/admin/products/{id}
    // Update selected product details.
    public function updateProduct(Request $request, $id)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $product = Product::find($id);
        if (!$product) {
            return response()->json([
                'success' => false,
                'message' => 'Product not found',
            ], 404);
        }

        $request->validate([
            'barcode' => 'sometimes|required|string|max:50|unique:products,barcode,' . $product->id,
            'name' => 'sometimes|required|string|max:255',
            'category' => 'sometimes|required|string|max:255',
            'image_url' => 'nullable|string|max:2048',
            'price' => 'sometimes|required|numeric|min:0',
            'stock' => 'sometimes|required|integer|min:0',
            'is_active' => 'sometimes|required|boolean',
        ]);

        $payload = [];

        if ($request->has('barcode')) $payload['barcode'] = trim((string) $request->barcode);
        if ($request->has('name')) $payload['name'] = trim((string) $request->name);
        if ($request->has('category')) $payload['category'] = trim((string) $request->category);
        if ($request->has('image_url')) $payload['image_url'] = $this->normalizeImageUrl($request->image_url);
        if ($request->has('price')) $payload['price'] = $request->price;
        if ($request->has('stock')) $payload['stock'] = $request->stock;
        if ($request->has('is_active')) $payload['is_active'] = $request->boolean('is_active');

        $product->update($payload);

        return response()->json([
            'success' => true,
            'data' => $product->fresh(),
        ]);
    }

    // POST /api/admin/products/{id}/image
    // Upload and save a product image into Laravel public storage.
    public function uploadProductImage(Request $request, $id)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $product = Product::find($id);
        if (!$product) {
            return response()->json([
                'success' => false,
                'message' => 'Product not found',
            ], 404);
        }

        $request->validate([
            'image' => 'required|file|image|mimes:jpg,jpeg,png,webp|max:4096',
        ], [
            'image.required' => 'Please select an image file.',
            'image.image' => 'Uploaded file must be an image.',
            'image.mimes' => 'Allowed formats: jpg, jpeg, png, webp.',
            'image.max' => 'Image size must not exceed 4MB.',
        ]);

        if ($product->image_url) {
            $parsedPath = parse_url($product->image_url, PHP_URL_PATH);
            if (is_string($parsedPath) && str_contains($parsedPath, '/storage/products/')) {
                $relative = ltrim(str_replace('/storage/', '', $parsedPath), '/');
                if (Storage::disk('public')->exists($relative)) {
                    Storage::disk('public')->delete($relative);
                }
            }
        }

        $file = $request->file('image');
        $ext = strtolower($file->getClientOriginalExtension() ?: 'jpg');
        $safeName = Str::slug(pathinfo($file->getClientOriginalName(), PATHINFO_FILENAME));
        $filename = now()->format('YmdHis') . '_' . $safeName . '_' . Str::random(6) . '.' . $ext;

        $storedPath = $file->storeAs('products', $filename, 'public');
        $publicUrl = $this->publicImageUrl($storedPath);

        $product->update([
            'image_url' => $publicUrl,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Product image uploaded successfully',
            'data' => $product->fresh(),
        ]);
    }

    // PATCH /api/admin/products/{id}/inventory
    // Update product stock or price quickly.
    public function updateInventoryAndPrice(Request $request, $id)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $product = Product::find($id);
        if (!$product) {
            return response()->json([
                'success' => false,
                'message' => 'Product not found',
            ], 404);
        }

        $request->validate([
            'stock' => 'sometimes|required|integer|min:0',
            'price' => 'sometimes|required|numeric|min:0',
        ]);

        $product->update($request->only(['stock', 'price']));

        return response()->json([
            'success' => true,
            'data' => $product,
        ]);
    }

    // DELETE /api/admin/products/{id}
    // Disable product instead of permanently deleting it.
    public function deleteProduct(Request $request, $id)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $product = Product::find($id);
        if (!$product) {
            return response()->json([
                'success' => false,
                'message' => 'Product not found',
            ], 404);
        }

        // Soft-disable product so old transaction history still stays safe.
        $product->update(['is_active' => false]);

        return response()->json([
            'success' => true,
            'message' => 'Product disabled',
        ]);
    }
}