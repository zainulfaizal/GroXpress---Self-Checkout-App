<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\Receipt;
use App\Models\QrVerification;

// Handles exit QR checking, expiry check, reuse prevention, and scan history.
class QrVerificationController extends Controller
{
    // Only allow admin, staff, or manager to verify QR codes.
    private function ensureStaff(Request $request)
    {
        $user = $request->user();
        $role = strtolower(trim((string) ($user->role ?? 'customer')));
        $allowed = in_array($role, ['admin', 'staff', 'manager'], true);

        if (!$allowed) {
            return response()->json([
                'success' => false,
                'status' => 'forbidden',
                'message' => 'Forbidden: admin/staff/manager only',
            ], 403);
        }

        return null;
    }

    // Save one QR scan result into scan history.

    private function createLog(?Receipt $receipt, ?int $verifiedBy, string $status, string $message): ?QrVerification
    {
        if (!$receipt) {
            return null;
        }

        return QrVerification::create([
            'receipt_id' => $receipt->id,
            'verified_by_user_id' => $verifiedBy,
            'verification_status' => $status,
            'message' => $message,
            'verified_at' => now(),
        ]);
    }

    // Prepare a readable message for scan history.

    private function historyMessage(QrVerification $row): string
    {
        if (!empty($row->message)) {
            return (string) $row->message;
        }

        return match ((string) $row->verification_status) {
            'valid' => 'Transaction verified',
            'expired' => 'QR expired',
            'reused' => 'QR already used',
            'invalid' => 'Invalid QR or payment issue',
            default => 'QR verification recorded',
        };
    }

    // Format QR scan history data for Flutter.

    private function mapHistoryRow(QrVerification $row): array
    {
        $receipt = $row->receipt;
        $transaction = $receipt?->transaction;
        $customer = $transaction?->user;
        $verifiedBy = $row->verifiedBy;

        return [
            'id' => $row->id,
            'receipt_id' => $row->receipt_id,
            'transaction_id' => $transaction?->id,
            'customer_name' => $customer?->name ?? '-',
            'customer_email' => $customer?->email ?? '-',
            'amount' => (float) ($transaction?->total_amount ?? 0),
            'payment_status' => $transaction?->payment_status ?? '-',
            'status' => $row->verification_status,
            'message' => $this->historyMessage($row),
            'scanned_time' => optional($row->verified_at)->toDateTimeString(),
            'scanned_by' => $verifiedBy?->name ?? '-',
            'scanned_by_email' => $verifiedBy?->email ?? '-',
        ];
    }

    // GET /api/admin/verify/qr/{qrToken}
    // Preview receipt details before confirming QR verification.
    public function preview(Request $request, $qrToken)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $receipt = Receipt::with(['transaction.items.product', 'transaction.user'])
            ->where('receipt_qr_code', $qrToken)
            ->first();

        if (!$receipt) {
    QrVerification::create([
        'receipt_id' => null,
        'scanned_qr_token' => $qrToken,
        'verified_by_user_id' => $request->user()->id,
        'verification_status' => 'invalid',
        'message' => 'QR not found',
        'verified_at' => now(),
    ]);

    return response()->json([
        'success' => false,
        'status' => 'invalid',
        'message' => 'QR not found',
        'data' => [
            'receipt_id' => null,
            'transaction_id' => null,
            'customer_id' => null,
            'customer_name' => null,
            'customer_email' => null,
            'total_amount' => null,
            'payment_status' => null,
            'scanned_qr_token' => $qrToken,
        ],
    ], 404);
}

        return response()->json(['success' => true, 'data' => $receipt]);
    }

   // POST /api/verify-qr
// Body: { "qr_token": "..." }
// Verify scanned QR token and check invalid, reused, expired, or valid status.
public function verify(Request $request)
{
    if ($deny = $this->ensureStaff($request)) return $deny;

    $request->validate([
        'qr_token' => 'required|string',
    ]);

    $qrToken = trim((string) $request->qr_token);

    // Find receipt using the scanned QR token.
    $receipt = Receipt::with(['transaction.user'])
        ->where('receipt_qr_code', $qrToken)
        ->first();

    // Record invalid scan when QR token does not exist.
    if (!$receipt) {
        QrVerification::create([
            'receipt_id' => null,
            'scanned_qr_token' => $qrToken,
            'verified_by_user_id' => $request->user()->id,
            'verification_status' => 'invalid',
            'message' => 'QR not found',
            'verified_at' => now(),
        ]);

        return response()->json([
            'success' => false,
            'status' => 'invalid',
            'message' => 'QR not found',
            'data' => [
                'receipt_id' => null,
                'transaction_id' => null,
                'customer_id' => null,
                'customer_name' => null,
                'customer_email' => null,
                'total_amount' => null,
                'payment_status' => null,
                'scanned_qr_token' => $qrToken,
            ],
        ], 404);
    }

    $verifiedBy = $request->user()->id;

    $tx = $receipt->transaction;
    $customer = $tx ? $tx->user : null;

    $issuedAt = $receipt->issued_at ?: $receipt->created_at;
    // QR is valid for 10 minutes after receipt is issued.
    $expiresAt = $issuedAt ? $issuedAt->copy()->addMinutes(10) : null;

    $payload = [
        'receipt_id' => $receipt->id,
        'transaction_id' => $tx ? $tx->id : null,
        'customer_id' => $customer ? $customer->id : null,
        'customer_name' => $customer ? $customer->name : null,
        'customer_email' => $customer ? $customer->email : null,
        'total_amount' => $tx ? $tx->total_amount : null,
        'payment_status' => $tx ? $tx->payment_status : null,
        'issued_at' => optional($issuedAt)->toDateTimeString(),
        'expires_at' => optional($expiresAt)->toDateTimeString(),
        'scanned_qr_token' => $qrToken,
    ];

    /*
    |--------------------------------------------------------------------------
    | QR SECURITY CHECK ORDER
    |--------------------------------------------------------------------------
    | 1. Already scanned successfully before -> reused
    | 2. More than or equal to 10 minutes old -> expired
    | 3. Payment not completed -> invalid
    | 4. First successful scan -> valid
    */

    // 1. Reused check first.
    // If QR was already scanned successfully before, it should always show reused.
    // Check if this receipt was already accepted before.
    $alreadyValid = QrVerification::where('receipt_id', $receipt->id)
        ->where('verification_status', 'valid')
        ->exists();

    if ($alreadyValid) {
        QrVerification::create([
            'receipt_id' => $receipt->id,
            'scanned_qr_token' => $qrToken,
            'verified_by_user_id' => $verifiedBy,
            'verification_status' => 'reused',
            'message' => 'QR already used',
            'verified_at' => now(),
        ]);

        return response()->json([
            'success' => false,
            'status' => 'reused',
            'message' => 'QR already used',
            'data' => $payload,
        ], 400);
    }

    // 2. Expired check.
    // Do not use diffInMinutes() here because it can return negative values.
    // This expires the QR exactly 10 minutes after issued_at.
    // Reject QR if it is already expired.
    if ($expiresAt && now()->greaterThanOrEqualTo($expiresAt)) {
        QrVerification::create([
            'receipt_id' => $receipt->id,
            'scanned_qr_token' => $qrToken,
            'verified_by_user_id' => $verifiedBy,
            'verification_status' => 'expired',
            'message' => 'QR expired',
            'verified_at' => now(),
        ]);

        return response()->json([
            'success' => false,
            'status' => 'expired',
            'message' => 'QR expired',
            'data' => $payload,
        ], 400);
    }

    // 3. Payment must be completed.
    // QR is invalid if payment is not completed.
    if (!$tx || $tx->payment_status !== 'paid') {
        QrVerification::create([
            'receipt_id' => $receipt->id,
            'scanned_qr_token' => $qrToken,
            'verified_by_user_id' => $verifiedBy,
            'verification_status' => 'invalid',
            'message' => 'Payment not completed',
            'verified_at' => now(),
        ]);

        return response()->json([
            'success' => false,
            'status' => 'invalid',
            'message' => 'Payment not completed',
            'data' => $payload,
        ], 400);
    }

    // 4. First valid scan.
    // Save successful verification into scan history.
    QrVerification::create([
        'receipt_id' => $receipt->id,
        'scanned_qr_token' => $qrToken,
        'verified_by_user_id' => $verifiedBy,
        'verification_status' => 'valid',
        'message' => 'Transaction verified successfully',
        'verified_at' => now(),
    ]);

    return response()->json([
        'success' => true,
        'status' => 'valid',
        'message' => 'Transaction verified',
        'data' => $payload,
    ]);
}

    // GET /api/admin/qr-verifications
    // Return QR scan history with search, status, date filter, and pagination.
    public function history(Request $request)
    {
        if ($deny = $this->ensureStaff($request)) return $deny;

        $perPage = (int) $request->query('per_page', 20);
        $perPage = max(5, min($perPage, 50));

        $search = trim((string) $request->query('search', ''));
        $status = strtolower(trim((string) $request->query('status', 'all')));
        $dateFilter = strtolower(trim((string) $request->query('date_filter', 'all')));
        $startDate = $request->query('start_date');
        $endDate = $request->query('end_date');

        // Build scan history query with receipt, transaction, customer, and staff details.
        $query = QrVerification::with(['receipt.transaction.user', 'verifiedBy'])
            ->orderByDesc('verified_at')
            ->orderByDesc('id');

        if ($status !== '' && $status !== 'all') {
            $query->where('verification_status', $status);
        }

        if ($dateFilter === 'today') {
            $query->whereDate('verified_at', now()->toDateString());
        } elseif ($dateFilter === 'week') {
            $query->where('verified_at', '>=', now()->subDays(7));
        } elseif ($dateFilter === 'month') {
            $query->where('verified_at', '>=', now()->subDays(30));
        } elseif ($dateFilter === 'custom') {
            if ($startDate) {
                $query->whereDate('verified_at', '>=', $startDate);
            }
            if ($endDate) {
                $query->whereDate('verified_at', '<=', $endDate);
            }
        }

        if ($search !== '') {
            $query->where(function ($q) use ($search) {
                $q->where('verification_status', 'like', "%{$search}%")
                    ->orWhere('message', 'like', "%{$search}%")
                    ->orWhereHas('verifiedBy', function ($staffQuery) use ($search) {
                        $staffQuery->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%");
                    })
                    ->orWhereHas('receipt.transaction', function ($txQuery) use ($search) {
                        $txQuery->where('id', $search)
                            ->orWhere('total_amount', 'like', "%{$search}%")
                            ->orWhere('payment_status', 'like', "%{$search}%");
                    })
                    ->orWhereHas('receipt.transaction.user', function ($userQuery) use ($search) {
                        $userQuery->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%");
                    });
            });
        }

        $page = $query->paginate($perPage);

        // Count today's scans by status for summary cards.
        $todayRows = QrVerification::whereDate('verified_at', now()->toDateString())
            ->selectRaw('verification_status, COUNT(*) as total')
            ->groupBy('verification_status')
            ->pluck('total', 'verification_status');

        $summaryToday = [
            'total' => (int) $todayRows->sum(),
            'valid' => (int) ($todayRows['valid'] ?? 0),
            'expired' => (int) ($todayRows['expired'] ?? 0),
            'reused' => (int) ($todayRows['reused'] ?? 0),
            'invalid' => (int) ($todayRows['invalid'] ?? 0),
        ];

        return response()->json([
            'success' => true,
            'data' => [
                'records' => collect($page->items())->map(fn ($row) => $this->mapHistoryRow($row))->values(),
                'pagination' => [
                    'current_page' => $page->currentPage(),
                    'last_page' => $page->lastPage(),
                    'per_page' => $page->perPage(),
                    'total' => $page->total(),
                    'has_more' => $page->hasMorePages(),
                ],
                'summary_today' => $summaryToday,
            ],
        ]);
    }
}
